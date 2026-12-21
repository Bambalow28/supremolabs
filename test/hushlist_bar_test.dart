import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supremolabs/products/hushlist/app/hl_event_view.dart';
import 'package:supremolabs/products/hushlist/app/hl_forms.dart';
import 'package:supremolabs/products/hushlist/app/hl_models.dart';
import 'package:supremolabs/products/hushlist/doc/hl_doc.dart';
import 'package:supremolabs/products/hushlist/hl_chrome.dart';
import 'package:supremolabs/products/hushlist/hl_parts.dart';
import 'package:supremolabs/products/hushlist/hl_theme.dart';

import 'support/test_fonts.dart';

HLEvent _event() => HLEvent(
  id: 'ABCD2345',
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
  bought: const {},
  openOn: DateTime.now().add(const Duration(days: 16)),
  buyBy: DateTime.now().add(const Duration(days: 10)),
  hidden: true,
);

/// The event's tabs sit on the screen's bottom edge, at every size, and a sheet ends there too.
void main() {
  setUpAll(loadTestFonts);

  const sizes = {
    'small phone': Size(320, 640),
    'phone': Size(390, 844),
    'tablet': Size(768, 1024),
    'desktop': Size(1440, 900),
  };
  for (final z in sizes.entries) {
    for (final tab in [0, 1, 2]) {
      testWidgets('tabs on the floor, ${z.key}, tab $tab', (tester) async {
        tester.view.physicalSize = z.value;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: HLScope(
              child: HLDocPage(
                color: const Color(0xFFF4ECDF),
                child: HLFrame(
                  body: HLMe(
                    uid: 'a',
                    child: HLEventView(
                      eventId: 'ABCD2345',
                      onBack: () {},
                      tab: tab,
                      data: HLEventData(
                        event: Stream.value(_event()),
                        wishes: Stream.value(const []),
                        mine: Stream.value(const []),
                        ratings: Stream.value(const {}),
                        invites: Stream.value(const []),
                        forMe: () => Stream.value(const []),
                        history: Future.value(const []),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        // The pinned bar, not its unseen copy at the content's end (the one under an Opacity).
        final pinned = find
            .byWidgetPredicate((w) => w is HLEventBar)
            .evaluate()
            .where((e) => e.findAncestorWidgetOfExactType<Opacity>() == null);
        expect(pinned.length, 1);
        final e = pinned.single;
        final bottom = (e.renderObject! as RenderBox)
            .localToGlobal(Offset(0, e.size!.height))
            .dy;
        expect(bottom, z.value.height);

        // A sheet opened from the page ends on the same edge.
        showHLSheet<void>(
          tester.element(find.byType(HLEventView)),
          (_) => const SizedBox(height: 80, key: Key('sheet')),
        );
        await tester.pumpAndSettle();
        final sheet = find.ancestor(
          of: find.byKey(const Key('sheet')),
          matching: find.byType(Container),
        );
        expect(tester.getBottomLeft(sheet.first).dy, z.value.height);
        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('tabs stay put while the page scrolls', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final wishes = [
      for (var i = 0; i < 30; i++)
        HLWish(
          id: 'w$i',
          owner: 'b',
          url: 'https://example.com/$i',
          title: 'Gift $i',
          store: 'Store',
          note: '',
          kind: '',
          image: 'art:${Art.mug.name}',
          price: 20,
          addedPrice: 20,
          priority: 1,
          createdAt: DateTime(2026, 11, 20),
        ),
    ];
    Stream<T> v<T>(T x) => Stream.multi((c) => c.add(x));
    await tester.pumpWidget(
      MaterialApp(
        home: HLScope(
          child: HLDocPage(
            color: const Color(0xFFF4ECDF),
            child: HLFrame(
              body: HLMe(
                uid: 'a',
                child: HLEventView(
                  eventId: 'ABCD2345',
                  onBack: () {},
                  data: HLEventData(
                    event: v(_event()),
                    wishes: v(wishes),
                    mine: v(const <HLClaim>[]),
                    ratings: v(const <String, Landing>{}),
                    invites: v(const []),
                    forMe: () => v(const <HLClaim>[]),
                    history: Future.value(const []),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    double bottom() {
      final e = find
          .byWidgetPredicate((w) => w is HLEventBar)
          .evaluate()
          .where((e) => e.findAncestorWidgetOfExactType<Opacity>() == null)
          .single;
      return (e.renderObject! as RenderBox)
          .localToGlobal(Offset(0, e.size!.height))
          .dy;
    }

    expect(bottom(), 844);
    final page = tester
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position;
    for (final y in <double>[400, 392, 404, 300, 0]) {
      page.jumpTo(y);
      await tester.pump();
      expect(bottom(), 844);
    }
  });
}
