// The opening: the study. A dark room, a man in a wingback chair stroking a
// cat, and you at his desk; your shadow falls across it. Every app is a case
// file fanned out on the blotter, and picking one up opens its dossier. The
// room itself is drawn markup (study_markup.dart, from mockups/study); the
// dust, smoke, files and words are Flutter.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../app/app_icon.dart';
import '../data/products.dart';
import 'bond.dart';
import 'study_scene_stub.dart'
    if (dart.library.js_interop) 'study_scene_web.dart';

String _sl(int i) => 'SL ${(i + 1).toString().padLeft(3, '0')}';

/// The intro: eyes in the dark, the lamp at [_lampAt], the words after it.
const _introMs = 5400;
const _lampAt = 1300 / _introMs;

const _type = Color(0xFF2B2015);
const _manila = [Color(0xFFD9C79D), Color(0xFFB8A26F), Color(0xFFA08A58)];

/// Where the 1600×900 drawing sits in a hero of [w]×[h]: it covers the box like
/// a film frame, and on a phone it crops in tighter on the man and the cat.
/// Matches `.sls .st` in study_markup.dart.
class _Frame {
  final double left, top, width;
  final bool portrait;
  _Frame(double w, double h) : this._(w, h, w < h);
  _Frame._(double w, double h, this.portrait)
    : width = math.max(w, h * (portrait ? 2.37 : 16 / 9)),
      left = (w - math.max(w, h * (portrait ? 2.37 : 16 / 9))) / 2,
      top =
          h * (portrait ? .56 : .5) -
          math.max(w, h * (portrait ? 2.37 : 16 / 9)) * 9 / 32;
  double get scale => width / 1600;
  Offset at(double x, double y) => Offset(left + x * scale, top + y * scale);
}

class StudyHero extends StatefulWidget {
  final double height;
  final ScrollController scroll;
  const StudyHero({super.key, required this.height, required this.scroll});

  @override
  State<StudyHero> createState() => _StudyHeroState();
}

class _StudyHeroState extends State<StudyHero> with TickerProviderStateMixin {
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _introMs),
  )..addListener(_onIntro);
  final _air = _Air();
  late final Ticker _ticker = createTicker(_air.tick);
  bool _lit = false, _reduce = false, _started = false;
  int? _hover, _open;
  Offset? _tagAt;
  final _keys = List.generate(products.length, (_) => GlobalKey());

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = MediaQuery.disableAnimationsOf(context);
    if (_started) return;
    _started = true;
    widget.scroll.addListener(_mute);
    if (_reduce) {
      _intro.value = 1;
    } else {
      _intro.forward();
      _ticker.start();
    }
  }

  void _onIntro() {
    final on = _intro.value >= _lampAt;
    if (on == _lit) return;
    _lit = on;
    _air.lit = on;
    studyLight(on);
  }

  /// Nothing moves once the hero has scrolled away or a file is open.
  void _mute() {
    final c = widget.scroll;
    _ticker.muted = _open != null || (c.hasClients && c.offset > widget.height);
  }

  @override
  void dispose() {
    widget.scroll.removeListener(_mute);
    _ticker.dispose();
    _intro.dispose();
    studyLight(false);
    studyHold(false);
    super.dispose();
  }

  void _look(int? i) {
    if (i == _hover) return;
    Offset? at;
    if (i != null) {
      final box = _keys[i].currentContext?.findRenderObject() as RenderBox?;
      final hero = context.findRenderObject() as RenderBox?;
      if (box != null && hero != null) {
        at = hero.globalToLocal(
          box.localToGlobal(Offset(box.size.width / 2, 0)),
        );
      }
    }
    setState(() {
      _hover = i;
      _tagAt = at;
    });
    studyLook(i == null ? null : i / (products.length - 1) - .5);
  }

  Future<void> _pick(int i, double angle) async {
    final box = _keys[i].currentContext?.findRenderObject() as RenderBox?;
    if (box == null || _open != null) return;
    final s = box.size;
    final pts = [
      Offset.zero,
      Offset(s.width, 0),
      Offset(0, s.height),
      Offset(s.width, s.height),
    ].map(box.localToGlobal).toList();
    final from = Rect.fromPoints(
      Offset(
        pts.map((p) => p.dx).reduce(math.min),
        pts.map((p) => p.dy).reduce(math.min),
      ),
      Offset(
        pts.map((p) => p.dx).reduce(math.max),
        pts.map((p) => p.dy).reduce(math.max),
      ),
    );
    _look(null);
    setState(() => _open = i);
    _mute();
    studyHold(true);
    await Navigator.of(
      context,
    ).push(_DossierRoute(index: i, from: from, angle: angle));
    if (!mounted) return;
    studyHold(false);
    setState(() => _open = null);
    _mute();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = widget.height;
          final f = _Frame(w, h);
          final gutter = (w * .06).clamp(20.0, 96.0);
          final words = CurvedAnimation(
            parent: _intro,
            curve: const Interval(.62, .95, curve: Bond.ease),
          );
          final hint = CurvedAnimation(
            parent: _intro,
            curve: const Interval(.8, 1, curve: Curves.easeOut),
          );
          return Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned.fill(child: studyRoom()),
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: CustomPaint(painter: _AirPainter(_air, f)),
                  ),
                ),
              ),
              // The files: a fan on the blotter. On a phone the room crops in
              // on the man and the cat, and the reel below is the list.
              if (!f.portrait) _fan(f),
              const Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, -.1),
                        radius: 1.15,
                        colors: [Color(0x00000000), Color(0xCC000000)],
                        stops: [.55, 1],
                      ),
                    ),
                  ),
                ),
              ),
              _words(f, w, h, gutter, words),
              if (!f.portrait)
                Positioned(
                  right: (w * .04).clamp(20.0, 56.0),
                  bottom: h * .06,
                  child: FadeTransition(
                    opacity: hint,
                    child: Text(
                      'PICK UP A FILE',
                      style: Bond.caps(11, Bond.mute, ls: .32),
                    ),
                  ),
                ),
              if (_hover != null && _tagAt != null)
                Positioned(
                  left: _tagAt!.dx - 110,
                  top: _tagAt!.dy - 74,
                  width: 220,
                  child: IgnorePointer(child: _Tag(products[_hover!])),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _words(
    _Frame f,
    double w,
    double h,
    double gutter,
    Animation<double> a,
  ) {
    final big = (w * .046).clamp(34.0, 70.0);
    final small = (w * .016).clamp(17.0, 22.0);
    final col = Column(
      crossAxisAlignment: f.portrait
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Supremo Labs receives you',
          style: Bond.cormorant(small, color: Bond.gold),
        ),
        const SizedBox(height: 10),
        Text(
          '${numberWord(products.length)} apps.${f.portrait ? '\n' : ' '}One family.',
          textAlign: f.portrait ? TextAlign.center : TextAlign.start,
          style: Bond.bodoni(big),
        ),
        const SizedBox(height: 16),
        Text(
          f.portrait
              ? 'Every one of them answers to this studio.'
              : 'Every one of them answers to this studio. Take a file from the desk.',
          textAlign: f.portrait ? TextAlign.center : TextAlign.start,
          style: Bond.cormorant(small, color: const Color(0xFFB3AB98)),
        ),
      ],
    );
    final faded = AnimatedBuilder(
      animation: a,
      builder: (context, child) => Opacity(
        opacity: a.value,
        child: Transform.translate(
          offset: Offset(0, 16 * (1 - a.value)),
          child: child,
        ),
      ),
      child: col,
    );
    if (f.portrait) {
      return Positioned(
        left: 22,
        right: 22,
        bottom: h * .08,
        child: IgnorePointer(child: faded),
      );
    }
    return Positioned(
      left: gutter,
      top: h * .24,
      width: math.min(w * .34, 520),
      child: IgnorePointer(child: faded),
    );
  }

  Widget _fan(_Frame f) {
    final tl = f.at(480, 666), br = f.at(1120, 846);
    final fw = (br.dx - tl.dx) * .16, fh = fw * .72;
    final n = products.length;
    // Drawn in order, with the file under the cursor lifted on top.
    final order = [
      for (var i = 0; i < n; i++)
        if (i != _hover) i,
      ?_hover,
    ];
    final fanH = br.dy - tl.dy;
    return Positioned.fromRect(
      rect: Rect.fromLTRB(tl.dx, tl.dy, br.dx, br.dy + fanH),
      // Laid flat on the desk: foreshortened, not a 3D tilt, so taps land on
      // the file under the finger.
      child: Transform(
        alignment: const Alignment(0, -.5),
        transform: Matrix4.diagonal3Values(1, .55, 1),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final i in order)
              Positioned(
                left: (br.dx - tl.dx - fw) / 2,
                bottom: fanH * 1.06,
                width: fw,
                height: fh,
                child: _File(
                  key: _keys[i],
                  index: i,
                  width: fw,
                  height: fh,
                  angle: (i - (n - 1) / 2) * 8 * math.pi / 180,
                  lifted: _hover == i,
                  hidden: _open == i,
                  onHover: (on) =>
                      _look(on ? i : (_hover == i ? null : _hover)),
                  onTap: _pick,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One manila case file: SL number and the app's name, a tab in its colour.
class _File extends StatelessWidget {
  final int index;
  final double width, height, angle;
  final bool lifted, hidden;
  final ValueChanged<bool> onHover;
  final void Function(int index, double angle) onTap;
  const _File({
    super.key,
    required this.index,
    required this.width,
    required this.height,
    required this.angle,
    required this.lifted,
    required this.hidden,
    required this.onHover,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = products[index];
    final fw = width, fh = height;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: lifted ? 1 : 0),
      duration: const Duration(milliseconds: 500),
      curve: Bond.ease,
      builder: (context, t, child) => Transform(
        // Turned about a point far below the file, so the stack fans out.
        alignment: const Alignment(0, 4.2),
        transform: Matrix4.rotationZ(angle),
        // Only the drawing lifts: the file's hit area stays put, or the lift
        // slides it out from under the pointer and hover flickers.
        child: Transform.translate(
          offset: Offset(0, -t * fw * .22),
          transformHitTests: false,
          child: Opacity(
            opacity: hidden ? 0 : 1,
            child: ColorFiltered(
              colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: .18 * (1 - t)),
                BlendMode.srcATop,
              ),
              child: child,
            ),
          ),
        ),
      ),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => onHover(true),
        onExit: (_) => onHover(false),
        child: Semantics(
          button: true,
          label: '${p.name}, ${p.category}. Open the file',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(index, angle),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: fw * .08,
                  top: -fh * .12,
                  width: fw * .38,
                  height: fh * .15,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [const Color(0xFFD2BF92), _manila[1]],
                      ),
                      border: Border(
                        top: BorderSide(
                          color: p.accent ?? Bond.mute,
                          width: fh * .05,
                        ),
                      ),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(2),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        begin: Alignment(-.2, -1),
                        end: Alignment(.2, 1),
                        colors: _manila,
                        stops: [0, .7, 1],
                      ),
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x99000000),
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        fw * .08,
                        fh * .1,
                        fw * .06,
                        0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _sl(index),
                            style: Bond.caps(
                              fw * .085,
                              const Color(0xFF5A4528),
                              ls: .14,
                            ),
                          ),
                          SizedBox(height: fh * .04),
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Bond.bodoni(fw * .15, color: _type, ls: 0),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The name card over the file under the cursor.
class _Tag extends StatelessWidget {
  final Product p;
  const _Tag(this.p);

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomCenter,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xEB080604),
        border: Border.all(color: Bond.goldDim),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(p.name, style: Bond.bodoni(20, ls: 0)),
          const SizedBox(height: 2),
          Text(
            p.live ? p.tagline : 'Not yet released',
            textAlign: TextAlign.center,
            style: Bond.cormorant(15, color: const Color(0xFFCFC6B2)),
          ),
        ],
      ),
    ),
  );
}

// ---- the air: dust in the blinds' light, smoke off the cigar

class _Mote {
  double x, y, v, p, r;
  _Mote(this.x, this.y, this.v, this.p, this.r);
}

class _Puff {
  double x, y, vx, vy, age = 0, ttl, r = 3;
  final int seed;
  _Puff(this.x, this.y, this.vx, this.vy, this.ttl, this.seed);
}

class _Air extends ChangeNotifier {
  final _rnd = math.Random();
  late final dust = List.generate(
    110,
    (_) => _Mote(
      1000 + _rnd.nextDouble() * 600,
      _rnd.nextDouble() * 640,
      2 + _rnd.nextDouble() * 6,
      _rnd.nextDouble() * 6.28,
      .6 + _rnd.nextDouble() * 1.6,
    ),
  );
  final smoke = <_Puff>[];
  bool lit = false;
  Duration _last = Duration.zero;
  var _n = 0;

  void tick(Duration now) {
    final dt = math.min(.05, (now - _last).inMicroseconds / 1e6);
    _last = now;
    if (!lit || dt <= 0) return;
    for (final d in dust) {
      d.p += dt * .6;
      d.y -= dt * d.v * .4;
      d.x += math.sin(d.p) * dt * 4;
      if (d.y < 0) {
        d.y = 640;
        d.x = 1000 + _rnd.nextDouble() * 600;
      }
    }
    if (smoke.length < 70 && _rnd.nextDouble() < .6) {
      smoke.add(
        _Puff(
          743,
          646,
          (_rnd.nextDouble() - .5) * 6,
          -18 - _rnd.nextDouble() * 10,
          5 + _rnd.nextDouble() * 3,
          _n++,
        ),
      );
    }
    for (final p in smoke) {
      p.age += dt;
      p.x += (p.vx + math.sin(p.age * 1.3 + p.seed) * 8) * dt;
      p.y += p.vy * dt;
      p.r += dt * 7;
    }
    smoke.removeWhere((p) => p.age > p.ttl);
    notifyListeners();
  }
}

class _AirPainter extends CustomPainter {
  final _Air air;
  final _Frame f;
  _AirPainter(this.air, this.f) : super(repaint: air);

  @override
  void paint(Canvas canvas, Size size) {
    if (!air.lit) return;
    canvas.save();
    canvas.translate(f.left, f.top);
    canvas.scale(f.scale);
    final dot = Paint()..blendMode = BlendMode.plus;
    for (final d in air.dust) {
      final band =
          math.sin((d.y - (1600 - d.x) * .21) / 40 * math.pi) * .5 + .5;
      dot.color = Color.fromRGBO(255, 220, 170, .08 + .5 * band * band);
      canvas.drawCircle(Offset(d.x, d.y), d.r, dot);
    }
    for (final p in air.smoke) {
      final k = p.age / p.ttl;
      final a = .15 * math.sin(math.pi * math.min(1, k * 1.3)) * (1 - k);
      if (a <= 0) continue;
      final c = Offset(p.x, p.y);
      canvas.drawCircle(
        c,
        p.r,
        Paint()
          ..shader = ui.Gradient.radial(c, p.r, [
            Color.fromRGBO(210, 200, 185, a),
            const Color.fromRGBO(210, 200, 185, 0),
          ]),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AirPainter old) => old.f.width != f.width;
}

// ---- the dossier: the file you picked, lifted off the desk and opened

class _DossierRoute extends PopupRoute<void> {
  final int index;
  final Rect from;
  final double angle;
  _DossierRoute({required this.index, required this.from, required this.angle});

  @override
  Color? get barrierColor => const Color(0xBD000000);
  @override
  bool get barrierDismissible => true;
  @override
  String? get barrierLabel => 'Close the file';
  @override
  Duration get transitionDuration => const Duration(milliseconds: 760);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 520);

  @override
  Widget buildPage(context, animation, secondaryAnimation) =>
      _Dossier(index: index);

  @override
  Widget buildTransitions(context, animation, secondaryAnimation, child) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final size = MediaQuery.sizeOf(context);
    final sheetW = math.min(640.0, size.width - 40);
    final c = CurvedAnimation(
      parent: animation,
      curve: Bond.ease,
      reverseCurve: Curves.easeInCubic,
    );
    const rest = -.6 * math.pi / 180;
    return AnimatedBuilder(
      animation: c,
      builder: (context, child) {
        final t = c.value, u = 1 - t;
        return Transform.translate(
          offset: Offset(
            (from.center.dx - size.width / 2) * u,
            (from.center.dy - size.height / 2) * u,
          ),
          child: Transform.rotate(
            angle: angle * u + rest * t,
            child: Transform.scale(
              scale: ui.lerpDouble(from.width / sheetW, 1, t),
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

class _Dossier extends StatelessWidget {
  final int index;
  const _Dossier({required this.index});

  @override
  Widget build(BuildContext context) {
    final p = products[index];
    final story = p.story;
    final size = MediaQuery.sizeOf(context);
    final pad = size.width < 520 ? 24.0 : 44.0;
    TextStyle label() => Bond.caps(11, const Color(0xFF6A5332), ls: .3);
    final body = GoogleFonts.cormorantGaramond(
      fontSize: 19,
      height: 1.45,
      fontWeight: FontWeight.w500,
      color: _type,
    );
    void close() => Navigator.of(context).pop();
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.escape): close},
      child: Focus(
        autofocus: true,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: 640,
                maxHeight: size.height - 40,
              ),
              child: Material(
                type: MaterialType.transparency,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment(-.15, -1),
                      end: Alignment(.15, 1),
                      colors: [Color(0xFFDCCBA3), Color(0xFFC9B485)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Color(0xFF000000),
                        blurRadius: 80,
                        offset: Offset(0, 40),
                      ),
                    ],
                  ),
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(pad),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          right: 0,
                          top: 0,
                          child: Transform.rotate(
                            angle: 9 * math.pi / 180,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xCC8E1F18),
                                  width: 2,
                                ),
                              ),
                              child: Text(
                                p.live ? 'FAMILY' : 'PENDING',
                                style: Bond.caps(
                                  13,
                                  const Color(0xCC8E1F18),
                                  ls: .34,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Transform.rotate(
                                  angle: 2 * math.pi / 180,
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    color: const Color(0xFF1A140E),
                                    child: AppIcon(product: p, size: 92),
                                  ),
                                ),
                                const SizedBox(width: 22),
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 90),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${_sl(index)} · ${p.category}'
                                              .toUpperCase(),
                                          style: label(),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          p.name,
                                          style: Bond.bodoni(
                                            size.width < 520 ? 36 : 50,
                                            color: _type,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          p.tagline,
                                          style: Bond.cormorant(
                                            21,
                                            color: const Color(0xFF4A3820),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 26),
                            const Divider(height: 1, color: Color(0x666A5332)),
                            if (story != null) ...[
                              const SizedBox(height: 18),
                              Text('THE TROUBLE', style: label()),
                              const SizedBox(height: 4),
                              Text(story.problem, style: body),
                              const SizedBox(height: 18),
                              Text(
                                story.mineLabel.toUpperCase(),
                                style: label(),
                              ),
                              const SizedBox(height: 4),
                              Text(story.mine, style: body),
                            ] else ...[
                              const SizedBox(height: 18),
                              Text('ON FILE', style: label()),
                              const SizedBox(height: 4),
                              Text(
                                p.live
                                    ? 'Details to follow.'
                                    : 'Not yet released. The file stays open.',
                                style: body,
                              ),
                            ],
                            const SizedBox(height: 30),
                            Wrap(
                              spacing: 18,
                              runSpacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                if (p.route != null)
                                  _Button(
                                    'VISIT ${p.name.toUpperCase()}',
                                    onTap: () {
                                      close();
                                      context.push(p.route!);
                                    },
                                  ),
                                TextButton(
                                  onPressed: close,
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF6A5332),
                                  ),
                                  child: Text(
                                    'CLOSE THE FILE',
                                    style: label().copyWith(
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Button extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  const _Button(this.label, {required this.onTap});

  @override
  State<_Button> createState() => _ButtonState();
}

class _ButtonState extends State<_Button> {
  bool _on = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: SystemMouseCursors.click,
    onEnter: (_) => setState(() => _on = true),
    onExit: (_) => setState(() => _on = false),
    child: GestureDetector(
      onTap: widget.onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 13),
        color: _on ? const Color(0xFF8E1F18) : _type,
        child: Text(
          widget.label,
          style: Bond.caps(11, const Color(0xFFE8DBB8), ls: .3),
        ),
      ),
    ),
  );
}
