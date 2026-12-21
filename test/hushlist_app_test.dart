import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supremolabs/products/hushlist/app/hl_app_page.dart';
import 'package:supremolabs/products/hushlist/app/hl_event_view.dart';
import 'package:supremolabs/products/hushlist/app/hl_models.dart';
import 'package:supremolabs/products/hushlist/doc/hl_doc.dart';
import 'package:supremolabs/products/hushlist/hl_chrome.dart';
import 'package:supremolabs/products/hushlist/hl_theme.dart';

import 'support/test_fonts.dart';

HLEvent _event() => HLEvent(
  id: 'ABCD2345',
  name: 'Christmas 2026 with a rather long event name to wrap',
  occasion: 'Christmas',
  owner: 'a',
  ribbon: Ribbon.holly,
  cap: 150,
  gifts: 4,
  asks: const ['A want', 'A need', 'To wear', 'To read'],
  members: const ['a', 'b'],
  agreed: const ['a', 'b'],
  names: const {'a': 'Mara', 'b': 'Theo'},
  bought: const {'b': 2},
  openOn: DateTime(2026, 12, 25),
  buyBy: DateTime(2026, 12, 20),
  hidden: true,
);

/// The forms and sheets that do not need a signed-in user, at every width, in
/// both papers and at larger text. An overflow throws, so a clean pump passes.
void main() {
  setUpAll(loadTestFonts);

  test('priceParse accepts money and rejects nonsense', () {
    expect(parsePrice(r'$1,060.50'), 1060.5);
    expect(parsePrice('abc'), isNull);
    expect(parsePrice('0'), isNull);
    expect(giftKey('Cast-Iron Pan!'), giftKey('cast iron pan'));
  });

  // The fiancée's scroll: making an account was taller than a phone's window.
  testWidgets('sign in and make an account fit a phone window', (t) async {
    t.view.physicalSize = const Size(393, 660);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: HLScope(
          child: Builder(
            builder: (context) => const HLDocPage(
              color: Color(0xFF17130F),
              child: HLFrame(body: HLAuth()),
            ),
          ),
        ),
      ),
    );
    double extent() => t
        .state<ScrollableState>(find.byType(Scrollable).first)
        .position
        .maxScrollExtent;
    await t.pump();
    expect(extent(), 0);
    await t.tap(find.text('Make an account'));
    await t.pump();
    expect(extent(), 0);
  });

  final screens = <String, Widget Function()>{
    'auth': () => const HLAuth(),
    'create': () => HLCreate(onBack: () {}, onDone: (_) {}),
    'join': () => HLJoin(onBack: () {}, onDone: (_) {}),
    'add wish': () =>
        HLAddWish(e: _event(), partnerName: 'Theo', onDone: () {}),
  };
  const sizes = {
    'small phone': Size(320, 640),
    'phone': Size(390, 844),
    'tablet': Size(768, 1024),
    'desktop': Size(1440, 900),
  };

  for (final s in screens.entries) {
    for (final z in sizes.entries) {
      for (final dark in [false, true]) {
        testWidgets('${s.key} ${z.key} ${dark ? 'dark' : 'light'} x1.4', (
          tester,
        ) async {
          tester.view.physicalSize = z.value;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: z.value,
                platformBrightness: dark ? Brightness.dark : Brightness.light,
                textScaler: const TextScaler.linear(1.4),
              ),
              child: MaterialApp(
                home: HLScope(
                  child: Scaffold(
                    body: SingleChildScrollView(child: s.value()),
                  ),
                ),
              ),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
