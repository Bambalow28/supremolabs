// The lineup: every app as a film poster on a reel. The poster in the centre
// faces you and lights the room in its own colour; its neighbours turn away.
// From mockups/bond/home.html.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../app/app_icon.dart';
import '../data/products.dart';
import 'bond.dart';

String _sl(int i) => 'SL ${(i + 1).toString().padLeft(3, '0')}';
Color _accent(Product p) => p.accent ?? Bond.mute;

class Lineup extends StatefulWidget {
  final double viewportHeight;
  const Lineup({super.key, required this.viewportHeight});

  @override
  State<Lineup> createState() => _LineupState();
}

class _LineupState extends State<Lineup> with SingleTickerProviderStateMixin {
  late final AnimationController _film = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );
  // The reel has no ends: pages run on forever and wrap onto the apps, so the
  // auto-advance never has to rewind. Starts on a multiple of the count, so
  // the first release is centred.
  static final _start = products.length * 1000;
  late PageController _pc = PageController(
    viewportFraction: .3,
    initialPage: _start,
  );
  double _fraction = .3;
  int _v = _start;
  int get _cur => _v % products.length;
  bool _reduce = false;

  /// Moves to the next poster after it has held for a second; a finger or
  /// cursor on the reel holds it, and letting go restarts the count.
  Timer? _auto;
  bool _held = false;
  void _schedule() {
    _auto?.cancel();
    if (_reduce || _held) return;
    // 650ms glide + 1s hold.
    _auto = Timer(const Duration(milliseconds: 1650), () => _go(_v + 1));
  }

  void _hold(bool on) {
    _held = on;
    on ? _auto?.cancel() : _schedule();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_reduce) {
      _film.stop();
    } else if (!_film.isAnimating) {
      _film.repeat();
    }
    _schedule();
  }

  @override
  void dispose() {
    _auto?.cancel();
    _film.dispose();
    _pc.dispose();
    super.dispose();
  }

  /// A new viewport fraction needs a new controller; the old one is released
  /// after the frame so the PageView it drives is gone first.
  void _fit(double fraction) {
    if ((fraction - _fraction).abs() < 1e-4) return;
    final old = _pc;
    _pc = PageController(viewportFraction: fraction, initialPage: _v);
    _fraction = fraction;
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  void _go(int to) {
    _schedule();
    if (!_pc.hasClients) return;
    if (_reduce) {
      _pc.jumpToPage(to);
      return;
    }
    _pc.animateToPage(
      to,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
    );
  }

  KeyEventResult _key(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
      _go(_v + 1);
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
      _go(_v - 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final p = products[_cur];
    final acc = _accent(p);
    return Container(
      color: Bond.ink,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth;
          final pw = (w * .24).clamp(220.0, 320.0);
          final ph = pw * 1.5;
          final gap = (w * .03).clamp(18.0, 42.0);
          _fit(math.min(.9, (pw + gap) / w));
          final nameSize = (w * .07).clamp(44.0, 96.0);
          final reelH = ph + 68;
          final wide = w >= 700;
          return Focus(
            autofocus: true,
            onKeyEvent: _key,
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: widget.viewportHeight),
              child: Stack(
                children: [
                  // The room takes the centred app's colour.
                  Positioned.fill(
                    child: TweenAnimationBuilder<Color?>(
                      tween: ColorTween(end: acc),
                      duration: const Duration(milliseconds: 900),
                      builder: (context, c, _) => DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            center: const Alignment(0, -.05),
                            radius: .75,
                            colors: [
                              (c ?? acc).withValues(alpha: .26),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            radius: 1.1,
                            colors: const [Colors.transparent, Colors.black],
                            stops: const [.55, 1],
                          ),
                        ),
                      ),
                    ),
                  ),
                  for (final y in const [-.84, .84])
                    Align(
                      alignment: Alignment(0, y),
                      child: IgnorePointer(
                        child: SizedBox(
                          height: 18,
                          width: double.infinity,
                          child: AnimatedBuilder(
                            animation: _film,
                            builder: (context, _) => CustomPaint(
                              painter: _FilmPainter(_film.value * 400),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 70, 0, 20),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: reelH,
                          child: Stack(
                            children: [
                              Listener(
                                onPointerDown: (_) => _hold(true),
                                onPointerUp: (_) => _hold(false),
                                onPointerCancel: (_) => _hold(false),
                                child: ScrollConfiguration(
                                  behavior: ScrollConfiguration.of(context)
                                      .copyWith(
                                        dragDevices: {
                                          PointerDeviceKind.touch,
                                          PointerDeviceKind.mouse,
                                          PointerDeviceKind.trackpad,
                                          PointerDeviceKind.stylus,
                                        },
                                      ),
                                  child: PageView.builder(
                                    key: ValueKey(_fraction),
                                    controller: _pc,
                                    onPageChanged: (i) {
                                      setState(() => _v = i);
                                      _schedule();
                                    },
                                    itemBuilder: (context, i) => _Slot(
                                      index: i,
                                      page: _pc,
                                      fallback: _v,
                                      width: pw,
                                      height: ph,
                                      on: i == _v,
                                      onTap: () => i == _v
                                          ? _open(
                                              context,
                                              products[i % products.length],
                                            )
                                          : _go(i),
                                    ),
                                  ),
                                ),
                              ),
                              if (wide) ...[
                                Positioned(
                                  left: (w * .03).clamp(12.0, 40.0),
                                  top: reelH / 2 - 27,
                                  child: _Arrow(
                                    icon: Icons.arrow_back,
                                    label: 'Previous',
                                    onTap: () => _go(_v - 1),
                                  ),
                                ),
                                Positioned(
                                  right: (w * .03).clamp(12.0, 40.0),
                                  top: reelH / 2 - 27,
                                  child: _Arrow(
                                    icon: Icons.arrow_forward,
                                    label: 'Next',
                                    onTap: () => _go(_v + 1),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        SizedBox(
                          height: nameSize + 200,
                          child: AnimatedSwitcher(
                            duration: _reduce
                                ? Duration.zero
                                : const Duration(milliseconds: 700),
                            switchInCurve: Bond.ease,
                            transitionBuilder: (child, a) => FadeTransition(
                              opacity: a,
                              child: SlideTransition(
                                position: Tween(
                                  begin: const Offset(0, .12),
                                  end: Offset.zero,
                                ).animate(a),
                                child: child,
                              ),
                            ),
                            child: _Now(
                              key: ValueKey(_cur),
                              index: _cur,
                              nameSize: nameSize,
                            ),
                          ),
                        ),
                        _Dots(count: products.length, current: _cur),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

void _open(BuildContext context, Product p) {
  if (p.live) context.push(p.route!);
}

/// One page of the reel. The poster is built once and cached as a layer; each
/// frame of a glide only re-poses it (turn, scale, fade), never repaints it.
class _Slot extends StatelessWidget {
  final int index, fallback;
  final PageController page;
  final double width, height;
  final bool on;
  final VoidCallback onTap;
  const _Slot({
    required this.index,
    required this.page,
    required this.fallback,
    required this.width,
    required this.height,
    required this.on,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final n = index % products.length;
    final p = products[n];
    final poster = RepaintBoundary(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Semantics(
            button: true,
            label: '${p.name}, ${p.category}',
            child: _Poster(
              product: p,
              index: n,
              width: width,
              height: height,
              on: on,
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: page,
      child: poster,
      builder: (context, child) {
        final cur = page.hasClients && page.position.haveDimensions
            ? page.page!
            : fallback.toDouble();
        final d = index - cur;
        final a = d.abs();
        final scale = 1.08 - math.min(a, 1.6) * .12;
        final m = Matrix4.identity()
          ..setEntry(3, 2, 0.0007)
          ..translateByDouble(0, 0, math.min(a, 2) * 140, 1)
          ..rotateY(d * 22 * math.pi / 180)
          ..scaleByDouble(scale, scale, 1, 1);
        return Center(
          child: Transform(
            alignment: Alignment.center,
            transform: m,
            child: Opacity(
              opacity: math.max(.25, 1 - a * .38).clamp(0.0, 1.0),
              child: child,
            ),
          ),
        );
      },
    );
  }
}

class _Poster extends StatelessWidget {
  final Product product;
  final int index;
  final double width, height;
  final bool on;
  const _Poster({
    required this.product,
    required this.index,
    required this.width,
    required this.height,
    required this.on,
  });

  @override
  Widget build(BuildContext context) {
    final acc = _accent(product);
    final title = (width * .118).clamp(26.0, 38.0);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      width: width,
      height: height,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
      decoration: BoxDecoration(
        color: const Color(0xFF0B0A09),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: on ? acc : Bond.ivory.withValues(alpha: .16)),
        boxShadow: [
          const BoxShadow(
            color: Colors.black,
            blurRadius: 60,
            spreadRadius: -30,
            offset: Offset(0, 40),
          ),
          if (on)
            BoxShadow(
              color: acc.withValues(alpha: .35),
              blurRadius: 90,
              spreadRadius: -20,
            ),
        ],
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -width * .35,
            right: -width * .35,
            top: -height * .5,
            height: height * .8,
            child: IgnorePointer(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 700),
                opacity: on ? .62 : .30,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      radius: .5,
                      colors: [acc, acc.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'SUPREMO LABS PRESENTS',
                maxLines: 1,
                overflow: TextOverflow.clip,
                textAlign: TextAlign.center,
                style: Bond.caps(9, Bond.mute, ls: .3),
              ),
              AnimatedScale(
                scale: on ? 1.14 : 1,
                duration: const Duration(milliseconds: 800),
                curve: Bond.ease,
                child: AppIcon(
                  product: product,
                  size: width * .34,
                  shadow: true,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(product.name, style: Bond.bodoni(title)),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    product.tagline,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Bond.cormorant(18),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: Bond.ivory.withValues(alpha: .14)),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final (flex, text, color) in [
                      (4, product.category.toUpperCase(), Bond.mute),
                      (
                        3,
                        product.live ? 'NOW SHOWING' : 'COMING SOON',
                        Bond.gold,
                      ),
                      (2, _sl(index), Bond.mute),
                    ])
                      Flexible(
                        flex: flex,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            text,
                            maxLines: 1,
                            style: Bond.caps(8.5, color, ls: .2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Now extends StatelessWidget {
  final int index;
  final double nameSize;
  const _Now({super.key, required this.index, required this.nameSize});

  @override
  Widget build(BuildContext context) {
    final p = products[index];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_sl(index)} · ${p.category}'.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Bond.caps(11, Bond.gold, ls: .4),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(p.name, style: Bond.bodoni(nameSize)),
          ),
          const SizedBox(height: 6),
          Text(
            p.tagline,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Bond.cormorant(
              (nameSize * .27).clamp(19.0, 24.0),
              color: Bond.mute,
            ),
          ),
          const SizedBox(height: 16),
          _OpenButton(product: p),
        ],
      ),
    );
  }
}

class _OpenButton extends StatefulWidget {
  final Product product;
  const _OpenButton({required this.product});

  @override
  State<_OpenButton> createState() => _OpenButtonState();
}

class _OpenButtonState extends State<_OpenButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final live = widget.product.live;
    final fill = live && _hover;
    return Opacity(
      opacity: live ? 1 : .4,
      child: MouseRegion(
        cursor: live ? SystemMouseCursors.click : MouseCursor.defer,
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: GestureDetector(
          onTap: live ? () => _open(context, widget.product) : null,
          child: Semantics(
            button: live,
            label: live ? 'Open ${widget.product.name}' : 'Not yet released',
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
              decoration: BoxDecoration(
                color: fill ? Bond.gold : Colors.transparent,
                border: Border.all(color: Bond.gold),
              ),
              child: Text(
                live ? 'OPEN THE FILE' : 'NOT YET RELEASED',
                style: Bond.caps(11, fill ? Bond.ink : Bond.gold, ls: .32),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Arrow extends StatefulWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Arrow({required this.icon, required this.label, required this.onTap});

  @override
  State<_Arrow> createState() => _ArrowState();
}

class _ArrowState extends State<_Arrow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Semantics(
          button: true,
          label: widget.label,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _hover ? Bond.gold : const Color(0x99050505),
              border: Border.all(color: Bond.goldDim),
            ),
            child: Icon(
              widget.icon,
              size: 20,
              color: _hover ? Bond.ink : Bond.gold,
            ),
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  final int count, current;
  const _Dots({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              curve: Bond.ease,
              margin: const EdgeInsets.symmetric(horizontal: 3.5),
              width: i == current ? 46 : 18,
              height: 2,
              color: i == current
                  ? Bond.gold
                  : Bond.ivory.withValues(alpha: .2),
            ),
        ],
      ),
    );
  }
}

/// The perforations along a strip of film, drifting slowly sideways.
class _FilmPainter extends CustomPainter {
  final double offset;
  _FilmPainter(this.offset);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Bond.ivory.withValues(alpha: .11);
    final start = -(offset % 40);
    for (var x = start; x < size.width; x += 40) {
      canvas.drawRect(Rect.fromLTWH(x + 14, 0, 12, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(_FilmPainter old) => old.offset != offset;
}
