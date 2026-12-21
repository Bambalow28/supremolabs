import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'hl_doc_stub.dart'
    if (dart.library.js_interop) 'hl_doc_web.dart'
    as impl;

/// On a phone or tablet browser the app's canvas is taller than the page's window: it reaches under Safari's status bar and
/// toolbar (see index.html), so a page can run behind them. Goes above the navigator: reports that overhang as the app's
/// padding, and the keyboard as its insets, which the browser no longer works out for Flutter.

class PageFrame extends StatefulWidget {
  const PageFrame({super.key, required this.child});
  final Widget child;

  @override
  State<PageFrame> createState() => _PageFrameState();
}

class _PageFrameState extends State<PageFrame> {
  ({double top, double bottom, double keyboard})? _e;
  ({double top, double bottom, double left, double right}) _safe = (
    top: 0,
    bottom: 0,
    left: 0,
    right: 0,
  );

  @override
  void initState() {
    super.initState();
    if (!impl.docScrollSupported()) return;
    _e = impl.docEdges();
    _safe = impl.docSafe();
    impl.onDocEdges(() {
      final e = impl.docEdges();
      final safe = impl.docSafe();
      if (mounted && (e != _e || safe != _safe)) {
        setState(() {
          _e = e;
          _safe = safe;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = _e;
    // Already framed further up (main.dart frames the whole app): measuring again would count the overhang twice.
    if (e == null || _Overhang.maybeOf(context) != null) return widget.child;
    final mq = MediaQuery.of(context);
    // An installed web app also reaches under the notch and the home indicator. The notch counts as overhang, so pages start clear
    // of it. The home indicator is only padding: pages run through to the screen's bottom edge and keep their content above it.
    final s = _safe;
    return MediaQuery(
      data: mq.copyWith(
        viewPadding: EdgeInsets.fromLTRB(
          s.left,
          e.top + s.top,
          s.right,
          e.bottom,
        ),
        padding: EdgeInsets.fromLTRB(
          s.left,
          e.top + s.top,
          s.right,
          math.max(0, e.bottom + s.bottom - e.keyboard),
        ),
        viewInsets: EdgeInsets.only(bottom: e.keyboard),
      ),
      child: widget.child,
    );
  }
}

/// Lays a page out in the page's window, as if the canvas ended there, so pages that know nothing about the overhang look as
/// they always did. Only a [DocScrollHost] reaches back out past it. Every route gets one (see main.dart's page transitions).
class WindowFrame extends StatelessWidget {
  const WindowFrame({super.key, required this.child, this.color = _theme});
  final Widget child;

  /// Painted behind the window and the overhang; the theme's page colour by default, none when null.
  final Color? color;
  static const _theme = Color(0x00000001);

  @override
  Widget build(BuildContext context) {
    if (!impl.docScrollSupported() || _Overhang.maybeOf(context) != null) {
      return child;
    }
    final mq = MediaQuery.of(context);
    final p = mq.viewPadding;
    return _Overhang(
      canvas: mq,
      // The strip under the browser's toolbar shows the page's own background rather than a band of another colour.
      child: Container(
        color: color == _theme
            ? Theme.of(context).scaffoldBackgroundColor
            : color,
        padding: p,
        child: MediaQuery(
          data: mq.copyWith(
            size: Size(
              mq.size.width - p.horizontal,
              mq.size.height - p.vertical,
            ),
            // What PageFrame added beyond the overhang is the home indicator: the page draws under it and pads its content.
            padding: EdgeInsets.only(
              bottom: math.max(0, mq.padding.bottom - p.bottom),
            ),
            viewPadding: EdgeInsets.only(
              bottom: math.max(0, mq.padding.bottom - p.bottom),
            ),
            viewInsets: EdgeInsets.only(
              bottom: math.max(0, mq.viewInsets.bottom - p.bottom),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _Overhang extends InheritedWidget {
  const _Overhang({required this.canvas, required super.child});

  /// The media query of the whole canvas, overhang included.
  final MediaQueryData canvas;

  static MediaQueryData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Overhang>()?.canvas;

  @override
  bool updateShouldNotify(_Overhang old) => old.canvas != canvas;
}

/// Lets the phone's browser scroll the page instead of the app, so Safari can fold its bars away as you scroll and the content
/// runs on under them. The app's own scroll view follows the page's scroll position.
/// On anything else (a desktop browser, a native build) the child scrolls as it always did.
///
/// Put it at the top of the page (a Scaffold's body): it spreads over the whole canvas, and [builder]'s context carries the
/// overhang as padding, so the page pads its header and its end by `MediaQuery.paddingOf`.
/// [builder] gets the physics to give the scroll view: it must not scroll on its own while the browser is doing it.
class DocScrollHost extends StatefulWidget {
  const DocScrollHost({
    super.key,
    required this.controller,
    required this.builder,
    this.topColor,
    this.bottomColor,
  });

  /// Colours of the page's header and floor, shown past the page's ends (see docScrollEdges).
  final Color? topColor;
  final Color? bottomColor;

  final ScrollController controller;
  final Widget Function(BuildContext context, ScrollPhysics? physics) builder;

  @override
  State<DocScrollHost> createState() => _DocScrollHostState();
}

class _DocScrollHostState extends State<DocScrollHost>
    with SingleTickerProviderStateMixin {
  late final bool _supported = impl.docScrollSupported();
  bool _on = false;
  bool _fromPage = false;
  bool _placing = false;
  double _extent = 0;

  // Safari moves the page smoothly but tells it where it has got to only about every 100ms while it moves fast, so the app
  // guesses in between: 1:1 with the finger while it drags, then along the fling. Each report puts the guess right again.
  // That keeps the canvas, and anything pinned on it, in step with the page.
  late final Ticker _coast = createTicker((_) => _follow(_guess()));
  final _clock = Stopwatch()..start();
  double
  _y = 0,
  _at = 0,
  _v =
      0; // where the page was last known to be, when (ms), and its fling speed then (px/ms)
  double?
  _finger,
  _fingerAt; // the finger's y now, and when the page was at _y; null with no finger down
  double _fingerT = 0, _fingerV = 0;
  bool _panning =
      false; // Safari has scrolled the page since this finger went down
  static const _tau =
      400.0; // Safari's fling loses speed by a factor of e every 400ms (measured on iOS 27)

  double get _now => _clock.elapsedMicroseconds / 1000;

  @override
  void initState() {
    super.initState();
    if (_supported) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _enable());
    }
  }

  /// The browser's page scroll is one shared thing, so only one host owns it at a time: whoever enabled it last. A host that
  /// is covered or leaving must not switch it off after another one took it over (the box score disposing after a Back
  /// used to cut the league page loose, leaving it unable to scroll at all).
  static _DocScrollHostState? _owner;

  void _enable() {
    if (!mounted || _on) return;
    _owner?._yield();
    _owner = this;
    final c = widget.controller;
    _y = c.hasClients ? c.offset : 0;
    _at = _now;
    impl.docScrollEnable(_onPageScroll, _onTouch, _y, _extent);
    c.addListener(_onOffset);
    _edges();
    setState(() => _on = true);
  }

  void _onPageScroll(double y) {
    final now = _now;
    final dt = now - _at;
    // The average speed over the gap, carried forward to its end.
    if (_finger == null) {
      _v = dt > 0 && dt < 200 ? (y - _y) / dt * math.exp(-dt / (2 * _tau)) : 0;
    }
    _y = y;
    _at = now;
    _fingerAt = _finger;
    _panning = _finger != null;
    _run();
    _follow(y);
  }

  void _onTouch(double? f) {
    final now = _now;
    if (f == null) {
      // Let go: the page flies on at the finger's speed.
      if (_panning) {
        _y = _guess();
        _at = now;
        _v = _fingerV;
      }
      _finger = _fingerAt = null;
      _panning = false;
    } else if (_finger == null) {
      // Down: a finger catches a fling where it is.
      _y = _guess();
      _at = now;
      _v = 0;
      _finger = _fingerAt = f;
      _fingerT = now;
      _fingerV = 0;
    } else {
      if (now > _fingerT) _fingerV = (_finger! - f) / (now - _fingerT);
      _finger = f;
      _fingerT = now;
    }
    _run();
  }

  void _run() {
    if (_panning || (_finger == null && _v.abs() > .2)) {
      if (!_coast.isActive) _coast.start();
    } else {
      _coast.stop();
    }
  }

  double _guess() {
    final f = _finger;
    if (f != null) return _panning ? _y + _fingerAt! - f : _y;
    final h = _now - _at;
    // No report for a while: the fling is over.
    if (h > 150) {
      _coast.stop();
      return _y;
    }
    return _y + _v * _tau * (1 - math.exp(-h / _tau));
  }

  void _follow(double y) {
    final c = widget.controller;
    if (!c.hasClients) return;
    final to = y.clamp(0.0, c.position.maxScrollExtent);
    if ((to - c.offset).abs() < .5) return;
    _fromPage = true;
    c.jumpTo(to);
    _fromPage = false;
  }

  void _onOffset() {
    final c = widget.controller;
    // The app moved itself (an anchor link's animation): take the page along.
    if (!_fromPage) impl.docScrollTo(c.offset);
    // Move the canvas once this offset is drawn, together with the new frame.
    if (_placing) return;
    _placing = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _placing = false;
      if (_on && c.hasClients) impl.docScrollPlace(c.offset);
    });
  }

  void _edges() {
    final t = widget.topColor;
    final b = widget.bottomColor;
    if (t != null && b != null) impl.docScrollEdges(t.toARGB32(), b.toARGB32());
  }

  @override
  void didUpdateWidget(DocScrollHost old) {
    super.didUpdateWidget(old);
    if (_on &&
        (old.topColor != widget.topColor ||
            old.bottomColor != widget.bottomColor)) {
      _edges();
    }
  }

  /// Another host took the page scroll over: stop following it, without touching what the new owner has set up.
  void _yield() {
    if (!_on) return;
    _coast.stop();
    widget.controller.removeListener(_onOffset);
    _on = false;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _coast.dispose();
    if (_on) {
      widget.controller.removeListener(_onOffset);
      if (identical(_owner, this)) {
        _owner = null;
        impl.docScrollDisable();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final physics = _on ? const NeverScrollableScrollPhysics() : null;
    if (!_supported) return widget.builder(context, physics);
    Widget child = NotificationListener<ScrollMetricsNotification>(
      onNotification: (n) {
        if (n.metrics.axis == Axis.vertical &&
            n.depth == 0 &&
            n.metrics.maxScrollExtent != _extent) {
          _extent = n.metrics.maxScrollExtent;
          if (_on) {
            impl.docScrollExtent(_extent);
            // Shorter content (a short tab after scrolling down a long one): the scroll view clamps its offset without
            // telling its listeners, so the page and the canvas would stay where the old content was, showing nothing.
            _onOffset();
          }
        }
        return false;
      },
      child: Builder(builder: (context) => widget.builder(context, physics)),
    );
    // Spread back out over the overhang that WindowFrame took away, so the page runs under the browser's bars.
    final canvas = _Overhang.maybeOf(context);
    if (canvas == null) return child;
    final p = canvas.viewPadding;
    final top = widget.topColor, bottom = widget.bottomColor;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (top != null && bottom != null)
          Positioned(
            left: -p.left,
            right: -p.right,
            top: -p.top,
            bottom: -p.bottom,
            child: Column(
              children: [
                Expanded(child: ColoredBox(color: top)),
                Expanded(child: ColoredBox(color: bottom)),
              ],
            ),
          ),
        Positioned(
          left: -p.left,
          right: -p.right,
          top: -p.top,
          bottom: -p.bottom,
          child: MediaQuery(data: canvas, child: child),
        ),
      ],
    );
  }
}

/// A Hushlist page: on a phone or tablet the browser scrolls it, so Safari's bars float over it and fold away as you scroll;
/// anywhere else it is an ordinary scroll view. [child] sits in the scroll view; the header and the page's end are padded by the
/// space under the browser's bars.
class HLDocPage extends StatefulWidget {
  const HLDocPage({super.key, required this.color, required this.child});

  /// The page's paper: what shows past its ends and under the bars.
  final Color color;
  final Widget child;

  @override
  State<HLDocPage> createState() => _HLDocPageState();
}

class _HLDocPageState extends State<HLDocPage> {
  final _scroll = ScrollController();
  // Not disposed: a leaving screen clears it a frame later (see HLEventView.dispose); with no listeners left it is just garbage.
  final _bar = ValueNotifier<Widget?>(null);
  // Same: what takes the logo's place in the nav inside an event (its name tag, which goes back).
  final _lead = ValueNotifier<Widget?>(null);

  @override
  void initState() {
    super.initState();
    _bar.addListener(() => impl.docPin(_bar.value != null));
    impl.docRemount();
  }

  @override
  void dispose() {
    _scroll.dispose();
    impl.docPin(false);
    // The router has moved on by the next tick: leaving Hushlist reloads into the site's ordinary mount.
    impl.docLeave();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      child: WindowFrame(
        child: Scaffold(
          backgroundColor: widget.color,
          body: DocScrollHost(
            controller: _scroll,
            topColor: widget.color,
            bottomColor: widget.color,
            builder: (context, physics) {
              final mq = MediaQuery.of(context);
              final pad = mq.padding;
              // The browser's bars float over the page, so the first and last lines sit clear of them.
              final bars = impl.docBars();
              return HLBottomBar(
                slot: _bar,
                lead: _lead,
                child: ValueListenableBuilder<Widget?>(
                  valueListenable: _bar,
                  builder: (context, slotted, _) {
                    final bar = slotted;
                    // The keyboard is up: the tabs leave rather than ride on top of it. The page keeps their room, so it does
                    // not shift each time Safari reports the keyboard opening or closing.
                    final typing = mq.viewInsets.bottom > 0;
                    // Below the window's bottom edge (mq.viewPadding: the overhang PageFrame reports; 0 on a desktop) only the
                    // home indicator needs room. The page's own floor (bars.bottom) is for content, and the bar replaces it.
                    final under = mq.viewPadding.bottom;
                    final inset = math.max(
                      pad.bottom - under,
                      impl.docSafeBottom(),
                    );
                    // On a phone the page ends on the window's bottom edge: Safari's toolbar sits below it, and once it folds
                    // the strip it leaves is only the home indicator's. Room for it as well left an empty band there.
                    final phone = under > 0;
                    final floor = bar == null
                        ? (phone ? under : pad.bottom + bars.bottom)
                        : under + inset;
                    return Stack(
                      children: [
                        Positioned.fill(
                          child: SingleChildScrollView(
                            controller: _scroll,
                            physics: physics,
                            padding: EdgeInsets.only(
                              top: pad.top + bars.top,
                              // With a bar, its unseen copy at the content's end (HLFrame) holds the room instead.
                              bottom: bar == null ? floor : under,
                            ),
                            child: HLViewport(
                              // The keyboard is left out (viewPadding, not padding): a screen centred in what is visible must not move
                              // when the keyboard opens, or when Safari fails to report it closing.
                              // Exactly the room between the scroll view's own top and bottom padding, so a short screen
                              // fills the window and does not scroll.
                              height:
                                  mq.size.height -
                                  pad.top -
                                  bars.top -
                                  (bar == null ? floor : under),
                              bar: bar,
                              barInset: inset,
                              child: widget.child,
                            ),
                          ),
                        ),
                        // The tabs stay on the window's bottom edge, never moving: once Safari's toolbar folds, it keeps the strip
                        // below that line for itself and taps there never reach the page. The bar's background always runs on
                        // down through that strip, so it meets the bottom whether the toolbar is out (covering it) or folded.
                        if (bar != null && !typing)
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            child: MediaQuery(
                              data: mq.copyWith(
                                padding: pad.copyWith(bottom: inset + under),
                              ),
                              child: bar,
                            ),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A bar pinned to the bottom of the window (an event's tabs). The screen that owns it hands it over with [show] after
/// each build and takes it back with `show(context, null)` when it goes; the page draws it over the scroll view.
class HLBottomBar extends InheritedWidget {
  const HLBottomBar({
    super.key,
    required this.slot,
    required this.lead,
    required super.child,
  });
  final ValueNotifier<Widget?> slot;

  /// What the nav shows in the logo's place, handed over the same way (see HLFrame).
  final ValueNotifier<Widget?> lead;

  static ValueNotifier<Widget?>? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HLBottomBar>()?.slot;
  static ValueNotifier<Widget?>? leadOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HLBottomBar>()?.lead;

  @override
  bool updateShouldNotify(HLBottomBar old) =>
      old.slot != slot || old.lead != lead;
}

/// How tall the page's visible part is, between the browser's bars: what a screen that wants to sit in the middle (sign in)
/// is centred in.
class HLViewport extends InheritedWidget {
  const HLViewport({
    super.key,
    required this.height,
    this.bar,
    this.barInset = 0,
    required super.child,
  });
  final double height;

  /// The room the bar keeps for the home indicator under its tabs.
  final double barInset;

  /// The pinned bottom bar, if a screen has one: the page leaves room for it at its end.
  final Widget? bar;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HLViewport>()?.height ?? 0;
  static Widget? barOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HLViewport>()?.bar;
  static double barInsetOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HLViewport>()?.barInset ?? 0;

  @override
  bool updateShouldNotify(HLViewport old) =>
      old.height != height || old.bar != bar || old.barInset != barInset;
}
