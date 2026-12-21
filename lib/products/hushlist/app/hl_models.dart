// Plain data for the Hushlist app, read from and written to Firestore.
import 'package:cloud_firestore/cloud_firestore.dart';

import '../hl_theme.dart';

DateTime _dt(Object? v, [DateTime? fallback]) => v is Timestamp
    ? v.toDate()
    : (fallback ?? DateTime.fromMillisecondsSinceEpoch(0));

const priorityNames = ['Nice to have', 'Would love', 'Dying for it'];

/// What an occasion starts with; every value stays editable.
class OccasionPreset {
  final String name;
  final Ribbon ribbon;
  final int cap, gifts;
  final List<String> asks;
  final bool needsYear;
  const OccasionPreset(
    this.name,
    this.ribbon,
    this.cap,
    this.gifts,
    this.asks, {
    this.needsYear = true,
  });
}

const occasionPresets = <OccasionPreset>[
  OccasionPreset('Christmas', Ribbon.holly, 150, 4, [
    'A want',
    'A need',
    'To wear',
    'To read',
  ]),
  OccasionPreset('Anniversary', Ribbon.cobalt, 100, 1, ['For the two of us']),
  OccasionPreset('Birthday', Ribbon.saffron, 75, 3, [
    'Small',
    'Silly',
    'Sweet',
  ]),
  OccasionPreset("Valentine's", Ribbon.blush, 60, 2, [
    'A card they keep',
    'One treat',
  ]),
  OccasionPreset('Housewarming', Ribbon.pine, 200, 5, ['For the new place']),
];

class HLEvent {
  final String id, name, occasion, owner;
  final Ribbon ribbon;
  final int cap, gifts;
  final List<String> asks, members, agreed;
  final Map<String, String> names;

  /// How many gifts each member has taken (never which): what the unwrap counts parcels from.
  final Map<String, int> bought;
  final DateTime openOn, buyBy;
  final bool hidden;

  const HLEvent({
    required this.id,
    required this.name,
    required this.occasion,
    required this.owner,
    required this.ribbon,
    required this.cap,
    required this.gifts,
    required this.asks,
    required this.members,
    required this.agreed,
    required this.names,
    required this.bought,
    required this.openOn,
    required this.buyBy,
    required this.hidden,
  });

  factory HLEvent.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    return HLEvent(
      id: d.id,
      name: m['name'] as String? ?? 'Event',
      occasion: m['occasion'] as String? ?? '',
      owner: m['owner'] as String? ?? '',
      ribbon: Ribbon.values.firstWhere(
        (r) => r.name == m['ribbon'],
        orElse: () => Ribbon.holly,
      ),
      cap: (m['cap'] as num?)?.toInt() ?? 0,
      gifts: (m['gifts'] as num?)?.toInt() ?? 0,
      asks: List<String>.from(m['asks'] as List? ?? const []),
      members: List<String>.from(m['members'] as List? ?? const []),
      agreed: List<String>.from(m['agreed'] as List? ?? const []),
      names: Map<String, String>.from(m['names'] as Map? ?? const {}),
      bought: {
        for (final e in (m['bought'] as Map? ?? const {}).entries)
          e.key as String: (e.value as num).toInt(),
      },
      openOn: _dt(m['openOn']),
      buyBy: _dt(m['buyBy']),
      hidden: m['hidden'] as bool? ?? true,
    );
  }

  String? partnerOf(String uid) {
    for (final m in members) {
      if (m != uid) return m;
    }
    return null;
  }

  String nameOf(String? uid, {String fallback = 'Your partner'}) {
    final n = uid == null ? null : names[uid];
    return (n == null || n.trim().isEmpty)
        ? fallback
        : n.trim().split(' ').first;
  }

  bool get paired => members.length >= 2;
  bool get locked => agreed.length >= 2;
  bool get open => !DateTime.now().isBefore(openOn);
  int get daysToOpen => openOn.difference(DateTime.now()).inDays + 1;
}

class HLWish {
  final String id, owner, url, title, store, note, kind;
  final String? image;
  final num price, addedPrice;
  final int priority;
  final DateTime createdAt;

  const HLWish({
    required this.id,
    required this.owner,
    required this.url,
    required this.title,
    required this.store,
    required this.note,
    required this.kind,
    required this.image,
    required this.price,
    required this.addedPrice,
    required this.priority,
    required this.createdAt,
  });

  factory HLWish.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    final price = m['price'] as num? ?? 0;
    return HLWish(
      id: d.id,
      owner: m['owner'] as String? ?? '',
      url: m['url'] as String? ?? '',
      title: m['title'] as String? ?? 'Untitled',
      store: m['store'] as String? ?? '',
      note: m['note'] as String? ?? '',
      kind: m['kind'] as String? ?? '',
      image: m['image'] as String?,
      price: price,
      addedPrice: m['addedPrice'] as num? ?? price,
      priority: (m['priority'] as num?)?.toInt() ?? 1,
      createdAt: _dt(m['createdAt']),
    );
  }

  /// How much cheaper it is than when it was added; 0 when it has not dropped.
  num get drop => addedPrice > price ? addedPrice - price : 0;
}

class HLClaim {
  final String id, claimer, forUid, title, store;
  final String? image, wishId;
  final num price;
  final bool surprise;

  const HLClaim({
    required this.id,
    required this.claimer,
    required this.forUid,
    required this.title,
    required this.store,
    required this.image,
    required this.wishId,
    required this.price,
    required this.surprise,
  });

  factory HLClaim.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return HLClaim(
      id: d.id,
      claimer: m['claimer'] as String? ?? '',
      forUid: m['forUid'] as String? ?? '',
      title: m['title'] as String? ?? 'A surprise',
      store: m['store'] as String? ?? '',
      image: m['image'] as String?,
      wishId: m['wishId'] as String?,
      price: m['price'] as num? ?? 0,
      surprise: m['surprise'] as bool? ?? false,
    );
  }
}

enum Landing { nailed, close, notquite }

extension LandingText on Landing {
  String get label => switch (this) {
    Landing.nailed => 'Nailed it',
    Landing.close => 'Close',
    Landing.notquite => 'Not quite',
  };
}

/// Title key used to notice the same gift twice: lowercase letters and digits.
String giftKey(String title) =>
    title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

/// An invitation to an event, sent to an email address. [token] is the id and the secret in the link.
class HLInvitation {
  final String token, eventId, eventName, from, fromName, to, status;
  const HLInvitation({
    required this.token,
    required this.eventId,
    required this.eventName,
    required this.from,
    required this.fromName,
    required this.to,
    required this.status,
  });

  factory HLInvitation.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    return HLInvitation(
      token: d.id,
      eventId: m['eventId'] as String? ?? '',
      eventName: m['eventName'] as String? ?? 'an event',
      from: m['from'] as String? ?? '',
      fromName: m['fromName'] as String? ?? 'Someone',
      to: m['to'] as String? ?? '',
      status: m['status'] as String? ?? 'pending',
    );
  }

  bool get pending => status == 'pending';
}
