// Pure helpers for reading a product page. No Firebase in here, so they test
// with `node --test`.
const net = require('node:net');

/** True for any address a public product page should never resolve to. */
function isPrivateIp(ip) {
  if (net.isIPv6(ip)) {
    const v = ip.toLowerCase();
    if (v === '::1' || v === '::') return true;
    if (v.startsWith('fe80') || v.startsWith('fc') || v.startsWith('fd')) return true;
    const m = v.match(/^::ffff:(\d+\.\d+\.\d+\.\d+)$/);
    return m ? isPrivateIp(m[1]) : false;
  }
  const p = ip.split('.').map(Number);
  if (p.length !== 4 || p.some((n) => !Number.isInteger(n) || n < 0 || n > 255)) return true;
  const [a, b] = p;
  return (
    a === 0 || a === 10 || a === 127 || (a === 169 && b === 254) ||
    (a === 172 && b >= 16 && b <= 31) || (a === 192 && b === 168) ||
    (a === 100 && b >= 64 && b <= 127) || a >= 224
  );
}

const decode = (s) =>
  s
    .replace(/&amp;/g, '&').replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'")
    .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&#x27;/g, "'")
    .replace(/\s+/g, ' ').trim();

/** Value of the first <meta> whose name/property/itemprop is one of [keys]. */
function meta(html, keys) {
  const tags = html.match(/<meta\b[^>]*>/gi) || [];
  for (const k of keys) {
    for (const t of tags) {
      const key = t.match(/\b(?:property|name|itemprop)\s*=\s*["']([^"']+)["']/i);
      if (!key || key[1].toLowerCase() !== k) continue;
      const v = t.match(/\bcontent\s*=\s*["']([^"']*)["']/i);
      if (v && v[1].trim()) return decode(v[1]);
    }
  }
  return null;
}

function toPrice(v) {
  if (v == null) return null;
  const n = parseFloat(String(v).replace(/[^0-9.]/g, ''));
  return Number.isFinite(n) && n > 0 && n < 1e6 ? Math.round(n * 100) / 100 : null;
}

/** Walks every JSON-LD block, nested objects too, looking for a Product. */
function jsonLdProduct(html) {
  const blocks = html.match(/<script[^>]*application\/ld\+json[^>]*>([\s\S]*?)<\/script>/gi) || [];
  const stack = [];
  for (const b of blocks) {
    try {
      stack.push(JSON.parse(b.replace(/^<script[^>]*>|<\/script>$/gi, '')));
    } catch { /* a broken block is skipped */ }
  }
  while (stack.length) {
    const n = stack.shift();
    if (Array.isArray(n)) stack.push(...n);
    else if (n && typeof n === 'object') {
      const t = [].concat(n['@type'] || []);
      if (t.includes('Product') || t.includes('ProductGroup')) return n;
      for (const v of Object.values(n)) if (v && typeof v === 'object') stack.push(v);
    }
  }
  return null;
}

/** First usable price in an offer, an AggregateOffer, a list of them, or a ProductGroup's variants. */
function offerPrice(o, depth = 0) {
  if (!o || depth > 4) return null;
  if (Array.isArray(o)) {
    for (const x of o) {
      const p = offerPrice(x, depth + 1);
      if (p) return p;
    }
    return null;
  }
  if (typeof o !== 'object') return null;
  const spec = [].concat(o.priceSpecification || []).map((x) => x && x.price);
  return (
    toPrice(o.price) ?? toPrice(o.lowPrice) ?? toPrice(spec.find((x) => x != null)) ??
    offerPrice(o.offers, depth + 1) ?? offerPrice(o.hasVariant, depth + 1)
  );
}

/** Prices pages print without JSON-LD: microdata, data attributes, Amazon's markup, inline JSON. */
function pagePrice(html) {
  const tries = [
    /\bitemprop\s*=\s*["']price["'][^>]*\bcontent\s*=\s*["']([^"']+)["']/i,
    /\bcontent\s*=\s*["']([^"']+)["'][^>]*\bitemprop\s*=\s*["']price["']/i,
    /\bdata-(?:product-)?price\s*=\s*["']([\d.,]+)["']/i,
    /class\s*=\s*["'][^"']*\ba-offscreen\b[^"']*["'][^>]*>\s*[^\d<]{0,4}([\d.,]+)/i,
    /"(?:priceAmount|salePrice|currentPrice|finalPrice)"\s*:\s*"?([\d.,]+)/i,
    /"price"\s*:\s*"?(\d[\d,]*(?:\.\d{1,2})?)"?\s*[,}]/i,
  ];
  for (const r of tries) {
    const m = html.match(r);
    const p = m && toPrice(m[1].replace(/,(?=\d{3}\b)/g, ''));
    if (p) return p;
  }
  return null;
}

function parsePage(html, url) {
  const ld = jsonLdProduct(html);
  const ldImage = ld && [].concat(ld.image || [])[0];
  const host = new URL(url).hostname.replace(/^www\./, '');
  const titleTag = html.match(/<title[^>]*>([\s\S]*?)<\/title>/i);
  let image = (ldImage && (ldImage.url || ldImage)) || meta(html, ['og:image', 'twitter:image']);
  try {
    image = image ? new URL(image, url).toString() : null;
    if (image && !/^https?:/.test(image)) image = null;
  } catch { image = null; }
  return {
    title: (ld && ld.name && decode(String(ld.name))) || meta(html, ['og:title', 'twitter:title']) || (titleTag && decode(titleTag[1])) || null,
    image,
    store: meta(html, ['og:site_name']) || host,
    price:
      offerPrice(ld && (ld.offers || ld.hasVariant)) ??
      toPrice(meta(html, ['product:sale_price:amount', 'product:price:amount', 'og:price:amount', 'twitter:data1', 'price'])) ??
      pagePrice(html),
  };
}

/** What the link alone says, for stores that wall off their pages: the store, and a name from the slug. */
function parseUrl(url) {
  const u = new URL(url);
  let best = [];
  for (const seg of u.pathname.split('/')) {
    let s = seg;
    try { s = decodeURIComponent(seg); } catch { /* keep it raw */ }
    if (/^[a-z]{2}(?:[-_][a-z]{2})?$/i.test(s)) continue; // en-us, fr
    // Drop ids (26155516, B0D1XD1ZV3) but keep short numbers like "Pro 2".
    const words = s.replace(/\.\w+$/, '').split(/[-_+\s]+/).filter((w) => w && !(/\d/.test(w) && w.length > 3) && /^[\p{L}\d'&]+$/u.test(w));
    if (words.filter((w) => /\p{L}{2}/u.test(w)).length >= 2 && words.length > best.length) best = words;
  }
  return {
    title: best.length ? best.map((w) => w[0].toUpperCase() + w.slice(1)).join(' ') : null,
    image: null,
    store: u.hostname.replace(/^www\./, ''),
    price: null,
    fromLink: true,
  };
}

module.exports = { isPrivateIp, parsePage, parseUrl, toPrice };
