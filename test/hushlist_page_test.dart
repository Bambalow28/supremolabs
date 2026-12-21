import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supremolabs/products/hushlist/hushlist_page.dart';

import 'support/test_fonts.dart';

/// Every width the page is built for, in light and dark, with larger text:
/// a layout overflow throws, so a clean pump is the check.
void main() {
  setUpAll(loadTestFonts);
  const sizes = {
    'small phone': Size(320, 700),
    'phone': Size(390, 844),
    'tablet': Size(768, 1024),
    'laptop': Size(1100, 800),
    'desktop': Size(1440, 900),
  };
  for (final e in sizes.entries) {
    for (final dark in [false, true]) {
      for (final scale in [1.0, 1.4]) {
        testWidgets('${e.key} ${dark ? 'dark' : 'light'} x$scale', (
          tester,
        ) async {
          tester.view.physicalSize = e.value;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.platformBrightnessTestValue = dark
              ? Brightness.dark
              : Brightness.light;
          addTearDown(() {
            tester.view.reset();
            tester.platformDispatcher.clearAllTestValues();
          });
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(
                size: e.value,
                platformBrightness: dark ? Brightness.dark : Brightness.light,
                textScaler: TextScaler.linear(scale),
              ),
              child: const MaterialApp(home: HushlistPage()),
            ),
          );
          await tester.pump(const Duration(milliseconds: 100));
          // Walk the whole page so every lazily built section is laid out.
          final scroll = find.byType(SingleChildScrollView).first;
          for (var i = 0; i < 14; i++) {
            await tester.drag(scroll, const Offset(0, -700));
            await tester.pump(const Duration(milliseconds: 80));
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
