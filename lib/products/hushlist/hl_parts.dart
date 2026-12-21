// Small drawn pieces shared by the marketing page and the app: product art,
// wrapped parcels, the rubber stamp, the budget ruler, buttons, chips and the
// two paper shapes (hang tag, cut-corner slip).

import 'package:flutter/material.dart';

import 'hl_theme.dart';

enum Art { mug, shoe, book, lamp, scarf }

/// Sample products are drawn, never photographed: no real pictures exist yet.
class HLArt extends StatelessWidget {
  final Art kind;
  final double size;
  const HLArt(this.kind, {super.key, this.size = 46});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * .22),
      child: CustomPaint(size: Size.square(size), painter: _ArtPainter(kind)),
    ),
  );
}

class _ArtPainter extends CustomPainter {
  final Art kind;
  const _ArtPainter(this.kind);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 56);
    Paint f(int c, [double a = 1]) =>
        Paint()..color = Color(c).withValues(alpha: a);
    RRect rr(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    void bg(int c) => canvas.drawRect(const Rect.fromLTWH(0, 0, 56, 56), f(c));
    switch (kind) {
      case Art.mug:
        bg(0xFFE9CDA9);
        canvas.drawRRect(rr(14, 18, 24, 26, 5), f(0xFF2F5D50));
        canvas.drawPath(
          Path()
            ..moveTo(38, 24)
            ..lineTo(42, 24)
            ..arcToPoint(const Offset(42, 36), radius: const Radius.circular(6))
            ..lineTo(38, 36),
          Paint()
            ..color = const Color(0xFF2F5D50)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4,
        );
        canvas.drawRRect(rr(14, 18, 24, 5, 2.5), f(0xFFFFFFFF, .28));
      case Art.shoe:
        bg(0xFFCFE0EA);
        canvas.drawPath(
          Path()
            ..moveTo(8, 38)
            ..relativeCubicTo(0, -4, 2, -6, 5, -7)
            ..relativeLineTo(7, -3)
            ..relativeLineTo(4, 4)
            ..relativeLineTo(10, 2)
            ..relativeCubicTo(5, 1, 9, 4, 9, 8)
            ..relativeLineTo(0, 2)
            ..lineTo(8, 40)
            ..close(),
          f(0xFFFFFFFF),
        );
        canvas.drawRRect(rr(8, 40, 38, 5, 2.5), f(0xFF2A2F3A));
        final lace = Paint()
          ..color = const Color(0xFFC3D0D9)
          ..strokeWidth = 2;
        canvas.drawLine(const Offset(20, 28), const Offset(23, 32), lace);
        canvas.drawLine(const Offset(26, 29), const Offset(29, 33), lace);
      case Art.book:
        bg(0xFFEBD9D2);
        canvas.drawRRect(rr(15, 10, 26, 36, 2), f(0xFF8E2F2F));
        canvas.drawRect(const Rect.fromLTWH(15, 10, 4, 36), f(0xFF6E2222));
        canvas.drawRect(const Rect.fromLTWH(23, 18, 14, 3), f(0xFFF4E3CF));
        canvas.drawRect(const Rect.fromLTWH(23, 24, 10, 2), f(0xFFF4E3CF, .7));
      case Art.lamp:
        bg(0xFF243049);
        canvas.drawPath(
          Path()
            ..moveTo(19, 14)
            ..lineTo(37, 14)
            ..lineTo(42, 30)
            ..lineTo(14, 30)
            ..close(),
          f(0xFFF2C265),
        );
        canvas.drawRect(const Rect.fromLTWH(26, 30, 4, 12), f(0xFFC9CED8));
        canvas.drawRRect(rr(19, 42, 18, 4, 2), f(0xFFC9CED8));
      case Art.scarf:
        bg(0xFFE8DFF1);
        canvas.drawPath(
          Path()
            ..moveTo(12, 10)
            ..lineTo(26, 10)
            ..lineTo(26, 30)
            ..lineTo(34, 30)
            ..lineTo(34, 46)
            ..lineTo(20, 46)
            ..lineTo(20, 26)
            ..lineTo(12, 26)
            ..close(),
          f(0xFF6A4FA3),
        );
        final s = Paint()
          ..color = const Color(0xFFE8DFF1)
          ..strokeWidth = 2;
        canvas.drawLine(const Offset(12, 17), const Offset(26, 17), s);
        canvas.drawLine(const Offset(20, 33), const Offset(34, 33), s);
        canvas.drawLine(const Offset(20, 39), const Offset(34, 39), s);
    }
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.kind != kind;
}

/// A wrapped gift: paper, a ribbon cross and a bow in the event's ribbon.
class HLParcel extends StatelessWidget {
  final Color paper;
  final Color ribbon;
  const HLParcel({super.key, required this.paper, required this.ribbon});

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Wrapped gift',
    child: AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: CustomPaint(painter: _ParcelPainter(paper, ribbon)),
      ),
    ),
  );
}

class _ParcelPainter extends CustomPainter {
  final Color paper, ribbon;
  const _ParcelPainter(this.paper, this.ribbon);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, 100, 100),
      Paint()..color = paper,
    );
    final r = Paint()..color = ribbon;
    canvas.drawRect(const Rect.fromLTWH(44, 0, 12, 100), r);
    canvas.drawRect(const Rect.fromLTWH(0, 44, 100, 12), r);
    for (final s in [-1.0, 1.0]) {
      canvas.save();
      canvas.translate(50 + s * 13, 38);
      canvas.rotate(s * -.45);
      final loop = Rect.fromCenter(center: Offset.zero, width: 26, height: 14);
      canvas.drawOval(loop, r);
      canvas.drawOval(
        loop,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x2E000000),
      );
      canvas.restore();
    }
    canvas.drawCircle(const Offset(50, 42), 6, r);
  }

  @override
  bool shouldRepaint(_ParcelPainter old) =>
      old.paper != paper || old.ribbon != ribbon;
}

/// "Got it": the mark only the buyer ever sees.
class HLStamp extends StatelessWidget {
  final String text;
  const HLStamp(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Transform.rotate(
      angle: -.14,
      child: Opacity(
        opacity: .9,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7),
          decoration: BoxDecoration(
            border: Border.all(color: c.rk, width: 2),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(
            text.toUpperCase(),
            style: hlSans(10.5, c.rk, weight: FontWeight.w800, spacing: 1.5),
          ),
        ),
      ),
    );
  }
}

class HLChip extends StatelessWidget {
  final String label;
  final bool on;
  final IconData? icon;
  final VoidCallback? onTap;
  final double size;
  const HLChip(
    this.label, {
    super.key,
    this.on = false,
    this.icon,
    this.onTap,
    this.size = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final fg = on ? c.on : c.ink;
    final body = Container(
      constraints: const BoxConstraints(minHeight: 28),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: on ? c.fill : c.card,
        border: Border.all(color: on ? c.fill : c.rule),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: size + 1, color: on ? c.on : c.rk),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              style: hlSans(
                size,
                fg,
                weight: on ? FontWeight.w600 : FontWeight.w400,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return body;
    return Semantics(
      button: true,
      selected: on,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        focusColor: c.fill.withValues(alpha: .25),
        child: body,
      ),
    );
  }
}

/// The one button: ribbon fill, or an ink outline when [ghost].
class HLButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool ghost;
  final bool small;
  final bool expand;
  final bool busy;
  const HLButton(
    this.label, {
    super.key,
    this.icon,
    this.onTap,
    this.ghost = false,
    this.small = false,
    this.expand = false,
    this.busy = false,
  });

  @override
  State<HLButton> createState() => _HLButtonState();
}

class _HLButtonState extends State<HLButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final enabled = widget.onTap != null && !widget.busy;
    final fg = widget.ghost ? c.ink : c.on;
    final h = widget.small ? 44.0 : 54.0;
    final radius = BorderRadius.circular(widget.small ? 10 : 14);
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: MouseRegion(
        onEnter: (_) => setState(() => _hover = true),
        onExit: (_) => setState(() => _hover = false),
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          offset: _hover && enabled ? const Offset(0, -.04) : Offset.zero,
          child: Opacity(
            opacity: enabled || widget.busy ? 1 : .5,
            child: Material(
              color: widget.ghost ? Colors.transparent : c.fill,
              shape: RoundedRectangleBorder(
                borderRadius: radius,
                side: widget.ghost
                    ? BorderSide(color: c.ink, width: 1.5)
                    : BorderSide.none,
              ),
              child: InkWell(
                onTap: enabled ? widget.onTap : null,
                borderRadius: radius,
                focusColor: (widget.ghost ? c.ink : c.on).withValues(alpha: .2),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: h,
                    minWidth: widget.expand ? double.infinity : 0,
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: widget.small ? 14 : 26,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisSize: widget.expand
                          ? MainAxisSize.max
                          : MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.busy)
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: fg,
                            ),
                          )
                        else if (widget.icon != null)
                          Icon(widget.icon, size: 18, color: fg),
                        if (widget.busy || widget.icon != null)
                          const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            widget.label,
                            textAlign: TextAlign.center,
                            style: hlSans(
                              widget.small ? 13 : 15,
                              fg,
                              weight: FontWeight.w700,
                              height: 1.2,
                            ),
                          ),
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

/// Hang tag: cut shoulders, a punched hole and a drop shadow that follows the cut.
class HLTagShape extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color holeColor;
  final EdgeInsets padding;
  const HLTagShape({
    super.key,
    required this.child,
    required this.color,
    required this.holeColor,
    this.padding = const EdgeInsets.fromLTRB(34, 52, 34, 32),
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      PhysicalShape(
        clipper: const _TagClipper(),
        color: color,
        elevation: 14,
        shadowColor: Colors.black,
        child: Padding(padding: padding, child: child),
      ),
      Positioned(
        top: 16,
        left: 0,
        right: 0,
        child: Center(
          child: Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(shape: BoxShape.circle, color: holeColor),
          ),
        ),
      ),
    ],
  );
}

class _TagClipper extends CustomClipper<Path> {
  const _TagClipper();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(50, 0)
    ..lineTo(s.width - 50, 0)
    ..lineTo(s.width, 50)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..lineTo(0, 50)
    ..close();
  @override
  bool shouldReclip(_) => false;
}

/// Cut-corner slip, for the rules.
class HLSlipShape extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color holeColor;
  const HLSlipShape({
    super.key,
    required this.child,
    required this.color,
    required this.holeColor,
  });

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      PhysicalShape(
        clipper: const _SlipClipper(),
        color: color,
        elevation: 12,
        shadowColor: Colors.black,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 34, 28, 26),
          child: child,
        ),
      ),
      Positioned(
        top: 11,
        left: 11,
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(shape: BoxShape.circle, color: holeColor),
        ),
      ),
    ],
  );
}

class _SlipClipper extends CustomClipper<Path> {
  const _SlipClipper();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(40, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(0, s.height)
    ..lineTo(0, 40)
    ..close();
  @override
  bool shouldReclip(_) => false;
}

/// Hang-tag chip used in the phone headers.
class HLTagChip extends StatelessWidget {
  final String label;
  final double size;
  const HLTagChip(this.label, {super.key, this.size = 11});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return ClipPath(
      clipper: const _ChipClipper(),
      child: Container(
        color: c.tint2,
        padding: EdgeInsets.fromLTRB(size * 2.1, 4, size, 4),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: hlSans(size, c.ink, weight: FontWeight.w700, height: 1.3),
        ),
      ),
    );
  }
}

class _ChipClipper extends CustomClipper<Path> {
  const _ChipClipper();
  @override
  Path getClip(Size s) => Path()
    ..moveTo(s.height / 2, 0)
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(s.height / 2, s.height)
    ..lineTo(0, s.height / 2)
    ..close();
  @override
  bool shouldReclip(_) => false;
}

String hlMoney(num v) =>
    v == v.roundToDouble() ? '\$${v.toInt()}' : '\$${v.toStringAsFixed(2)}';

/// An empty tab: a mark, a few words, and at most one thing to do.
class HLEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? line;
  final Widget? action;
  const HLEmpty({
    super.key,
    required this.icon,
    required this.title,
    this.line,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.tint),
            child: Icon(icon, size: 26, color: c.rk),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: hlSerif(22, c.ink, height: 1.2),
          ),
          if (line != null) ...[
            const SizedBox(height: 6),
            Text(
              line!,
              textAlign: TextAlign.center,
              style: hlSans(14.5, c.ink2, height: 1.45),
            ),
          ],
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}
