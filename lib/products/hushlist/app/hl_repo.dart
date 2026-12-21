// Everything Hushlist reads and writes. The security that matters is in
// firestore.rules (a wish's owner can never read the claim on it before the
// opening day); this file only asks for what the rules will allow.
import 'dart:convert';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;

import '../../../app/backends.dart';
import 'hl_models.dart';
import 'hl_options.dart';

/// What the link reader found. Any field can be null: the person fixes it.
class LinkInfo {
  final String? title, image, store;
  final num? price;

  /// The store walled off its page, so this is only what the link says.
  final bool fromLink;
  const LinkInfo({
    this.title,
    this.image,
    this.store,
    this.price,
    this.fromLink = false,
  });
}

class HLRepo {
  HLRepo._();

  static Future<void>? _ready;

  /// The backends are up and sign-in is kept on this device (it survives closing the tab and the browser).
  static Future<void> get ready => _ready ??= backendsReady.then((_) async {
    try {
      await auth.setPersistence(Persistence.LOCAL);
    } catch (_) {
      // Not the web: the native SDK already keeps the session.
    }
  });

  static FirebaseApp get _app => Firebase.app('hushlist');
  static FirebaseAuth get auth => FirebaseAuth.instanceFor(app: _app);
  static FirebaseFirestore get db => FirebaseFirestore.instanceFor(app: _app);

  @visibleForTesting
  static String? debugUid;
  static String get uid => debugUid ?? auth.currentUser!.uid;
  static String get myName => auth.currentUser?.displayName ?? '';

  static DocumentReference<Map<String, dynamic>> _event(String id) =>
      db.collection('events').doc(id);

  // ── events ──────────────────────────────────────────────────────────────

  static Stream<List<HLEvent>> myEvents() => db
      .collection('events')
      .where('members', arrayContains: uid)
      .snapshots()
      .map(
        (s) =>
            s.docs.map(HLEvent.fromDoc).toList()
              ..sort((a, b) => a.openOn.compareTo(b.openOn)),
      );

  static Stream<HLEvent?> event(String id) =>
      _event(id).snapshots().map((d) => d.exists ? HLEvent.fromDoc(d) : null);

  /// Join codes skip look-alikes (0/O, 1/I) so they survive being read aloud.
  static String _code() {
    const a = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    return List.generate(8, (_) => a[r.nextInt(a.length)]).join();
  }

  static Future<String> createEvent({
    required String name,
    required OccasionPreset occasion,
    required int cap,
    required int gifts,
    required List<String> asks,
    required DateTime openOn,
    required DateTime buyBy,
    required bool hidden,
  }) async {
    final id = _code();
    await _event(id).set({
      'name': name,
      'occasion': occasion.name,
      'ribbon': occasion.ribbon.name,
      'cap': cap,
      'gifts': gifts,
      'asks': asks,
      'openOn': Timestamp.fromDate(openOn),
      'buyBy': Timestamp.fromDate(buyBy),
      'hidden': hidden,
      'owner': uid,
      'members': [uid],
      'agreed': [uid],
      'names': {uid: myName},
      'createdAt': FieldValue.serverTimestamp(),
    });
    return id;
  }

  /// Reads an event by its code, for the "are you sure" step of joining.
  static Future<HLEvent?> peek(String code) async {
    final d = await _event(code.trim().toUpperCase()).get();
    return d.exists ? HLEvent.fromDoc(d) : null;
  }

  static Future<void> join(HLEvent e) => _event(e.id).update({
    'members': FieldValue.arrayUnion([uid]),
    'names.$uid': myName,
  });

  static Future<void> shakeOnIt(String id) => _event(id).update({
    'agreed': FieldValue.arrayUnion([uid]),
  });

  // ── wishes ──────────────────────────────────────────────────────────────

  static Stream<List<HLWish>> wishes(String eventId) => _event(eventId)
      .collection('wishes')
      .snapshots()
      .map((s) => s.docs.map(HLWish.fromDoc).toList());

  static Future<void> addWish(
    String eventId, {
    required String url,
    required String title,
    required String store,
    required num price,
    required String? image,
    required int priority,
    required String note,
    required String kind,
  }) => _event(eventId).collection('wishes').add({
    'owner': uid,
    'url': url,
    'title': title,
    'store': store,
    'price': price,
    'addedPrice': price,
    'image': image,
    'priority': priority,
    'note': note,
    'kind': kind,
    'createdAt': FieldValue.serverTimestamp(),
    'checkedAt': FieldValue.serverTimestamp(),
  });

  static Future<void> deleteWish(String eventId, String id) =>
      _event(eventId).collection('wishes').doc(id).delete();

  // ── claims ──────────────────────────────────────────────────────────────

  /// What I have taken. A recipient can't read these before the opening day,
  /// which is why the query is on `claimer`, not `forUid`.
  static Stream<List<HLClaim>> myClaims(String eventId) => _event(eventId)
      .collection('claims')
      .where('claimer', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(HLClaim.fromDoc).toList());

  /// Gifts for me. Only readable once the day has come.
  static Stream<List<HLClaim>> giftsForMe(String eventId) => _event(eventId)
      .collection('claims')
      .where('forUid', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(HLClaim.fromDoc).toList());

  /// A claim and the count of gifts its claimer has taken move together, so the other person can see how many parcels are
  /// waiting (never what is in them) and so the gift limit can be enforced in firestore.rules.
  static Future<void> _claimed(
    String eventId,
    DocumentReference<Map<String, dynamic>> ref,
    Map<String, Object?> data,
    int by,
  ) {
    final batch = db.batch();
    if (by > 0) {
      batch.set(ref, data);
    } else {
      batch.delete(ref);
    }
    batch.update(_event(eventId), {'bought.$uid': FieldValue.increment(by)});
    return batch.commit();
  }

  static Future<void> claim(String eventId, HLWish w) =>
      _claimed(eventId, _event(eventId).collection('claims').doc(w.id), {
        'claimer': uid,
        'forUid': w.owner,
        'wishId': w.id,
        'title': w.title,
        'store': w.store,
        'image': w.image,
        'price': w.price,
        'surprise': false,
        'createdAt': FieldValue.serverTimestamp(),
      }, 1);

  static Future<void> claimSurprise(
    String eventId,
    String forUid,
    String title,
    num price,
  ) => _claimed(eventId, _event(eventId).collection('claims').doc(), {
    'claimer': uid,
    'forUid': forUid,
    'wishId': null,
    'title': title,
    'store': '',
    'image': null,
    'price': price,
    'surprise': true,
    'createdAt': FieldValue.serverTimestamp(),
  }, 1);

  static Future<void> unclaim(String eventId, String id) => _claimed(
    eventId,
    _event(eventId).collection('claims').doc(id),
    const {},
    -1,
  );

  // ── ratings and the shelf ───────────────────────────────────────────────

  static Stream<Map<String, Landing>> ratings(String eventId) => _event(eventId)
      .collection('ratings')
      .snapshots()
      .map(
        (s) => {
          for (final d in s.docs)
            d.id: Landing.values.firstWhere(
              (l) => l.name == d.data()['value'],
              orElse: () => Landing.close,
            ),
        },
      );

  static Future<void> rate(String eventId, HLClaim c, Landing l) =>
      _event(eventId).collection('ratings').doc(c.id).set({
        'forUid': uid,
        'giver': c.claimer,
        'value': l.name,
        'at': FieldValue.serverTimestamp(),
      });

  /// Everything I have given in events that have already opened.
  static Future<List<ShelfEntry>> shelf() async {
    final events = await db
        .collection('events')
        .where('members', arrayContains: uid)
        .get();
    final out = <ShelfEntry>[];
    for (final doc in events.docs) {
      final e = HLEvent.fromDoc(doc);
      if (!e.open) continue;
      final claims = await doc.reference
          .collection('claims')
          .where('claimer', isEqualTo: uid)
          .get();
      final rated = await ratings(e.id).first;
      out.add(ShelfEntry(e, claims.docs.map(HLClaim.fromDoc).toList(), rated));
    }
    out.sort((a, b) => b.event.openOn.compareTo(a.event.openOn));
    return out;
  }

  // ── invitations ─────────────────────────────────────────────────────────

  static String get email => (auth.currentUser?.email ?? '').toLowerCase();

  /// Stores an invitation for [to] and has it emailed. The link comes back either way, to share by hand if mail is not set up.
  static Future<InviteSent> sendInvite(String eventId, String to) async {
    final token = await auth.currentUser!.getIdToken();
    final res = await http
        .post(
          Uri.parse(hushlistSendInviteUrl),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'eventId': eventId, 'email': to}),
        )
        .timeout(const Duration(seconds: 20));
    final m = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw StateError(
        m['error'] as String? ?? "Couldn't send that invitation.",
      );
    }
    return InviteSent(m['link'] as String, m['emailed'] == true);
  }

  /// What I have sent for one event.
  static Stream<List<HLInvitation>> sentInvites(String eventId) => db
      .collection('invites')
      .where('eventId', isEqualTo: eventId)
      .where('from', isEqualTo: uid)
      .snapshots()
      .map((s) => s.docs.map(HLInvitation.fromDoc).toList());

  /// Invitations waiting for me, matched on the email I signed in with.
  static Stream<List<HLInvitation>> myInvites() => db
      .collection('invites')
      .where('to', isEqualTo: email)
      .where('status', isEqualTo: 'pending')
      .snapshots()
      .map((s) => s.docs.map(HLInvitation.fromDoc).toList());

  /// One invitation by its link's token; readable before signing in.
  static Future<HLInvitation?> invite(String token) async {
    final d = await db.collection('invites').doc(token).get();
    return d.exists ? HLInvitation.fromDoc(d) : null;
  }

  /// Answers an invitation. Accepting also joins the event.
  static Future<void> respond(HLInvitation i, {required bool accept}) async {
    await db.collection('invites').doc(i.token).update({
      'status': accept ? 'accepted' : 'declined',
      'by': uid,
    });
    if (accept) {
      final e = await peek(i.eventId);
      if (e == null) throw StateError('That event is gone.');
      if (!e.members.contains(uid)) await join(e);
    }
  }

  static Future<void> cancelInvite(String token) =>
      db.collection('invites').doc(token).delete();

  // ── link reading ────────────────────────────────────────────────────────

  /// Asks the readLink function what a product page says. Throws a plain
  /// message when it can't, so the form can fall back to typing.
  static Future<LinkInfo> readLink(String url) async {
    final token = await auth.currentUser!.getIdToken();
    final res = await http
        .get(
          Uri.parse(hushlistReadLinkUrl).replace(queryParameters: {'url': url}),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) {
      throw StateError(
        "That store wouldn't let us read the page. Type it in instead.",
      );
    }
    final m = jsonDecode(res.body) as Map<String, dynamic>;
    return LinkInfo(
      title: m['title'] as String?,
      image: m['image'] as String?,
      store: m['store'] as String?,
      price: m['price'] as num?,
      fromLink: m['fromLink'] == true,
    );
  }
}

class InviteSent {
  final String link;
  final bool emailed;
  const InviteSent(this.link, this.emailed);
}

class ShelfEntry {
  final HLEvent event;
  final List<HLClaim> gave;
  final Map<String, Landing> landed;
  const ShelfEntry(this.event, this.gave, this.landed);
}
