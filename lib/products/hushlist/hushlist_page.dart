// THESIS: /hushlist is a gift tag. Two people each write a wishlist, the other
// can quietly take an item, and the owner never sees what was taken, so the
// page proves that with the same list drawn from both sides.
// OWN-WORLD: tissue paper (or night paper in dark), kraft, hang tags, a rubber
// stamp and a tape-measure budget. Young Serif + Hanken Grotesk. The ribbon
// colour comes from the occasion and recolours the whole page.
// Every item, store and name on the page is a sample.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'doc/hl_doc.dart';
import 'hl_chrome.dart';
import 'hl_parts.dart';
import 'hl_phone.dart';
import 'hl_theme.dart';

class HushlistPage extends StatelessWidget {
  const HushlistPage({super.key});

  @override
  Widget build(BuildContext context) => const HLScope(child: _Page());
}

double _pad(double w, {double wide = 112, double narrow = 72}) =>
    hlMobile(w) ? narrow * .85 : (w < 1020 ? narrow : wide);

class _Page extends StatelessWidget {
  const _Page();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return HLDocPage(
      color: c.paper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HLNav(
            trailing: HLButton(
              'Log in',
              small: true,
              onTap: () => context.go('/hushlist/app'),
            ),
          ),
          const _Hero(),
          const _Rules(),
          const _Paste(),
          const _Yours(),
          const _Unwrap(),
          const _Screens(),
          const _Footer(),
        ],
      ),
    );
  }
}

Widget _section(BuildContext context, Widget child, {Color? bg}) {
  final w = MediaQuery.sizeOf(context).width;
  final v = _pad(w);
  return AnimatedContainer(
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeOutCubic,
    color: bg,
    padding: EdgeInsets.symmetric(vertical: v),
    child: HLMeasure(child: child),
  );
}

double _h2(double w) => hlMobile(w) ? 34 : (w < 1020 ? 44 : 54);

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final wide = w >= 1100;
    final mobile = hlMobile(w);

    Widget copy(double maxW) {
      final size = (maxW / 6.1).clamp(40.0, 88.0);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Wish loudly.\nBuy quietly.',
            style: hlSerif(size, c.ink, height: .98),
          ),
          const SizedBox(height: 22),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              'A wishlist for two. Each of you adds what you want from any store link. '
              "The other one can quietly take it, and you never see what's gone.",
              style: hlSans(18, c.ink2, height: 1.5),
            ),
          ),
          const SizedBox(height: 32),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              HLButton(
                'Start an event',
                onTap: () => context.go('/hushlist/app'),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            'Works in your browser. Nothing to download.',
            style: hlSans(13, c.ink2),
          ),
        ],
      );
    }

    Widget fig(PhoneScreen s, String title, String body) => SizedBox(
      width: HLPhone.width,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HLPhone(s),
          const SizedBox(height: 16),
          Text(title, style: hlSans(15, c.ink, weight: FontWeight.w700)),
          Text(body, style: hlSans(13.5, c.ink2, height: 1.45)),
        ],
      ),
    );

    final partner = fig(
      PhoneScreen.partner,
      'Mara opens Theo\'s list',
      "Her two stamps are hers alone, and so is the count of what she's taken.",
    );
    final own = fig(
      PhoneScreen.own,
      'Theo opens the same list',
      'No stamps, no totals, nothing to give it away.',
    );

    Widget phones;
    if (mobile) {
      phones = Column(
        children: [
          FittedBox(fit: BoxFit.scaleDown, child: partner),
          const SizedBox(height: 36),
          FittedBox(fit: BoxFit.scaleDown, child: own),
        ],
      );
    } else {
      phones = FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            partner,
            const SizedBox(width: 28),
            Padding(padding: const EdgeInsets.only(top: 56), child: own),
          ],
        ),
      );
    }

    return HLMeasure(
      child: Padding(
        padding: EdgeInsets.only(
          top: mobile ? 24 : 40,
          bottom: _pad(w, wide: 96, narrow: 64),
        ),
        child: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: LayoutBuilder(builder: (_, k) => copy(k.maxWidth)),
                  ),
                  const SizedBox(width: 56),
                  phones,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LayoutBuilder(builder: (_, k) => copy(k.maxWidth)),
                  SizedBox(height: mobile ? 40 : 56),
                  Center(child: phones),
                ],
              ),
      ),
    );
  }
}

/// Lays [a] and [b] side by side when there is room, stacked otherwise.
class _Pair extends StatelessWidget {
  final Widget a, b;
  final bool flip; // when stacked, show b first
  const _Pair({required this.a, required this.b, this.flip = false});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    if (w >= 860) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(child: a),
          const SizedBox(width: 72),
          Expanded(child: b),
        ],
      );
    }
    final stackGap = SizedBox(height: hlMobile(w) ? 36 : 48);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: flip ? [b, stackGap, a] : [a, stackGap, b],
    );
  }
}

Widget _copy(
  HLColors c,
  double w,
  String h,
  List<String> paras, {
  Color? color,
  Color? paraColor,
}) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(h, style: hlSerif(_h2(w), color ?? c.ink)),
      for (final p in paras) ...[
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(p, style: hlSans(16, paraColor ?? c.ink2, height: 1.55)),
        ),
      ],
    ],
  );
}

// ───────────────────────────── rules ─────────────────────────────

class _Rules extends StatelessWidget {
  const _Rules();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    Widget row(String l, Widget v) => Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 104, child: Text(l, style: hlSans(13, c.ink2))),
          const SizedBox(width: 12),
          Expanded(child: v),
        ],
      ),
    );
    Widget big(String n, [String? tail]) => Text.rich(
      TextSpan(
        children: [
          TextSpan(text: n, style: hlSerif(24, c.ink, height: 1)),
          if (tail != null)
            TextSpan(
              text: ' $tail',
              style: hlSans(15, c.ink, weight: FontWeight.w600),
            ),
        ],
      ),
    );
    Widget val(String t) => Text(
      t,
      style: hlSans(15, c.ink, weight: FontWeight.w600, height: 1.35),
    );
    Widget ini(String t) => Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(shape: BoxShape.circle, color: c.fill),
      alignment: Alignment.center,
      child: Text(t, style: hlSerif(16, c.on, height: 1)),
    );

    final slip = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: Transform.rotate(
          angle: .024,
          child: HLSlipShape(
            color: c.card,
            holeColor: c.paper2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Set by Mara', style: hlSans(12, c.ink2)),
                      Text('Agreed', style: hlSans(12, c.ink2)),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 6, 0, 12),
                  child: Text('Christmas 2026', style: hlSerif(30, c.ink)),
                ),
                row('Gift limit', big('Up to 4')),
                row(
                  'Each asks for',
                  val('A want, a need, something to wear, something to read'),
                ),
                row('Buy by', val('Dec 20')),
                row('Open on', val('Dec 25, morning')),
                row('Claims', val("Hidden from the person they're for")),
                Container(
                  padding: const EdgeInsets.only(top: 16),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: c.ink)),
                  ),
                  child: Row(
                    children: [
                      ini('M'),
                      const SizedBox(width: 10),
                      ini('T'),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Both shook on it.',
                          style: hlSans(13, c.ink2),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    return _section(
      context,
      bg: c.paper2,
      _Pair(
        a: _copy(c, w, 'Agree the rules before anyone shops.', const [
          'Whoever starts the event sets how many gifts each can give, and what each person asks for. '
              'The other one reads it and shakes on it. After that the app keeps count, so nobody has '
              'to be the one who says "that\'s enough."',
          'There is no price cap. Spend what feels right on each gift.',
        ]),
        b: slip,
      ),
    );
  }
}

// ───────────────────────────── paste a link ─────────────────────────────

class _Sample {
  final String url, title, price;
  final Art art;
  const _Sample(this.url, this.title, this.price, this.art);
}

const _samples = <String, _Sample>{
  'Pour-over set': _Sample(
    'kilnandco.example/shop/pour-over-set',
    'Pour-over set, matte green',
    '\$58.00',
    Art.mug,
  ),
  'Desk lamp': _Sample(
    'lumenhome.example/p/brass-desk-lamp',
    'Brass desk lamp',
    '\$60.00',
    Art.lamp,
  ),
  'Scarf': _Sample(
    'northfield.example/scarves/merino-plum',
    'Merino scarf, plum',
    '\$79.00',
    Art.scarf,
  ),
};

class _Paste extends StatefulWidget {
  const _Paste();

  @override
  State<_Paste> createState() => _PasteState();
}

enum _Phase { idle, typing, reading, done }

class _PasteState extends State<_Paste> {
  String _key = _samples.keys.first;
  String _typed = '';
  _Phase _phase = _Phase.idle;
  Timer? _timer;
  bool _started = false;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _run(String k) {
    _timer?.cancel();
    final s = _samples[k]!;
    setState(() => _key = k);
    if (MediaQuery.of(context).disableAnimations) {
      setState(() {
        _typed = s.url;
        _phase = _Phase.done;
      });
      return;
    }
    setState(() {
      _typed = '';
      _phase = _Phase.typing;
    });
    var i = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 22), (t) {
      i++;
      if (i >= s.url.length) {
        t.cancel();
        setState(() {
          _typed = s.url;
          _phase = _Phase.reading;
        });
        _timer = Timer(const Duration(milliseconds: 650), () {
          if (!mounted) return;
          setState(() => _phase = _Phase.done);
          // Nothing to press: the demo walks through the samples itself.
          _timer = Timer(const Duration(milliseconds: 3800), () {
            if (!mounted) return;
            final keys = _samples.keys.toList();
            _run(keys[(keys.indexOf(k) + 1) % keys.length]);
          });
        });
      } else {
        setState(() => _typed = s.url.substring(0, i));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final s = _samples[_key]!;
    final done = _phase == _Phase.done;
    final loading = _phase == _Phase.reading || _phase == _Phase.typing;
    final artSize = hlMobile(w) ? 84.0 : 112.0;

    final demo = _OnVisible(
      fire: () {
        if (!_started) {
          _started = true;
          _run(_key);
        }
      },
      child: Container(
        padding: EdgeInsets.all(hlMobile(w) ? 18 : 24),
        decoration: BoxDecoration(
          color: c.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: c.rule),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: c.dark ? .4 : .18),
              blurRadius: 50,
              offset: const Offset(0, 40),
              spreadRadius: -40,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: c.paper,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.rule, width: 1.5),
              ),
              child: Row(
                children: [
                  Icon(Icons.link_rounded, size: 18, color: c.rk),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _typed.isEmpty ? 'Paste a product link' : _typed,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hlSans(15, _typed.isEmpty ? c.ink2 : c.ink),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              switchInCurve: Curves.easeOutCubic,
              transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(
                  scale: Tween(begin: .94, end: 1.0).animate(a),
                  child: child,
                ),
              ),
              child: Row(
                key: ValueKey('$_key$done'),
                children: [
                  loading || _phase == _Phase.idle
                      ? Container(
                          width: artSize,
                          height: artSize,
                          decoration: BoxDecoration(
                            color: c.rule,
                            borderRadius: BorderRadius.circular(artSize * .22),
                          ),
                        )
                      : HLArt(s.art, size: artSize),
                  const SizedBox(width: 20),
                  Expanded(
                    child: loading || _phase == _Phase.idle
                        ? Text(
                            loading
                                ? 'Reading the page…'
                                : 'Pick a link to try',
                            style: hlSans(16, c.ink2, weight: FontWeight.w600),
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.title,
                                style: hlSans(
                                  19,
                                  c.ink,
                                  weight: FontWeight.w600,
                                  height: 1.25,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                s.price,
                                style: hlSans(
                                  30,
                                  c.ink,
                                  weight: FontWeight.w700,
                                  height: 1,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                children: [
                                  for (final t in const [
                                    'Picture',
                                    'Name',
                                    'Price',
                                  ])
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.check_rounded,
                                          size: 13,
                                          color: c.rk,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          t,
                                          style: hlSans(
                                            12,
                                            c.rk,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.only(top: 14),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.rule)),
              ),
              child: Text(
                "Got the price wrong, or a store won't let us read it? Tap anything and type it in.",
                style: hlSans(13, c.ink2, height: 1.45),
              ),
            ),
          ],
        ),
      ),
    );

    return _section(
      context,
      _Pair(
        flip: true,
        a: demo,
        b: _copy(c, w, 'Paste a link. Get a wish.', const [
          'Any store, any product page. Hushlist reads the picture, the name and the price, and shows '
              'you what it found so you can fix it. It checks the price again before you buy, and tells '
              'only the buyer when it drops.',
        ]),
      ),
    );
  }
}

/// Fires [fire] once, the first time the child scrolls into the lower part of
/// the viewport — so the demo plays when it is seen, not while off screen.
class _OnVisible extends StatefulWidget {
  final VoidCallback fire;
  final Widget child;
  const _OnVisible({required this.fire, required this.child});

  @override
  State<_OnVisible> createState() => _OnVisibleState();
}

class _OnVisibleState extends State<_OnVisible> {
  ScrollNotificationObserverState? _observer;
  bool _fired = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _observer?.removeListener(_onScroll);
    _observer = ScrollNotificationObserver.maybeOf(context)
      ?..addListener(_onScroll);
  }

  void _onScroll(ScrollNotification _) => _check();

  void _check() {
    if (_fired || !mounted) return;
    final ro = context.findRenderObject();
    if (ro is! RenderBox || !ro.attached || !ro.hasSize) return;
    final y = ro.localToGlobal(Offset.zero).dy;
    if (y < MediaQuery.sizeOf(context).height * .8) {
      _fired = true;
      widget.fire();
    }
  }

  @override
  void dispose() {
    _observer?.removeListener(_onScroll);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

// ───────────────────────────── occasions ─────────────────────────────

class _Occasion {
  final String name;
  final Ribbon ribbon;
  final String gifts, ask, date;
  const _Occasion(this.name, this.ribbon, this.gifts, this.ask, this.date);
}

const _occasions = <_Occasion>[
  _Occasion(
    'Christmas',
    Ribbon.holly,
    'Up to 4',
    'A want, a need, to wear, to read',
    'Opens Dec 25',
  ),
  _Occasion(
    'Anniversary',
    Ribbon.cobalt,
    'Just 1',
    'Something for the two of you',
    'Opens Jun 14',
  ),
  _Occasion(
    'Birthday',
    Ribbon.saffron,
    'Up to 3',
    'Something small, silly and sweet',
    'Opens Mar 3',
  ),
  _Occasion(
    "Valentine's",
    Ribbon.blush,
    'Up to 2',
    'A card they keep, one treat',
    'Opens Feb 14',
  ),
  _Occasion(
    'Housewarming',
    Ribbon.pine,
    'Up to 5',
    'Things for the new place',
    'Opens on move-in day',
  ),
];

class _Yours extends StatefulWidget {
  const _Yours();

  @override
  State<_Yours> createState() => _YoursState();
}

class _YoursState extends State<_Yours> {
  final int _i = 0;

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final o = _occasions[_i];

    Widget chip(int i) {
      final on = i == _i;
      // A picture of the choice, not a control: the page keeps one ribbon.
      return ExcludeSemantics(
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? c.on : null,
            borderRadius: BorderRadius.circular(99),
            border: on
                ? null
                : Border.all(color: c.on.withValues(alpha: .7), width: 1.5),
          ),
          child: Text(
            _occasions[i].name,
            style: hlSans(
              14,
              on ? c.fill : c.on,
              weight: FontWeight.w600,
              height: 1.1,
            ),
          ),
        ),
      );
    }

    Widget li(String l, String v) => Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l, style: hlSans(14, c.ink2)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              v,
              textAlign: TextAlign.right,
              style: hlSans(14, c.ink, weight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );

    final tag = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Transform.rotate(
            angle: -.035,
            child: HLTagShape(
              color: c.paper,
              holeColor: c.fill,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: 'To ', style: hlSans(13, c.ink2)),
                            TextSpan(
                              text: 'Theo',
                              style: hlSans(13, c.ink, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(text: 'From ', style: hlSans(13, c.ink2)),
                            TextSpan(
                              text: 'Mara',
                              style: hlSans(13, c.ink, weight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(o.name, style: hlSerif(54, c.rk)),
                  ),
                  const SizedBox(height: 4),
                  Text(o.date, style: hlSans(14, c.ink2)),
                  const SizedBox(height: 20),
                  li('Gifts', o.gifts),
                  li('Ask for', o.ask),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _copy(
          c,
          w,
          "Every couple's list is its own.",
          const [
            'Christmas is the loud one. Anniversaries, birthdays, Valentine\'s and housewarmings each '
                'start with their own sensible rules and their own ribbon. Change any of it.',
          ],
          color: c.on,
          paraColor: c.on.withValues(alpha: .92),
        ),
        const SizedBox(height: 30),
        Semantics(
          label: 'Occasion',
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [for (var i = 0; i < _occasions.length; i++) chip(i)],
          ),
        ),
      ],
    );

    return _section(
      context,
      bg: c.fill,
      _Pair(a: text, b: tag),
    );
  }
}

// ───────────────────────────── unwrap + shelf ─────────────────────────────

class _Unwrap extends StatelessWidget {
  const _Unwrap();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    final papers = [c.kraft, const Color(0xFF2A2420), c.tint2];

    final parcels = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 480),
      child: Row(
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.rule),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: LayoutBuilder(
                        builder: (_, k) => HLArt(
                          Art.mug,
                          size: (k.maxWidth * .6).clamp(24, 56),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pour-over set',
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: hlSans(
                        11,
                        c.ink,
                        weight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final p in papers) ...[
            const SizedBox(width: 12),
            Expanded(
              child: HLParcel(paper: p, ribbon: c.fill),
            ),
          ],
        ],
      ),
    );

    const rows = [
      (
        'Christmas 2025',
        'Wool slippers, cast-iron pan, a cookbook',
        'Nailed it, nailed it, close',
      ),
      ('Birthday 2026', 'Film camera, two rolls', 'Nailed it, not quite'),
      ('Anniversary 2026', 'Pottery class for two', 'Nailed it'),
    ];

    Widget ledger() => LayoutBuilder(
      builder: (context, k) {
        if (k.maxWidth >= 520) {
          Widget head(String t) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              t.toUpperCase(),
              style: hlSans(
                11,
                c.ink2,
                weight: FontWeight.w700,
                spacing: 1.1,
                height: 1,
              ),
            ),
          );
          Widget cell(Widget child) => Container(
            padding: const EdgeInsets.fromLTRB(0, 15, 12, 15),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: c.rule)),
            ),
            child: child,
          );
          return Table(
            columnWidths: const {
              0: FlexColumnWidth(1.3),
              1: FlexColumnWidth(1.5),
              2: FlexColumnWidth(1.2),
            },
            children: [
              TableRow(
                children: [
                  head('Event'),
                  head('You gave'),
                  head('How it landed'),
                ],
              ),
              for (final r in rows)
                TableRow(
                  children: [
                    cell(Text(r.$1, style: hlSerif(18, c.ink))),
                    cell(Text(r.$2, style: hlSans(14.5, c.ink, height: 1.4))),
                    cell(Text(r.$3, style: hlSans(14.5, c.ink, height: 1.4))),
                  ],
                ),
            ],
          );
        }
        return Column(
          children: [
            for (final r in rows)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.rule)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.$1, style: hlSerif(18, c.ink)),
                    const SizedBox(height: 4),
                    Text(r.$2, style: hlSans(14.5, c.ink, height: 1.4)),
                    Text(r.$3, style: hlSans(14, c.ink2, height: 1.4)),
                  ],
                ),
              ),
          ],
        );
      },
    );

    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ledger(),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: c.tint,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.sell_outlined, size: 18, color: c.rk),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: "You're about to buy a cast-iron pan. ",
                        style: hlSans(
                          14,
                          c.ink,
                          weight: FontWeight.w700,
                          height: 1.45,
                        ),
                      ),
                      TextSpan(
                        text: 'You gave Theo one in December 2025.',
                        style: hlSans(14, c.ink, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return _section(
      context,
      _Pair(
        a: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _copy(c, w, 'Open it together. Then keep it.', const [
              'On the day the lists flip. Every gift is a wrapped parcel until you open it, with who bought '
                  'it and what they paid. Tell them how it landed and it goes on the shelf, so next year '
                  'nobody buys the same pan twice.',
            ]),
            const SizedBox(height: 34),
            parcels,
          ],
        ),
        b: right,
      ),
    );
  }
}

// ───────────────────────────── six screens ─────────────────────────────

class _Screens extends StatelessWidget {
  const _Screens();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    const items = [
      (
        PhoneScreen.start,
        'Start an event',
        'Pick the occasion, name it, invite one person with a code.',
      ),
      (
        PhoneScreen.rules,
        'Set the rules',
        'A gift count and what each asks for. Both shake on it before anything is added.',
      ),
      (
        PhoneScreen.add,
        'Add a wish',
        'Paste a link. The picture, name and price fill in. Say how badly you want it.',
      ),
      (
        PhoneScreen.partner,
        'Their list',
        "Stamps show what you've taken. Price drops reach only you.",
      ),
      (
        PhoneScreen.own,
        'My list',
        "The same list from the owner's side. Nothing tells them what's gone. Add sits above the tabs.",
      ),
      (
        PhoneScreen.unwrap,
        'Unwrap',
        'On the day, each gift opens on its own. Rate it and it goes on the shelf.',
      ),
    ];
    return _section(
      context,
      bg: c.paper2,
      LayoutBuilder(
        builder: (context, k) {
          final per = hlMobile(w) ? 1 : (k.maxWidth >= 940 ? 3 : 2);
          const gap = 32.0;
          final cell = ((k.maxWidth - gap * (per - 1)) / per).clamp(
            0.0,
            HLPhone.width,
          );
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('The app, in six screens.', style: hlSerif(_h2(w), c.ink)),
              const SizedBox(height: 16),
              Text(
                'One event, two phones. Items and stores are samples.',
                style: hlSans(16, c.ink2),
              ),
              const SizedBox(height: 48),
              Center(
                child: Wrap(
                  spacing: gap,
                  runSpacing: 56,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final (s, t, d) in items)
                      SizedBox(
                        width: cell,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            FittedBox(fit: BoxFit.scaleDown, child: HLPhone(s)),
                            const SizedBox(height: 16),
                            Text(
                              t,
                              style: hlSans(15, c.ink, weight: FontWeight.w700),
                            ),
                            Text(d, style: hlSans(13.5, c.ink2, height: 1.45)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) => const HLFooter();
}
