// Hushlist's two server jobs: read a product page for a signed-in person, and
// re-check wish prices once a day so the buyer hears about a drop.
const crypto = require('node:crypto');
const dns = require('node:dns').promises;
const { onRequest } = require('firebase-functions/v2/https');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const admin = require('firebase-admin');
const { isPrivateIp, parsePage, parseUrl } = require('./parse');

admin.initializeApp();

const MAX_BYTES = 1.5 * 1024 * 1024;
// Many stores turn away anything that doesn't look like a browser, and then there is no price to read.
const UA = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36';

/** GET [url] with every hop checked: http(s) only, public addresses only. */
async function safeFetch(rawUrl) {
  let url = new URL(rawUrl);
  for (let hop = 0; hop < 4; hop++) {
    if (!/^https?:$/.test(url.protocol)) throw new Error('bad scheme');
    const addrs = await dns.lookup(url.hostname, { all: true });
    if (!addrs.length || addrs.some((a) => isPrivateIp(a.address))) throw new Error('blocked address');
    const res = await fetch(url, {
      redirect: 'manual',
      signal: AbortSignal.timeout(8000),
      headers: { 'user-agent': UA, accept: 'text/html,application/xhtml+xml', 'accept-language': 'en-US,en;q=0.9' },
    });
    if (res.status >= 300 && res.status < 400 && res.headers.get('location')) {
      url = new URL(res.headers.get('location'), url);
      continue;
    }
    if (!res.ok) throw new Error(`status ${res.status}`);
    if (!/html/i.test(res.headers.get('content-type') || '')) throw new Error('not a page');
    const reader = res.body.getReader();
    const chunks = [];
    let size = 0;
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      size += value.length;
      if (size > MAX_BYTES) { await reader.cancel(); break; }
      chunks.push(value);
    }
    return { html: Buffer.concat(chunks).toString('utf8'), url: url.toString() };
  }
  throw new Error('too many redirects');
}

exports.readLink = onRequest({ cors: true, region: 'us-central1', timeoutSeconds: 20, memory: '256MiB' }, async (req, res) => {
  try {
    const token = (req.get('authorization') || '').replace(/^Bearer /, '');
    await admin.auth().verifyIdToken(token);
  } catch {
    return res.status(401).json({ error: 'sign in first' });
  }
  const raw = String(req.query.url || '').trim();
  const target = /^https?:\/\//i.test(raw) ? raw : `https://${raw}`;
  try {
    const { html, url } = await safeFetch(target);
    res.json(parsePage(html, url));
  } catch {
    // Blocked (bot walls answer 403) or unreachable: say what the link itself says.
    try {
      res.json(parseUrl(target));
    } catch {
      res.status(422).json({ error: 'could not read that page' });
    }
  }
});

// Once a day: look at the 150 wishes checked longest ago and keep the price
// current. `addedPrice` never changes, so "Down $12 since added" stays true.
exports.checkPrices = onSchedule({ schedule: 'every 24 hours', region: 'us-central1', timeoutSeconds: 300 }, async () => {
  const db = admin.firestore();
  const snap = await db.collectionGroup('wishes').orderBy('checkedAt').limit(150).get();
  for (const d of snap.docs) {
    const url = d.get('url');
    const patch = { checkedAt: admin.firestore.FieldValue.serverTimestamp() };
    try {
      if (url) {
        const { html, url: final } = await safeFetch(url);
        const p = parsePage(html, final).price;
        if (p) patch.price = p;
      }
    } catch { /* leave the price alone; try again tomorrow */ }
    await d.ref.update(patch);
  }
});

// ── invitations ───────────────────────────────────────────────────────────

const SITE = 'https://supremolabs.com';
const EMAIL = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

/** Sends the invitation through Resend. Needs RESEND_API_KEY (functions/.env); without it nothing is sent. */
async function sendMail({ to, from, event, link }) {
  const key = process.env.RESEND_API_KEY;
  if (!key) return false;
  const html = `<div style="font:16px/1.5 -apple-system,Segoe UI,Helvetica,Arial,sans-serif;color:#17130f;max-width:480px;margin:0 auto;padding:24px">
<p style="font-size:24px;margin:0 0 12px"><strong>${esc(from)}</strong> invited you to <strong>${esc(event)}</strong></p>
<p style="margin:0 0 20px">Hushlist is a wishlist for two. You each add what you want, the other quietly takes it, and nobody sees what has been taken until the day.</p>
<p style="margin:0 0 24px"><a href="${esc(link)}" style="background:#c13a31;color:#fff;text-decoration:none;padding:12px 22px;border-radius:12px;display:inline-block;font-weight:600">See the invitation</a></p>
<p style="color:#6b6257;font-size:13px;margin:0">You will log in or make an account, then choose to accept or decline. If you were not expecting this, ignore it.</p></div>`;
  const text = `${from} invited you to ${event} on Hushlist.\n\nSee the invitation: ${link}\n\nYou will log in or make an account, then choose to accept or decline.`;
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: { authorization: `Bearer ${key}`, 'content-type': 'application/json' },
    body: JSON.stringify({
      from: process.env.INVITE_FROM || 'Hushlist <onboarding@resend.dev>',
      to: [to],
      subject: `${from} invited you to ${event}`,
      html,
      text,
    }),
    signal: AbortSignal.timeout(10000),
  });
  return res.ok;
}

// A member of a one-person event invites an email address. The invite is stored
// and, when mail is set up, emailed. Always returns the link so it can be shared by hand.
exports.sendInvite = onRequest({ cors: true, region: 'us-central1', timeoutSeconds: 20, memory: '256MiB' }, async (req, res) => {
  let user;
  try {
    user = await admin.auth().verifyIdToken((req.get('authorization') || '').replace(/^Bearer /, ''));
  } catch {
    return res.status(401).json({ error: 'sign in first' });
  }
  const eventId = String((req.body || {}).eventId || '').toUpperCase();
  const to = String((req.body || {}).email || '').trim().toLowerCase();
  if (!/^[A-Z0-9]{8}$/.test(eventId) || !EMAIL.test(to) || to.length > 254) {
    return res.status(400).json({ error: 'check the email address' });
  }
  const db = admin.firestore();
  const ev = await db.doc(`events/${eventId}`).get();
  if (!ev.exists || !(ev.get('members') || []).includes(user.uid)) {
    return res.status(403).json({ error: 'not your event' });
  }
  if ((ev.get('members') || []).length >= 2) return res.status(409).json({ error: 'both people are already in' });
  if (to === (user.email || '').toLowerCase()) return res.status(400).json({ error: 'that is your own address' });

  const mine = await db.collection('invites').where('eventId', '==', eventId).where('from', '==', user.uid).get();
  let doc = mine.docs.find((d) => d.get('to') === to && d.get('status') === 'pending');
  if (!doc) {
    if (mine.size >= 10) return res.status(429).json({ error: 'too many invitations for one event' });
    const ref = db.doc(`invites/${crypto.randomBytes(15).toString('base64url')}`);
    await ref.set({
      eventId,
      eventName: ev.get('name') || 'an event',
      from: user.uid,
      fromName: (ev.get('names') || {})[user.uid] || user.name || 'Someone',
      to,
      status: 'pending',
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    doc = await ref.get();
  }
  const link = `${SITE}/hushlist/invite/${doc.id}`;
  let emailed = false;
  try {
    emailed = await sendMail({ to, from: doc.get('fromName'), event: doc.get('eventName'), link });
  } catch {
    /* the invite stands; the link can still be shared */
  }
  res.json({ link, emailed });
});
