// One event: their list (where you claim), my list (where you wish), the
// rules, and the unwrap. The claim is the secret: see firestore.rules.
// Laid out as a phone app: the event's tag and countdown on top, one tab's
// list in the middle, and the tabs pinned to the floor with that tab's action
// above them. The phones on /hushlist draw this same widget with sample data.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../doc/hl_doc.dart';
import '../hl_chrome.dart';
import '../hl_parts.dart';
import '../hl_theme.dart';
import 'hl_app_page.dart';
import 'hl_forms.dart';
import 'hl_models.dart';
import 'hl_repo.dart';

num? parsePrice(String s) {
  final n = num.tryParse(s.replaceAll(RegExp(r'[^0-9.]'), ''));
  return (n == null || n <= 0 || n >= 1e6) ? null : n;
}

/// Who is looking. The app's own screens use the signed-in person; a sample
/// phone on the marketing page names its owner.
class HLMe extends InheritedWidget {
  final String uid;
  const HLMe({super.key, required this.uid, required super.child});

  static String of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HLMe>()?.uid ?? HLRepo.uid;

  @override
  bool updateShouldNotify(HLMe old) => old.uid != uid;
}

/// Everything an event screen reads. [HLEventView] makes the live set from
/// Firestore; the marketing page's phones pass samples.
class HLEventData {
  final Stream<HLEvent?> event;
  final Stream<List<HLWish>> wishes;
  final Stream<List<HLClaim>> mine;
  final Stream<Map<String, Landing>> ratings;
  final Stream<List<HLInvitation>> invites;
  final Stream<List<HLClaim>> Function() forMe;
  final Future<List<ShelfEntry>> history;
  const HLEventData({
    required this.event,
    required this.wishes,
    required this.mine,
    required this.ratings,
    required this.invites,
    required this.forMe,
    required this.history,
  });
}

const hlTabs = [
  (Icons.format_list_bulleted_rounded, 'Their list'),
  (Icons.card_giftcard_outlined, 'My list'),
  (Icons.description_outlined, 'Rules'),
  (Icons.redeem_rounded, 'Unwrap'),
];

class HLEventView extends StatefulWidget {
  final String eventId;
  final VoidCallback onBack;

  /// Sample data instead of Firestore.
  final HLEventData? data;
  final int tab;
  final bool adding;

  /// Gifts already unwrapped when the screen opens.
  final Set<String> opened;

  /// What the add form starts filled with.
  final HLWish? draft;
  const HLEventView({
    super.key,
    required this.eventId,
    required this.onBack,
    this.data,
    this.tab = 0,
    this.adding = false,
    this.opened = const {},
    this.draft,
  });

  @override
  State<HLEventView> createState() => _HLEventViewState();
}

/// Listens to [src] once, on first use, and hands every later listener the latest value straight away.
class _Kept<T> {
  _Kept(this._src);
  final Stream<T> _src;
  final _out = StreamController<T>.broadcast();
  StreamSubscription<T>? _sub;
  T? _last;
  bool _has = false;

  Stream<T> get stream => Stream<T>.multi((m) {
    _sub ??= _src.listen((v) {
      _last = v;
      _has = true;
      _out.add(v);
    }, onError: _out.addError);
    if (_has) m.add(_last as T);
    final s = _out.stream.listen(m.add, onError: m.addError);
    m.onCancel = s.cancel;
  });

  void close() {
    _sub?.cancel();
    _out.close();
  }
}

class _HLEventViewState extends State<HLEventView> {
  // Streams are made once: a new Stream per build would resubscribe, and each
  // subscription is billed reads.
  // Each is kept: switching tabs mounts the new tab before the old one lets go, and a plain Firestore stream does not replay
  // its last snapshot to a late listener, so the tab would sit on its spinner until something changed.
  final _kept = <_Kept>[];
  Stream<T> _keep<T>(Stream<T> s) {
    final k = _Kept<T>(s);
    _kept.add(k);
    return k.stream;
  }

  late final HLEventData _d =
      widget.data ??
      HLEventData(
        event: _keep(HLRepo.event(widget.eventId)),
        wishes: _keep(HLRepo.wishes(widget.eventId)),
        mine: _keep(HLRepo.myClaims(widget.eventId)),
        ratings: _keep(HLRepo.ratings(widget.eventId)),
        invites: _keep(HLRepo.sentInvites(widget.eventId)),
        forMe: () => _keep(HLRepo.giftsForMe(widget.eventId)),
        history: HLRepo.shelf(),
      );
  Stream<List<HLClaim>>? _forMe;
  late int _tab = widget.tab;
  late bool _adding = widget.adding;
  String? _ribbonFor;

  // The tabs live on the page's floor, outside this widget: handed over after each build.
  // So does the event's name tag, which takes the logo's place in the nav on a phone.
  ValueNotifier<Widget?>? _slot, _leadSlot;
  Widget? _bar, _lead;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _slot = HLBottomBar.maybeOf(context);
    _leadSlot = HLBottomBar.leadOf(context);
  }

  void _post(Widget? bar, [Widget? lead]) {
    _bar = bar;
    _lead = lead;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (identical(_bar, bar)) _slot?.value = bar;
      if (identical(_lead, lead)) _leadSlot?.value = lead;
    });
  }

  @override
  void dispose() {
    for (final (slot, mine) in [(_slot, _bar), (_leadSlot, _lead)]) {
      if (slot == null) continue;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (identical(slot.value, mine)) slot.value = null;
      });
    }
    for (final k in _kept) {
      k.close();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return StreamBuilder<HLEvent?>(
      stream: _d.event,
      builder: (context, snap) {
        if (snap.hasError) {
          _post(null);
          return _Message(
            onBack: widget.onBack,
            text: "You can't open this event. It may have been removed.",
          );
        }
        final e = snap.data;
        if (!snap.hasData) {
          _post(null);
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 120),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }
        if (e == null) {
          _post(null);
          return _Message(onBack: widget.onBack, text: 'That event is gone.');
        }
        // A sample phone keeps the page's ribbon; only the real event takes it over.
        if (_ribbonFor != e.id && widget.data == null) {
          _ribbonFor = e.id;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) HLScope.state(context).setRibbon(e.ribbon);
          });
        }
        if (e.open) _forMe ??= _d.forMe();
        final me = HLMe.of(context);
        final partner = e.partnerOf(me);
        final pName = e.nameOf(partner);
        final w = MediaQuery.sizeOf(context).width;
        void go(int i) => setState(() {
          _tab = i;
          _adding = false;
        });

        final phone = hlMobile(MediaQuery.sizeOf(context).width);
        final when = e.open
            ? 'Opened ${hlDay(e.openOn)}'
            : switch (e.daysToOpen) {
                <= 1 => 'Opens tomorrow',
                final d => 'Opens in $d days',
              };
        final back = _adding ? 'My list' : 'All events';
        final VoidCallback onBack = _adding
            ? () => setState(() => _adding = false)
            : widget.onBack;

        Widget? dock;
        if (_tab == 1 && e.locked) {
          dock = Row(
            children: [
              Icon(Icons.visibility_off_outlined, size: 18, color: c.ink2),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  e.open
                      ? "It's open. Your gifts are on Unwrap."
                      : "Nothing here shows what's been taken. You'll find out ${hlDay(e.openOn)}.",
                  style: hlSans(13, c.ink2, height: 1.35),
                ),
              ),
              const SizedBox(width: 12),
              HLButton(
                'Add',
                small: true,
                icon: Icons.add_rounded,
                onTap: () => setState(() => _adding = true),
              ),
            ],
          );
        } else if (_tab == 2 && e.paired && !e.agreed.contains(me)) {
          dock = HLButton(
            'Shake on it',
            expand: true,
            icon: Icons.handshake_outlined,
            onTap: () => HLRepo.shakeOnIt(e.id),
          );
        }
        // Adding a wish is a screen of its own, with its own way back: no tabs.
        _post(
          _adding ? null : HLEventBar(on: _tab, onTab: go, dock: dock),
          // On a phone the event's tag stands in the logo's place and is the way back.
          phone
              ? Semantics(
                  button: true,
                  label: back,
                  child: InkWell(
                    onTap: onBack,
                    focusColor: c.fill.withValues(alpha: .2),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: HLTagChip(e.name, size: 15),
                    ),
                  ),
                )
              : null,
        );

        final (title, sub, subIcon) = switch (_tab) {
          0 => (
            "$pName's list",
            "Only you can see what's claimed.",
            Icons.visibility_off_outlined,
          ),
          1 => (
            'My list',
            '$pName can see this list.',
            Icons.visibility_outlined,
          ),
          2 => (
            'The rules',
            'You both agree before anything is added.',
            Icons.handshake_outlined,
          ),
          _ =>
            e.open
                ? (
                    'From $pName',
                    'Tap a gift to open it.',
                    Icons.redeem_rounded,
                  )
                : (
                    'Unwrap',
                    'Opens ${hlDay(e.openOn)}. Until then it stays wrapped.',
                    Icons.lock_outline_rounded,
                  ),
        };

        Widget? banner() {
          if (!e.paired) return HLInvitePanel(e, invites: _d.invites);
          if (e.locked || _tab == 2) return null;
          final iAgreed = e.agreed.contains(me);
          return _Card(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    iAgreed
                        ? 'Waiting for $pName to shake on the rules.'
                        : 'Shake on the rules to open the lists.',
                    style: hlSans(14.5, c.ink, height: 1.4),
                  ),
                ),
                if (!iAgreed) ...[
                  const SizedBox(width: 12),
                  HLButton('See the rules', small: true, onTap: () => go(2)),
                ],
              ],
            ),
          );
        }

        final body = _adding
            ? HLAddWish(
                e: e,
                partnerName: pName,
                draft: widget.draft,
                onDone: () => setState(() => _adding = false),
              )
            : switch (_tab) {
                0 => HLTheirs(
                  e: e,
                  wishes: _d.wishes,
                  mine: _d.mine,
                  history: _d.history,
                  partner: partner,
                  pName: pName,
                ),
                1 => HLMine(e: e, wishes: _d.wishes, pName: pName),
                2 => HLRulesTab(e: e),
                _ => HLUnwrapTab(
                  e: e,
                  forMe: _forMe,
                  mine: _d.mine,
                  ratings: _d.ratings,
                  pName: pName,
                  opened: widget.opened,
                ),
              };
        final b = _adding ? null : banner();

        return HLMeasure(
          max: 760,
          child: Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (phone)
                  Text(when, style: hlSans(13, c.ink2, weight: FontWeight.w600))
                else
                  HLEventTop(
                    name: e.name,
                    when: when,
                    back: back,
                    onBack: onBack,
                  ),
                if (!_adding) ...[
                  const SizedBox(height: 14),
                  Text(title, style: hlSerif(hlMobile(w) ? 34 : 44, c.ink)),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(subIcon, size: 15, color: c.ink2),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          sub,
                          style: hlSans(14, c.ink2, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                  if (b != null) ...[const SizedBox(height: 16), b],
                  const SizedBox(height: 10),
                ],
                body,
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Back, the event's tag on the left, and how long until it opens on the right.
class HLEventTop extends StatelessWidget {
  final String name, when, back;
  final VoidCallback onBack;
  const HLEventTop({
    super.key,
    required this.name,
    required this.when,
    required this.back,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Row(
      children: [
        Semantics(
          button: true,
          label: back,
          child: InkWell(
            onTap: onBack,
            customBorder: const CircleBorder(),
            focusColor: c.fill.withValues(alpha: .2),
            child: SizedBox(
              width: 40,
              height: 44,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Icon(Icons.arrow_back_rounded, size: 20, color: c.rk),
              ),
            ),
          ),
        ),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: HLTagChip(name, size: 13),
          ),
        ),
        const SizedBox(width: 12),
        Text(when, style: hlSans(13, c.ink2, weight: FontWeight.w600)),
      ],
    );
  }
}

/// The event's tabs, pinned to the floor, with the open tab's action above them.
class HLEventBar extends StatelessWidget {
  final int on;
  final ValueChanged<int> onTab;
  final Widget? dock;
  const HLEventBar({
    super.key,
    required this.on,
    required this.onTab,
    this.dock,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    Widget measure(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: child,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (dock != null)
          Container(
            padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
            decoration: BoxDecoration(
              color: c.paper,
              border: Border(top: BorderSide(color: c.rule)),
            ),
            child: measure(dock!),
          ),
        Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.paddingOf(context).bottom,
          ),
          // The page's own colour: Safari shows it in the strip below the tabs (see docPin), so the two meet unseen.
          decoration: BoxDecoration(
            color: c.paper,
            border: Border(top: BorderSide(color: c.rule)),
          ),
          child: measure(
            Row(
              children: [
                for (var i = 0; i < hlTabs.length; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == on,
                      label: hlTabs[i].$2,
                      child: InkWell(
                        onTap: () => onTab(i),
                        focusColor: c.fill.withValues(alpha: .2),
                        child: ExcludeSemantics(
                          child: SizedBox(
                            height: 60,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  hlTabs[i].$1,
                                  size: 22,
                                  color: i == on ? c.rk : c.ink2,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  hlTabs[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: hlSans(
                                    11.5,
                                    i == on ? c.rk : c.ink2,
                                    weight: i == on
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  final VoidCallback onBack;
  final String text;
  const _Message({required this.onBack, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return HLMeasure(
      max: 520,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            HLBack(onBack, label: 'All events'),
            Text(text, style: hlSans(17, c.ink2, height: 1.5)),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}

class HLInvitePanel extends StatefulWidget {
  final HLEvent e;

  /// What has been sent for this event.
  final Stream<List<HLInvitation>> invites;
  const HLInvitePanel(this.e, {super.key, required this.invites});

  @override
  State<HLInvitePanel> createState() => _HLInvitePanelState();
}

class _HLInvitePanelState extends State<HLInvitePanel> {
  final _email = TextEditingController();
  String? _error, _note;
  String? _copied;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  String _link(String token) =>
      'https://supremolabs.com/hushlist/invite/$token';

  Future<void> _copy(String text, String mark) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) setState(() => _copied = mark);
  }

  Future<void> _send() async {
    final to = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(to)) {
      setState(() {
        _error = 'Check that email address.';
        _note = null;
      });
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      final sent = await HLRepo.sendInvite(widget.e.id, to);
      if (!mounted) return;
      if (!sent.emailed) {
        await Clipboard.setData(ClipboardData(text: sent.link));
      }
      setState(() {
        _busy = false;
        _email.clear();
        _note = sent.emailed
            ? 'Invitation sent to $to.'
            : "Email isn't switched on yet, so the invitation link is copied. Send it to $to yourself.";
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is StateError
              ? e.message
              : "Couldn't send that. Check your connection and try again.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return _Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Invite your partner', style: hlSerif(22, c.ink)),
          const SizedBox(height: 6),
          Text(
            'They get a link to join.',
            style: hlSans(14.5, c.ink2, height: 1.45),
          ),
          const SizedBox(height: 16),
          HLField(
            'Their email',
            _email,
            keyboard: TextInputType.emailAddress,
            onSubmitted: (_) => _send(),
          ),
          if (_error != null) HLError(_error),
          if (_note != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                _note!,
                style: hlSans(13.5, c.rk, weight: FontWeight.w600, height: 1.4),
              ),
            ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: HLButton(
              'Send invite',
              small: true,
              busy: _busy,
              icon: Icons.send_rounded,
              onTap: _send,
            ),
          ),
          StreamBuilder<List<HLInvitation>>(
            stream: widget.invites,
            builder: (context, snap) {
              final sent = snap.data ?? const <HLInvitation>[];
              if (sent.isEmpty) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Column(
                  children: [
                    for (final i in sent)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        decoration: BoxDecoration(
                          border: Border(top: BorderSide(color: c.rule)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                i.to,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: hlSans(14, c.ink),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              switch (i.status) {
                                'accepted' => 'Accepted',
                                'declined' => 'Declined',
                                _ => 'Waiting',
                              },
                              style: hlSans(
                                13,
                                c.ink2,
                                weight: FontWeight.w600,
                              ),
                            ),
                            if (i.pending) ...[
                              _IconTap(
                                _copied == i.token
                                    ? Icons.check_rounded
                                    : Icons.link_rounded,
                                'Copy invitation link for ${i.to}',
                                () => _copy(_link(i.token), i.token),
                              ),
                              _IconTap(
                                Icons.close_rounded,
                                'Cancel invitation to ${i.to}',
                                () => HLRepo.cancelInvite(i.token),
                              ),
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 14),
          Divider(color: c.rule, height: 1),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Or share the code', style: hlSans(13.5, c.ink2)),
              SelectableText(
                widget.e.id,
                style: hlSans(
                  18,
                  c.ink,
                  weight: FontWeight.w800,
                  spacing: 3,
                  height: 1.1,
                ),
              ),
              HLButton(
                _copied == 'code' ? 'Copied' : 'Copy code',
                small: true,
                ghost: true,
                icon: _copied == 'code'
                    ? Icons.check_rounded
                    : Icons.copy_rounded,
                onTap: () => _copy(widget.e.id, 'code'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IconTap extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _IconTap(this.icon, this.label, this.onTap);

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        focusColor: c.fill.withValues(alpha: .2),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 18, color: c.ink2),
        ),
      ),
    );
  }
}

// ───────────────────────── their list ─────────────────────────

class _Thumb extends StatelessWidget {
  final String? image;
  final double size;
  const _Thumb(this.image, this.size);

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final img = image;
    // Samples on the marketing page draw their pictures: `art:mug`.
    if (img != null && img.startsWith('art:')) {
      return HLArt(Art.values.byName(img.substring(4)), size: size);
    }
    Widget fallback() => Container(
      width: size,
      height: size,
      color: c.tint2,
      child: Icon(Icons.card_giftcard_outlined, size: size * .45, color: c.rk),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * .2),
        child: SizedBox(
          width: size,
          height: size,
          child: img == null
              ? fallback()
              : Image.network(
                  img,
                  fit: BoxFit.cover,
                  webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                  errorBuilder: (_, _, _) => fallback(),
                  loadingBuilder: (_, child, p) =>
                      p == null ? child : fallback(),
                ),
        ),
      ),
    );
  }
}

/// One wish as a list row: picture, name, store and how badly, the price, and
/// a stamp when you have taken it. Tap for the rest.
class HLWishTile extends StatelessWidget {
  final HLWish w;
  final bool taken;
  final VoidCallback onTap;
  const HLWishTile({
    super.key,
    required this.w,
    required this.onTap,
    this.taken = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final meta = [
      if (w.store.isNotEmpty) w.store,
      priorityNames[w.priority.clamp(0, 2)],
    ].join(' · ');
    return Semantics(
      button: true,
      label:
          '${w.title}, ${hlMoney(w.price)}, $meta${taken ? ', you got it' : ''}',
      child: InkWell(
        onTap: onTap,
        focusColor: c.fill.withValues(alpha: .2),
        child: ExcludeSemantics(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.rule)),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _Thumb(w.image, 56),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            w.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: hlSans(
                              15,
                              c.ink,
                              weight: FontWeight.w600,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            meta,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: hlSans(13, c.ink2, height: 1.4),
                          ),
                          if (w.drop > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.trending_down_rounded,
                                    size: 14,
                                    color: c.rk,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      'Down ${hlMoney(w.drop)} since added',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: hlSans(
                                        13,
                                        c.rk,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      hlMoney(w.price),
                      style: hlSans(16, c.ink, weight: FontWeight.w700),
                    ),
                  ],
                ),
                if (taken)
                  const Positioned(right: 0, top: 30, child: HLStamp('Got it')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Everything about one wish, with what you can do to it.
Future<void> _openWish(
  BuildContext context,
  HLWish w, {
  required List<Widget> Function(BuildContext ctx) actions,
}) => showHLSheet<void>(context, (ctx) {
  final c = HLScope.of(ctx);
  return Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Thumb(w.image, 84),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(w.title, style: hlSerif(22, c.ink, height: 1.15)),
                const SizedBox(height: 6),
                Text(
                  [
                    if (w.store.isNotEmpty) w.store,
                    priorityNames[w.priority.clamp(0, 2)],
                    if (w.kind.isNotEmpty) w.kind,
                  ].join(' · '),
                  style: hlSans(13.5, c.ink2, height: 1.4),
                ),
                const SizedBox(height: 6),
                Text(
                  hlMoney(w.price),
                  style: hlSans(20, c.ink, weight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
      if (w.note.isNotEmpty) ...[
        const SizedBox(height: 14),
        Text('"${w.note}"', style: hlSans(15, c.ink, height: 1.45)),
      ],
      const SizedBox(height: 20),
      ...actions(ctx),
      if (w.url.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: HLButton(
            'View in store',
            ghost: true,
            expand: true,
            icon: Icons.open_in_new_rounded,
            onTap: () => launchUrl(
              Uri.parse(w.url),
              mode: LaunchMode.externalApplication,
            ),
          ),
        ),
    ],
  );
});

class HLTheirs extends StatelessWidget {
  final HLEvent e;
  final Stream<List<HLWish>> wishes;
  final Stream<List<HLClaim>> mine;
  final Future<List<ShelfEntry>> history;
  final String? partner;
  final String pName;
  const HLTheirs({
    super.key,
    required this.e,
    required this.wishes,
    required this.mine,
    required this.history,
    required this.partner,
    required this.pName,
  });

  Future<void> _surprise(BuildContext context) async {
    final title = TextEditingController();
    final price = TextEditingController();
    String? err;
    await showHLSheet<void>(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final c = HLScope.of(ctx);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Something not on the list', style: hlSerif(26, c.ink)),
              const SizedBox(height: 8),
              Text(
                "It counts as one of your ${e.gifts}. $pName won't see it until the day.",
                style: hlSans(14.5, c.ink2, height: 1.45),
              ),
              const SizedBox(height: 18),
              HLField('What is it', title),
              const SizedBox(height: 12),
              HLField(
                'What it costs',
                price,
                keyboard: const TextInputType.numberWithOptions(decimal: true),
              ),
              HLError(err),
              const SizedBox(height: 18),
              HLButton(
                'Add it',
                expand: true,
                onTap: () async {
                  final p = parsePrice(price.text);
                  if (title.text.trim().isEmpty || p == null) {
                    set(() => err = 'Add a name and a price.');
                    return;
                  }
                  await HLRepo.claimSurprise(
                    e.id,
                    partner!,
                    title.text.trim(),
                    p,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            ],
          );
        },
      ),
    );
    title.dispose();
    price.dispose();
  }

  /// The shelf remembers what you gave before: warn before giving it twice.
  Future<void> _take(BuildContext context, HLWish w) async {
    final past = await history.catchError((_) => <ShelfEntry>[]);
    if (!context.mounted) return;
    final key = giftKey(w.title);
    for (final s in past) {
      if (s.event.id == e.id) continue;
      for (final g in s.gave) {
        if (giftKey(g.title) == key) {
          final go = await hlConfirm(
            context,
            'You may have given this already',
            'You gave "${g.title}" in ${s.event.name}. Take it anyway?',
            'Take it',
          );
          if (!go || !context.mounted) return;
        }
      }
    }
    await HLRepo.claim(e.id, w);
    if (context.mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    if (!e.locked) {
      return const HLEmpty(
        icon: Icons.handshake_outlined,
        title: 'Not open yet',
        line: 'Opens once you both shake on the rules.',
      );
    }
    final me = HLMe.of(context);
    return StreamBuilder<List<HLWish>>(
      stream: wishes,
      builder: (context, ws) => StreamBuilder<List<HLClaim>>(
        stream: mine,
        builder: (context, cs) {
          if (ws.hasError || cs.hasError) {
            return Text(
              "Couldn't load the list. Check your connection.",
              style: hlSans(15, c.rk),
            );
          }
          if (!ws.hasData || !cs.hasData) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(40),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }
          final theirs = ws.data!.where((w) => w.owner != me).toList()
            ..sort(
              (a, b) => b.priority != a.priority
                  ? b.priority.compareTo(a.priority)
                  : b.createdAt.compareTo(a.createdAt),
            );
          final claims = cs.data!;
          final byWish = {
            for (final x in claims)
              if (x.wishId != null) x.wishId!: x,
          };
          final atCount = claims.length >= e.gifts;

          void open(HLWish w) => _openWish(
            context,
            w,
            actions: (ctx) {
              final claim = byWish[w.id];
              if (claim != null) {
                return [
                  Row(
                    children: [
                      const HLStamp('Got it'),
                      const Spacer(),
                      if (!e.open)
                        _TextAction('Undo', () {
                          HLRepo.unclaim(e.id, claim.id);
                          Navigator.pop(ctx);
                        }),
                    ],
                  ),
                ];
              }
              if (e.open) return const [];
              return [
                HLButton(
                  atCount ? 'You have taken ${e.gifts}' : "I'll get this",
                  expand: true,
                  icon: atCount ? null : Icons.check_rounded,
                  onTap: atCount ? null : () => _take(ctx, w),
                ),
              ];
            },
          );

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${claims.length} of ${e.gifts} gift${e.gifts == 1 ? '' : 's'} taken',
                style: hlSans(13, c.ink2, weight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              if (theirs.isEmpty)
                HLEmpty(
                  icon: Icons.card_giftcard_outlined,
                  title: 'Nothing yet',
                  line: "$pName hasn't added a wish.",
                ),
              for (final w in theirs)
                HLWishTile(
                  w: w,
                  taken: byWish.containsKey(w.id),
                  onTap: () => open(w),
                ),
              for (final x in claims.where((x) => x.surprise))
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: c.rule)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${x.title}  ·  ${hlMoney(x.price)}',
                          style: hlSans(14.5, c.ink),
                        ),
                      ),
                      const HLStamp('Got it'),
                      if (!e.open)
                        _TextAction('Undo', () => HLRepo.unclaim(e.id, x.id)),
                    ],
                  ),
                ),
              if (!e.open && partner != null) ...[
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: HLButton(
                    'Something not on the list',
                    ghost: true,
                    small: true,
                    icon: Icons.add_rounded,
                    onTap: atCount ? null : () => _surprise(context),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _TextAction extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _TextAction(this.text, this.onTap);

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      focusColor: c.fill.withValues(alpha: .2),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        child: Text(text, style: hlSans(13.5, c.rk, weight: FontWeight.w700)),
      ),
    );
  }
}

// ───────────────────────── my list ─────────────────────────

class HLMine extends StatelessWidget {
  final HLEvent e;
  final Stream<List<HLWish>> wishes;
  final String pName;
  const HLMine({
    super.key,
    required this.e,
    required this.wishes,
    required this.pName,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    if (!e.locked) {
      return const HLEmpty(
        icon: Icons.handshake_outlined,
        title: 'Not open yet',
        line: 'Opens once you both shake on the rules.',
      );
    }
    final me = HLMe.of(context);
    return StreamBuilder<List<HLWish>>(
      stream: wishes,
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(
            "Couldn't load your list. Check your connection.",
            style: hlSans(15, c.rk),
          );
        }
        if (!snap.hasData) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(40),
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          );
        }
        final mine = snap.data!.where((w) => w.owner == me).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
        if (mine.isEmpty) {
          return const HLEmpty(
            icon: Icons.link_rounded,
            title: 'Your list is empty',
            line: 'Tap Add and paste any store link.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final w in mine)
              HLWishTile(
                w: w,
                onTap: () => _openWish(
                  context,
                  w,
                  actions: (ctx) => [
                    HLButton(
                      'Remove from my list',
                      ghost: true,
                      expand: true,
                      icon: Icons.delete_outline_rounded,
                      onTap: () async {
                        if (await hlConfirm(
                          ctx,
                          'Remove this wish?',
                          'If $pName already took it, they still see it as taken.',
                          'Remove',
                        )) {
                          await HLRepo.deleteWish(e.id, w.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      },
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class HLAddWish extends StatefulWidget {
  final HLEvent e;
  final String partnerName;

  /// Filled in already, as if its link had just been read (the marketing page's sample).
  final HLWish? draft;

  /// Leaves the page, after adding or on Back.
  final VoidCallback onDone;
  const HLAddWish({
    super.key,
    required this.e,
    required this.partnerName,
    required this.onDone,
    this.draft,
  });

  @override
  State<HLAddWish> createState() => _HLAddWishState();
}

class _HLAddWishState extends State<HLAddWish> {
  late final _d = widget.draft;
  late final _url = TextEditingController(text: _d?.url);
  late final _title = TextEditingController(text: _d?.title);
  late final _price = TextEditingController(text: _d?.price.toStringAsFixed(2));
  late final _store = TextEditingController(text: _d?.store);
  late final _note = TextEditingController(text: _d?.note);
  late String? _image = _d?.image;
  late String? _read = _d == null ? null : 'picture, name, price';
  String? _error;
  late int _priority = _d?.priority ?? 1;
  late final String _kind = _d?.kind ?? '';
  bool _reading = false, _busy = false;
  Timer? _wait;
  String _readFor = '';

  @override
  void dispose() {
    _wait?.cancel();
    for (final t in [_url, _title, _price, _store, _note]) {
      t.dispose();
    }
    super.dispose();
  }

  /// A pasted (or typed) link is read on its own once it looks like one.
  void _linkChanged(String v) {
    _wait?.cancel();
    final u = v.trim();
    if (u == _readFor ||
        !RegExp(r'^(https?://)?[\w-]+(\.[\w-]+)+(/\S*)?$').hasMatch(u)) {
      return;
    }
    _wait = Timer(const Duration(milliseconds: 450), _readIt);
  }

  Future<void> _readIt() async {
    _wait?.cancel();
    final u = _url.text.trim();
    if (u.isEmpty || _reading) return;
    _readFor = u;
    setState(() {
      _reading = true;
      _read = null;
      _error = null;
    });
    try {
      final i = await HLRepo.readLink(u);
      if (!mounted) return;
      setState(() {
        if (i.title != null) _title.text = i.title!;
        if (i.price != null) _price.text = i.price!.toStringAsFixed(2);
        if (i.store != null) _store.text = i.store!;
        _image = i.image;
        _read = [
          if (i.image != null) 'picture',
          if (i.title != null) 'name',
          if (i.price != null) 'price',
        ].join(', ');
        if (_read!.isEmpty) _read = null;
        if (i.fromLink) {
          _error = i.title == null
              ? "That store wouldn't let us read the page. Type in the name and price."
              : "That store wouldn't let us read the page, so we took the name from the link. Add the price.";
        } else if (i.price == null) {
          _error = "Couldn't find the price on that page. Type it in.";
        } else if (i.title == null) {
          _error = "Couldn't find the name. Type it in.";
        }
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is StateError
              ? e.message
              : "Couldn't read that page. Type it in instead.",
        );
      }
    }
    if (mounted) setState(() => _reading = false);
  }

  Future<void> _add() async {
    final p = parsePrice(_price.text);
    if (_title.text.trim().isEmpty || p == null) {
      setState(() => _error = 'A wish needs a name and a price.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      var url = _url.text.trim();
      if (url.isNotEmpty &&
          !RegExp(r'^https?://', caseSensitive: false).hasMatch(url)) {
        url = 'https://$url';
      }
      await HLRepo.addWish(
        widget.e.id,
        url: url,
        title: _title.text.trim(),
        store: _store.text.trim(),
        price: p,
        image: _image,
        priority: _priority,
        note: _note.text.trim(),
        kind: _kind,
      );
      if (mounted) widget.onDone();
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = "Couldn't add it. Check your connection and try again.";
        });
      }
    }
  }

  /// The wish as the other person will see it, filled in as you type or as the link is read.
  Widget _preview(HLColors c) {
    final p = parsePrice(_price.text);
    final title = _title.text.trim();
    final store = _store.text.trim();
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: c.rule),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Thumb(_image, 72),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? 'Your wish shows up here' : title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: hlSans(
                    15,
                    title.isEmpty ? c.ink2 : c.ink,
                    weight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    if (p != null) '\$${p.toStringAsFixed(2)}',
                    if (store.isNotEmpty) store,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: hlSans(13.5, c.ink2),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        Text('Add a wish', style: hlSerif(34, c.ink)),
        const SizedBox(height: 18),
        HLField(
          'Product link',
          _url,
          hint: 'Paste any store link',
          keyboard: TextInputType.url,
          onSubmitted: (_) => _readIt(),
          onChanged: _linkChanged,
          suffix: _reading
              ? const Padding(
                  padding: EdgeInsets.all(14),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              : IconButton(
                  tooltip: 'Read the page',
                  icon: Icon(Icons.arrow_forward_rounded, color: c.rk),
                  onPressed: _readIt,
                ),
        ),
        if (_read != null)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 15, color: c.rk),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Read the $_read. Fix anything that is off.',
                    style: hlSans(13.5, c.rk, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 16),
        _preview(c),
        const SizedBox(height: 16),
        HLField('Name', _title, onChanged: (_) => setState(() {})),
        const SizedBox(height: 12),
        HLField(
          'Price',
          _price,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        HLField('Store', _store, onChanged: (_) => setState(() {})),
        const HLLabel('How badly'),
        HLSegmented(
          labels: priorityNames,
          on: _priority,
          onChanged: (i) => setState(() => _priority = i),
        ),
        const SizedBox(height: 16),
        HLField(
          'Note for ${widget.partnerName} (size, colour)',
          _note,
          maxLines: 2,
        ),
        HLError(_error),
        const SizedBox(height: 18),
        HLButton(
          'Add to my list',
          expand: true,
          busy: _busy,
          icon: Icons.add_rounded,
          onTap: _add,
        ),
      ],
    );
  }
}

// ───────────────────────── rules ─────────────────────────

class HLRulesTab extends StatelessWidget {
  final HLEvent e;
  const HLRulesTab({super.key, required this.e});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    Widget row(String l, String v) => Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: c.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text(l, style: hlSans(14, c.ink2))),
          Expanded(
            child: Text(
              v,
              style: hlSans(15, c.ink, weight: FontWeight.w600, height: 1.4),
            ),
          ),
        ],
      ),
    );
    final me = HLMe.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row('Gift limit', 'Up to ${e.gifts} each'),
        row('Each asks for', e.asks.isEmpty ? 'Anything' : e.asks.join(', ')),
        row('Buy by', hlDay(e.buyBy)),
        row('Opens on', hlDay(e.openOn)),
        row('Claims', 'Hidden from the person they are for until the day'),
        const SizedBox(height: 18),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final m in e.members)
              HLChip(
                '${m == me ? 'You' : e.nameOf(m)}${e.agreed.contains(m) ? ' shook on it' : ' not yet'}',
                size: 13,
                on: e.agreed.contains(m),
                icon: e.agreed.contains(m) ? Icons.check_rounded : null,
              ),
          ],
        ),
      ],
    );
  }
}

// ───────────────────────── unwrap ─────────────────────────

class HLUnwrapTab extends StatefulWidget {
  final HLEvent e;
  final Stream<List<HLClaim>>? forMe;
  final Stream<List<HLClaim>> mine;
  final Stream<Map<String, Landing>> ratings;
  final String pName;
  const HLUnwrapTab({
    super.key,
    required this.e,
    required this.forMe,
    required this.mine,
    required this.ratings,
    required this.pName,
    this.opened = const {},
  });

  /// Gifts already unwrapped when the tab opens.
  final Set<String> opened;

  @override
  State<HLUnwrapTab> createState() => _HLUnwrapTabState();
}

class _HLUnwrapTabState extends State<HLUnwrapTab> {
  late final _opened = {...widget.opened};

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final e = widget.e;
    final papers = [c.kraft, const Color(0xFF2A2420), c.tint2];

    Widget grid(int n, Widget Function(int) cell) => LayoutBuilder(
      builder: (context, k) {
        final cols = k.maxWidth >= 640 ? 4 : (k.maxWidth >= 420 ? 3 : 2);
        const gap = 12.0;
        final size = (k.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < n; i++) SizedBox(width: size, child: cell(i)),
          ],
        );
      },
    );

    if (!e.open) {
      // One parcel for each gift the other person has taken: the count is shared, what is in them is not.
      final n = (e.bought[e.partnerOf(HLMe.of(context))] ?? 0).clamp(
        0,
        e.gifts,
      );
      if (n == 0) {
        return const HLEmpty(
          icon: Icons.redeem_rounded,
          title: 'Nothing wrapped yet',
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$n wrapped for you',
            style: hlSans(13, c.ink2, weight: FontWeight.w600),
          ),
          const SizedBox(height: 14),
          grid(n, (i) => HLParcel(paper: papers[i % 3], ribbon: c.fill)),
        ],
      );
    }
    return StreamBuilder<List<HLClaim>>(
      stream: widget.forMe,
      builder: (context, fm) => StreamBuilder<Map<String, Landing>>(
        stream: widget.ratings,
        builder: (context, rs) => StreamBuilder<List<HLClaim>>(
          stream: widget.mine,
          builder: (context, mine) {
            if (fm.hasError || rs.hasError) {
              return Text(
                "Couldn't open the gifts. Check your connection.",
                style: hlSans(15, c.rk),
              );
            }
            if (!fm.hasData || !rs.hasData) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final gifts = fm.data!;
            final rated = rs.data!;
            final gave = mine.data ?? const <HLClaim>[];
            Widget opened(HLClaim g) => Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: c.rule),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AspectRatio(
                    aspectRatio: 1.4,
                    child: LayoutBuilder(
                      builder: (_, k) => _Thumb(g.image, k.maxHeight),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    g.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: hlSans(
                      13.5,
                      c.ink,
                      weight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  Text(
                    'From ${widget.pName} · ${hlMoney(g.price)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: hlSans(12, c.ink2),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final l in Landing.values)
                        HLChip(
                          l.label,
                          size: 12,
                          on: rated[g.id] == l,
                          onTap: () => HLRepo.rate(e.id, g, l),
                        ),
                    ],
                  ),
                ],
              ),
            );
            if (gifts.isEmpty && gave.isEmpty) {
              return const HLEmpty(
                icon: Icons.redeem_rounded,
                title: 'Nothing this time',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${gifts.length} gift${gifts.length == 1 ? '' : 's'}',
                  style: hlSans(13, c.ink2, weight: FontWeight.w600),
                ),
                const SizedBox(height: 14),
                grid(gifts.length, (i) {
                  final g = gifts[i];
                  if (_opened.contains(g.id)) return opened(g);
                  return Semantics(
                    button: true,
                    label: 'Open gift ${i + 1}',
                    child: InkWell(
                      onTap: () => setState(() => _opened.add(g.id)),
                      borderRadius: BorderRadius.circular(14),
                      focusColor: c.fill.withValues(alpha: .3),
                      child: HLParcel(paper: papers[i % 3], ribbon: c.fill),
                    ),
                  );
                }),
                if (gave.isNotEmpty) ...[
                  const HLLabel('What you gave'),
                  for (final g in gave)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: g.title,
                              style: hlSans(15, c.ink, height: 1.4),
                            ),
                            TextSpan(
                              text: rated[g.id] == null
                                  ? '  ·  not rated yet'
                                  : '  ·  ${rated[g.id]!.label}',
                              style: hlSans(14, c.ink2),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
