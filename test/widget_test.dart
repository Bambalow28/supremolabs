import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:supremolabs/app/router.dart';
import 'package:supremolabs/data/products.dart';
import 'package:supremolabs/main.dart';
import 'package:supremolabs/theme/sl_theme.dart';

void main() {
  testWidgets('home opens on the study and lays every app on the desk', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SupremoLabsApp());
    await tester.pump();

    expect(find.text('SUPREMO LABS'), findsWidgets);
    expect(find.text('PICK UP A FILE'), findsOneWidget);
    expect(find.textContaining('apps. One family.'), findsOneWidget);
    for (final p in products) {
      expect(
        find.bySemanticsLabel(
          RegExp('^${RegExp.escape(p.name)}, .*Open the file'),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('picking up a file opens its dossier, and it closes again', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 810);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SupremoLabsApp());
    await tester.pump(const Duration(seconds: 6));

    final p = products.firstWhere((p) => p.story != null);
    await tester.tap(
      find.bySemanticsLabel(RegExp('^${RegExp.escape(p.name)}, .*Open the file')),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('THE TROUBLE'), findsOneWidget);

    await tester.tap(find.text('CLOSE THE FILE'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('THE TROUBLE'), findsNothing);
  });

  testWidgets('the lineup centres the first release and offers only shipped '
      'products as destinations', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SupremoLabsApp());
    await tester.pump();

    final first = products.first;
    expect(find.text(first.name), findsWidgets);
    expect(first.live, isTrue);
    expect(find.text('OPEN THE FILE'), findsOneWidget);
  });

  testWidgets('the reel moves on by itself after a one-second hold', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SupremoLabsApp());
    await tester.pump();
    final second = 'SL 002 · ${products[1].category}'.toUpperCase();
    expect(find.text(second), findsNothing);
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text(second), findsOneWidget);
  });

  for (final size in const [Size(390, 844), Size(820, 1180), Size(1440, 900)]) {
    testWidgets('home lays out without overflow at ${size.width.toInt()}w', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(const SupremoLabsApp());
      // Through the intro, a scroll into the lineup, and a few reel pages.
      await tester.pump(const Duration(seconds: 4));
      await tester.drag(
        find.byType(SingleChildScrollView).first,
        Offset(0, -size.height * 1.7),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }

  test('every live product has a route registered, with a ground color', () {
    for (final p in products.where((p) => p.live)) {
      expect(
        pages.containsKey(p.route),
        isTrue,
        reason: '${p.name} has no route',
      );
      expect(
        p.ground,
        isNotNull,
        reason: '${p.name} has a route but no ground',
      );
    }
    // Unknown paths aren't in the map — GoRouter's errorBuilder falls them
    // home instead (see appRouter's errorBuilder).
    expect(pages.containsKey('/nope'), isFalse);
  });

  test(
    'routes rise in over the destination line colour, not a Material cut',
    () {
      final page = LineSweepPage(
        path: '/travelsync',
        builder: pages['/travelsync']!,
        line: SLColors.accent,
      );
      expect(page, isNot(isA<MaterialPage<dynamic>>()));
      expect(page.transitionDuration, const Duration(milliseconds: 760));
    },
  );

  test('every app has privacy and support routes', () {
    for (final a in [
      'diamo',
      'notesync',
      'papersync',
      'plansync',
      'stagehand',
      'stanverse',
      'vestiary',
    ]) {
      expect(pages.containsKey('/$a/privacy'), isTrue, reason: a);
      expect(pages.containsKey('/$a/support'), isTrue, reason: a);
    }
    expect(pages.containsKey('/stanverse/terms'), isTrue);
  });
}
