// Hushlist's mark: a hang-tag carrying a short list, one line of it sealed,
// so a wish has been quietly taken. One painter draws the nav mark and the
// app icon (tool/hl_icon_export.dart renders assets/icons/hushlist.png).
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'hl_theme.dart';

class HLMarkPainter extends CustomPainter {
  final Color tag, lines, seal, eyelet, string;

  /// Draws the flood behind the tag (the app icon); null leaves it clear.
  final Color? ground;
  const HLMarkPainter({
    required this.tag,
    required this.lines,
    required this.seal,
    required this.eyelet,
    required this.string,
    this.ground,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide / 100;
    if (ground != null) {
      canvas.drawRect(Offset.zero & size, Paint()..color = ground!);
    }
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(s);
    // An icon leaves room round the tag; a bare mark fills its box.
    if (ground != null) canvas.scale(.78);
    canvas.translate(0, 3);
    canvas.rotate(-.18);

    // Tag: 56 wide, 74 tall, top corners cut to a point-shouldered hang tag.
    const w = 28.0, top = -37.0, bottom = 37.0, cut = 15.0;
    final body = Path()
      ..moveTo(-w + cut, top)
      ..lineTo(w - cut, top)
      ..lineTo(w, top + cut)
      ..lineTo(w, bottom - 5)
      ..quadraticBezierTo(w, bottom, w - 5, bottom)
      ..lineTo(-w + 5, bottom)
      ..quadraticBezierTo(-w, bottom, -w, bottom - 5)
      ..lineTo(-w, top + cut)
      ..close();
    canvas.drawPath(body, Paint()..color = tag);

    // String: out of the eyelet and away over the shoulder.
    const eye = Offset(0, top + 11);
    canvas.drawPath(
      Path()
        ..moveTo(eye.dx, eye.dy)
        ..cubicTo(-4, top - 10, 18, top - 20, 30, top - 12),
      Paint()
        ..color = string
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(eye, 5.2, Paint()..color = eyelet);

    // The list: two plain lines and, between them, the one they love.
    final ink = Paint()
      ..color = lines
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-15, -10), const Offset(15, -10), ink);
    // A heart 24 wide, drawn on a unit square: (x, y) in 0..1.
    const hw = 24.0, hx = -21.0, hy = -2.0;
    Offset u(double x, double y) => Offset(hx + x * hw, hy + y * hw);
    final h1 = u(.5, .92), a = u(.18, .72), b = u(0, .5), c0 = u(0, .3);
    final heart = Path()
      ..moveTo(h1.dx, h1.dy)
      ..cubicTo(a.dx, a.dy, b.dx, b.dy, c0.dx, c0.dy)
      ..cubicTo(
        u(0, .1).dx,
        u(0, .1).dy,
        u(.15, 0).dx,
        u(.15, 0).dy,
        u(.3, 0).dx,
        u(.3, 0).dy,
      )
      ..cubicTo(
        u(.4, 0).dx,
        u(.4, 0).dy,
        u(.47, .06).dx,
        u(.47, .06).dy,
        u(.5, .16).dx,
        u(.5, .16).dy,
      )
      ..cubicTo(
        u(.53, .06).dx,
        u(.53, .06).dy,
        u(.6, 0).dx,
        u(.6, 0).dy,
        u(.7, 0).dx,
        u(.7, 0).dy,
      )
      ..cubicTo(
        u(.85, 0).dx,
        u(.85, 0).dy,
        u(1, .1).dx,
        u(1, .1).dy,
        u(1, .3).dx,
        u(1, .3).dy,
      )
      ..cubicTo(
        u(1, .5).dx,
        u(1, .5).dy,
        u(.82, .72).dx,
        u(.82, .72).dy,
        h1.dx,
        h1.dy,
      )
      ..close();
    canvas.drawPath(heart, Paint()..color = seal);
    canvas.drawLine(const Offset(7, 9), const Offset(15, 9), ink);
    canvas.drawLine(const Offset(-15, 28), const Offset(6, 28), ink);
    canvas.restore();
  }

  @override
  bool shouldRepaint(HLMarkPainter o) =>
      o.tag != tag ||
      o.lines != lines ||
      o.seal != seal ||
      o.eyelet != eyelet ||
      o.string != string ||
      o.ground != ground;
}

/// The mark in the page's ribbon, beside the name in the app's serif.
class HLLogo extends StatelessWidget {
  final double size;
  const HLLogo({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: Size.square(size),
          painter: HLMarkPainter(
            tag: c.fill,
            lines: c.on,
            seal: c.on,
            eyelet: c.paper,
            string: c.kraft,
          ),
        ),
        SizedBox(width: size * .28),
        Text('hushlist', style: hlSerif(size * .8, c.ink, height: 1)),
      ],
    );
  }
}

/// The nav's home link: the logo, back to /hushlist.
class HLHomeLink extends StatelessWidget {
  final double size;
  const HLHomeLink({super.key, this.size = 30});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Semantics(
      link: true,
      label: 'Hushlist home',
      child: InkWell(
        onTap: () => context.go('/hushlist'),
        focusColor: c.fill.withValues(alpha: .2),
        borderRadius: BorderRadius.circular(6),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            heightFactor: 1,
            child: ExcludeSemantics(child: HLLogo(size: size)),
          ),
        ),
      ),
    );
  }
}
