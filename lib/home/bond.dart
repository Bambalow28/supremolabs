// The home page's own palette and type — the spy-film world from
// mockups/bond/home.html. Scoped to the home surface: product pages keep the
// studio's graphite ground and Big Shoulders, so this lives beside the page
// that uses it rather than in sl_theme.dart.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class Bond {
  static const ink = Color(0xFF050505);
  static const ivory = Color(0xFFEEE6D3);
  static const gold = Color(0xFFCDB27A);
  static const goldDim = Color(0xFF7A6233);
  static const mute = Color(0xFF8A8372);
  static const live = Color(0xFF6FB589);

  /// Expo-out — the page's one easing.
  static const ease = Cubic(0.16, 1, 0.3, 1);

  static TextStyle bodoni(double size, {Color color = ivory, double? ls}) =>
      GoogleFonts.bodoniModa(
        fontSize: size,
        fontWeight: FontWeight.w500,
        color: color,
        height: 1.0,
        letterSpacing: ls ?? -size * 0.02,
      );

  static TextStyle cormorant(double size, {Color color = ivory}) =>
      GoogleFonts.cormorantGaramond(
        fontSize: size,
        fontWeight: FontWeight.w500,
        fontStyle: FontStyle.italic,
        color: color,
        height: 1.3,
      );

  /// Small tracked caps — nav, credits, counters.
  static TextStyle caps(double size, Color color, {double ls = 0.3}) =>
      GoogleFonts.hankenGrotesk(
        fontSize: size,
        fontWeight: FontWeight.w600,
        color: color,
        letterSpacing: size * ls,
        height: 1.4,
      );
}

const _words = [
  'Zero',
  'One',
  'Two',
  'Three',
  'Four',
  'Five',
  'Six',
  'Seven',
  'Eight',
  'Nine',
  'Ten',
  'Eleven',
  'Twelve',
  'Thirteen',
  'Fourteen',
  'Fifteen',
  'Sixteen',
  'Seventeen',
  'Eighteen',
  'Nineteen',
  'Twenty',
];

/// "Fourteen" — the headline counts the catalog instead of hard-coding it.
String numberWord(int n) => n >= 0 && n < _words.length ? _words[n] : '$n';
