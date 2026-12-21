import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supremolabs/products/hushlist/app/hl_event_view.dart';
import 'package:supremolabs/products/hushlist/app/hl_forms.dart';
import 'package:supremolabs/products/hushlist/app/hl_invite_page.dart';
import 'package:supremolabs/products/hushlist/app/hl_models.dart';
import 'package:supremolabs/products/hushlist/app/hl_repo.dart';
import 'package:supremolabs/products/hushlist/hl_theme.dart';

import 'support/test_fonts.dart';

HLEvent _event({bool open = false}) => HLEvent(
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
  names: const {'a': 'Mara', 'b': 'Theodore-Alexander'},
  bought: const {'b': 3},
  openOn: open
      ? DateTime.now().subtract(const Duration(days: 1))
      : DateTime.now().add(const Duration(days: 16)),
  buyBy: DateTime(2026, 12, 20),
  hidden: true,
);

HLWish _wish(int i, String owner) => HLWish(
  id: 'w$i',
  owner: owner,
  url: 'https://example.com/$i',
  title: i.isEven
      ? 'Pour-over coffee set with a gooseneck kettle, matte green, 600ml edition'
      : 'Mug',
  store: 'Kiln & Co. Homewares and Studio',
  note: i == 1
      ? 'The green one, size medium, not the glossy one please, thank you very much'
      : '',
  kind: 'A want',
  image: null,
  price: i == 3 ? 1249.99 : 58 + i * 20,
  addedPrice: i == 2 ? 120 : 58 + i * 20,
  priority: i % 3,
  createdAt: DateTime(2026, 12, i + 1),
);

HLClaim _claim(int i, {String title = 'Cast-iron pan, enamelled, deep'}) =>
    HLClaim(
      id: 'c$i',
      claimer: 'a',
      forUid: 'b',
      title: title,
      store: 'Lodge',
      image: null,
      wishId: 'w$i',
      price: 84,
      surprise: false,
    );

/// The signed-in screens, with data that is as long as real data gets, at the widths phones come in.
void main() {
  setUpAll(() {
    HLRepo.debugUid = 'a';
    return loadTestFonts();
  });
  tearDownAll(() => HLRepo.debugUid = null);

  final wishes = [for (var i = 0; i < 5; i++) _wish(i, i < 3 ? 'b' : 'a')];
  final screens = <String, Widget Function()>{
    'tabs': () => HLSegmented(
      labels: const ['Their list', 'My list', 'Rules', 'Unwrap'],
      on: 0,
      onChanged: (_) {},
    ),
    'invitation page': () => const InviteView(
      't',
      signedIn: false,
      preset: HLInvitation(
        token: 't',
        eventId: 'ABCD2345',
        eventName: 'Christmas 2026 with a rather long event name to wrap',
        from: 'a',
        fromName: 'Theodore-Alexander',
        to: 'someone.with.a.very.long.address@a-long-company-domain.example.com',
        status: 'pending',
      ),
    ),
    'invite': () => HLInvitePanel(
      _event(),
      invites: Stream.value([
        const HLInvitation(
          token: 't1',
          eventId: 'ABCD2345',
          eventName: 'Christmas',
          from: 'a',
          fromName: 'Mara',
          to: 'someone.with.a.very.long.address@a-long-company-domain.example.com',
          status: 'pending',
        ),
        const HLInvitation(
          token: 't2',
          eventId: 'ABCD2345',
          eventName: 'Christmas',
          from: 'a',
          fromName: 'Mara',
          to: 'theo@example.com',
          status: 'declined',
        ),
      ]),
    ),
    'their list': () => HLTheirs(
      e: _event(),
      wishes: Stream.value(wishes),
      mine: Stream.value([
        _claim(0),
        _claim(1, title: 'Something not on the list at all'),
      ]),
      history: Future.value(const []),
      partner: 'b',
      pName: 'Theodore-Alexander',
    ),
    'my list': () => HLMine(
      e: _event(),
      wishes: Stream.value(wishes),
      pName: 'Theodore-Alexander',
    ),
    'rules': () => HLRulesTab(e: _event()),
    'unwrap before': () => HLUnwrapTab(
      e: _event(),
      forMe: null,
      mine: Stream.value([_claim(0)]),
      ratings: const Stream.empty(),
      pName: 'Theodore-Alexander',
    ),
    'unwrap after': () => HLUnwrapTab(
      e: _event(open: true),
      forMe: Stream.value([for (var i = 0; i < 3; i++) _claim(i)]),
      mine: Stream.value([_claim(0)]),
      ratings: Stream.value(const {}),
      pName: 'Theodore-Alexander',
    ),
  };
  const sizes = {
    'small phone': Size(320, 640),
    'phone': Size(390, 844),
    'tablet': Size(768, 1024),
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
                    body: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: s.value(),
                    ),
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
