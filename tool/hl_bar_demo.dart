// Local-only check of the event screen's bottom bar in a real phone browser (no sign-in). Build with
// `flutter build web -t tool/hl_bar_demo.dart`, serve, open /hushlist/demo?open=1&bought=0. Never deployed.
import 'package:flutter/material.dart';
import 'package:supremolabs/products/hushlist/app/hl_event_view.dart';
import 'package:supremolabs/products/hushlist/app/hl_models.dart';
import 'package:supremolabs/products/hushlist/doc/hl_doc.dart';
import 'package:supremolabs/products/hushlist/hl_chrome.dart';
import 'package:supremolabs/products/hushlist/hl_parts.dart';
import 'package:supremolabs/products/hushlist/hl_theme.dart';

Stream<T> _v<T>(T v) => Stream.multi((c) => c.add(v));

void main() {
  final q = Uri.base.queryParameters;
  final open = q['open'] == '1';
  final n = int.tryParse(q['wishes'] ?? '') ?? 8;
  final wishes = [
    for (var i = 0; i < n; i++)
      HLWish(
        id: 'w$i',
        owner: 'b',
        url: 'https://example.com/$i',
        title: 'Sample gift ${i + 1}',
        store: 'Store',
        note: '',
        kind: '',
        image: 'art:${Art.values[i % Art.values.length].name}',
        price: 20 + i * 7,
        addedPrice: 20 + i * 7,
        priority: i % 3,
        createdAt: DateTime(2026, 11, 20),
      ),
  ];
  final now = DateTime.now();
  final e = HLEvent(
    id: 'DEMO2345',
    name: 'Christmas 2026',
    occasion: 'Christmas',
    owner: 'a',
    ribbon: Ribbon.holly,
    cap: 150,
    gifts: 4,
    asks: const [],
    members: const ['a', 'b'],
    agreed: const ['a', 'b'],
    names: const {'a': 'Mara', 'b': 'Theo'},
    bought: {'b': int.tryParse(q['bought'] ?? '') ?? 2},
    openOn: open ? now : now.add(const Duration(days: 16)),
    buyBy: now.add(const Duration(days: 10)),
    hidden: true,
  );
  HLClaim claim(HLWish w) => HLClaim(
    id: 'c-${w.id}',
    claimer: 'b',
    forUid: 'a',
    title: w.title,
    store: w.store,
    image: w.image,
    wishId: w.id,
    price: w.price,
    surprise: false,
  );
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      builder: (context, child) =>
          PageFrame(child: WindowFrame(color: null, child: child!)),
      home: HLScope(
        child: Builder(
          builder: (context) => HLDocPage(
            color: HLScope.of(context).paper,
            child: HLFrame(
              body: HLMe(
                uid: 'a',
                child: HLEventView(
                  eventId: e.id,
                  onBack: () {},
                  tab: int.tryParse(q['tab'] ?? '') ?? 0,
                  data: HLEventData(
                    event: _v(e),
                    wishes: _v(wishes),
                    mine: _v(const <HLClaim>[]),
                    ratings: _v(const <String, Landing>{}),
                    invites: _v(const []),
                    forMe: () => _v([for (final w in wishes.take(4)) claim(w)]),
                    history: Future.value(const []),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
