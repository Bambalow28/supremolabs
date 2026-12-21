import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// Tests would otherwise draw every glyph as a full-width block, which
/// overflows everywhere. Roboto (shipped with the SDK) stands in for the
/// Google fonts at roughly their widths, so an overflow result means something.
Future<void> loadTestFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  final dir =
      '${Platform.environment['HOME']}/Documents/FlutterVersions/flutter/bin/cache/artifacts/material_fonts';
  ByteData bytes(String n) =>
      ByteData.view(File('$dir/$n').readAsBytesSync().buffer);
  final reg = bytes('Roboto-Regular.ttf');
  final bold = bytes('Roboto-Bold.ttf');
  final names = {
    'YoungSerif_regular': bold,
    'HankenGrotesk_regular': reg,
    'HankenGrotesk_500': reg,
    'HankenGrotesk_600': bold,
    'HankenGrotesk_700': bold,
    'HankenGrotesk_800': bold,
    'BigShouldersDisplay_800': bold,
  };
  for (final e in names.entries) {
    final l = FontLoader(e.key)..addFont(Future.value(e.value));
    await l.load();
  }
}
