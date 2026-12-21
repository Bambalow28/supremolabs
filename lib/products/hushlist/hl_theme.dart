// Hushlist's own world: tissue paper, kraft and a ribbon colour that the whole
// page takes from the occasion. Light and dark are two papers, not an inversion.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'hl_bars_stub.dart' if (dart.library.js_interop) 'hl_bars_web.dart';

enum Ribbon { holly, pine, cobalt, saffron, blush }

class _RibbonSpec {
  final Color fillLight, fillDark, inkLight, inkDark, on;
  const _RibbonSpec(
    this.fillLight,
    this.fillDark,
    this.inkLight,
    this.inkDark,
    this.on,
  );
}

const _light = Color(0xFFFFF8F0);
const _specs = <Ribbon, _RibbonSpec>{
  Ribbon.holly: _RibbonSpec(
    Color(0xFFB8322A),
    Color(0xFFC13A31),
    Color(0xFFB8322A),
    Color(0xFFF07A70),
    _light,
  ),
  Ribbon.pine: _RibbonSpec(
    Color(0xFF1F5B46),
    Color(0xFF2E7A5E),
    Color(0xFF1F5B46),
    Color(0xFF5FBF9A),
    _light,
  ),
  Ribbon.cobalt: _RibbonSpec(
    Color(0xFF2B4FD8),
    Color(0xFF3E63EA),
    Color(0xFF2B4FD8),
    Color(0xFF9DB1FF),
    _light,
  ),
  Ribbon.saffron: _RibbonSpec(
    Color(0xFFE3A012),
    Color(0xFFE3A012),
    Color(0xFF8A4F00),
    Color(0xFFF2B83E),
    Color(0xFF1E1408),
  ),
  Ribbon.blush: _RibbonSpec(
    Color(0xFFB23A5E),
    Color(0xFFC04467),
    Color(0xFFB23A5E),
    Color(0xFFF08AA8),
    _light,
  ),
};

/// Every colour the Hushlist pages paint with, for one paper and one ribbon.
class HLColors {
  final bool dark;
  final Ribbon ribbon;
  const HLColors(this.dark, this.ribbon);

  _RibbonSpec get _s => _specs[ribbon]!;

  Color get paper => dark ? const Color(0xFF17130F) : const Color(0xFFF4ECDF);
  Color get paper2 => dark ? const Color(0xFF211B16) : const Color(0xFFEBE0CF);
  Color get card => dark ? const Color(0xFF2A231D) : const Color(0xFFFBF7EF);
  Color get rule => dark ? const Color(0xFF42382E) : const Color(0xFFD8CAB4);
  Color get ink => dark ? const Color(0xFFF3EBDD) : const Color(0xFF221C18);
  Color get ink2 => dark ? const Color(0xFFB8AA9A) : const Color(0xFF665A4E);
  Color get kraft => const Color(0xFFC79F72);

  /// Fill behind white-ish text (buttons, chips, the occasion band).
  Color get fill => dark ? _s.fillDark : _s.fillLight;

  /// The ribbon as text or a line on paper — lifted in dark so it still reads.
  Color get rk => dark ? _s.inkDark : _s.inkLight;
  Color get on => _s.on;
  Color get tint => Color.lerp(paper, fill, dark ? .16 : .11)!;
  Color get tint2 => Color.lerp(paper, fill, dark ? .30 : .22)!;
  Color get phoneFrame =>
      dark ? const Color(0xFF0B0907) : const Color(0xFF2A2420);

  static Color ribbonSwatch(Ribbon r) => _specs[r]!.fillLight;
}

TextStyle hlSerif(double size, Color color, {double height = 1.04}) =>
    GoogleFonts.youngSerif(
      fontSize: size,
      color: color,
      height: height,
      letterSpacing: -0.01 * size,
    );

TextStyle hlSans(
  double size,
  Color color, {
  FontWeight weight = FontWeight.w400,
  double height = 1.4,
  double spacing = 0,
}) => GoogleFonts.hankenGrotesk(
  fontSize: size,
  color: color,
  fontWeight: weight,
  height: height,
  letterSpacing: spacing,
  fontFeatures: const [FontFeature.tabularFigures()],
);

/// Where the layout changes. Phones stack, tablets pair up, desktop spreads.
bool hlMobile(double w) => w < 680;
bool hlWide(double w) => w >= 1020;

/// Holds the ribbon and resolves light or dark; everything below asks
/// [HLScope.of] for its colours.
class HLScope extends StatefulWidget {
  final Ribbon initial;
  final Widget child;
  const HLScope({super.key, this.initial = Ribbon.holly, required this.child});

  static HLScopeState state(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Inherited>()!.state;
  static HLColors of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Inherited>()!.colors;

  @override
  State<HLScope> createState() => HLScopeState();
}

class HLScopeState extends State<HLScope> {
  late Ribbon ribbon = widget.initial;

  void setRibbon(Ribbon r) {
    if (r != ribbon) setState(() => ribbon = r);
  }

  @override
  void dispose() {
    paintBars(null, true);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Always the device's own paper.
    final dark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final colors = HLColors(dark, ribbon);
    // After the frame: the browser's own chrome is touched, not the widget tree.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) paintBars(colors.paper.toARGB32(), dark);
    });
    return _Inherited(
      colors: colors,
      state: this,
      child: Theme(
        data: ThemeData(
          brightness: dark ? Brightness.dark : Brightness.light,
          scaffoldBackgroundColor: colors.paper,
          colorScheme: ColorScheme(
            brightness: dark ? Brightness.dark : Brightness.light,
            primary: colors.fill,
            onPrimary: colors.on,
            secondary: colors.rk,
            onSecondary: colors.paper,
            error: colors.rk,
            onError: colors.paper,
            surface: colors.paper,
            onSurface: colors.ink,
          ),
          textSelectionTheme: TextSelectionThemeData(
            cursorColor: colors.fill,
            selectionColor: colors.fill.withValues(alpha: .35),
            selectionHandleColor: colors.fill,
          ),
          scrollbarTheme: ScrollbarThemeData(
            thumbColor: WidgetStatePropertyAll(colors.kraft),
          ),
        ),
        child: DefaultTextStyle(
          style: hlSans(16, colors.ink, height: 1.5),
          child: widget.child,
        ),
      ),
    );
  }
}

class _Inherited extends InheritedWidget {
  final HLColors colors;
  final HLScopeState state;
  const _Inherited({
    required this.colors,
    required this.state,
    required super.child,
  });

  @override
  bool updateShouldNotify(_Inherited old) =>
      old.colors.dark != colors.dark || old.colors.ribbon != colors.ribbon;
}
