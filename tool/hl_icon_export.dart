// Renders Hushlist's app icon from the same painter the nav uses:
//   flutter test tool/hl_icon_export.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supremolabs/products/hushlist/hl_logo.dart';

void main() {
  test('export assets/icons/hushlist.png', () async {
    const px = 512.0;
    final rec = ui.PictureRecorder();
    const HLMarkPainter(
      ground: Color(0xFFB8322A), // holly ribbon
      tag: Color(0xFFFFF8F0),
      lines: Color(0xFF221C18),
      seal: Color(0xFFB8322A),
      eyelet: Color(0xFFB8322A),
      string: Color(0xFFC79F72),
    ).paint(Canvas(rec), const Size.square(px));
    final img = await rec.endRecording().toImage(px.toInt(), px.toInt());
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File(
      'assets/icons/hushlist.png',
    ).writeAsBytesSync(png!.buffer.asUint8List());
  });
}
