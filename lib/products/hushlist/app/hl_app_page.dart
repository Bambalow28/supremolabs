// /hushlist/app — the working app, in the browser. One screen at a time:
// sign in, your events, make or join one, then the event itself.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../doc/hl_doc.dart';
import '../hl_chrome.dart';
import '../hl_parts.dart';
import '../hl_theme.dart';
import 'hl_event_view.dart';
import 'hl_forms.dart';
import 'hl_models.dart';
import 'hl_options.dart';
import 'hl_repo.dart';

class HushlistAppPage extends StatelessWidget {
  const HushlistAppPage({super.key});

  @override
  Widget build(BuildContext context) => const HLScope(child: _Root());
}

class _Root extends StatelessWidget {
  const _Root();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    Widget frame(Widget body, {Widget? trailing}) =>
        HLFrame(body: body, trailing: trailing);
    return HLDocPage(color: c.paper, child: _content(frame));
  }

  Widget _content(Widget Function(Widget body, {Widget? trailing}) frame) {
    if (!hushlistConfigured) return frame(const _Centered(_NotConnected()));
    return FutureBuilder<void>(
      future: HLRepo.ready,
      builder: (context, ready) {
        if (ready.connectionState != ConnectionState.done) {
          return frame(const _Centered(_Loading()));
        }
        return StreamBuilder<User?>(
          stream: HLRepo.auth.authStateChanges(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return frame(const _Centered(_Loading()));
            }
            final user = snap.data;
            return frame(
              user == null
                  ? const _Centered(HLAuth())
                  : _Signed(key: ValueKey(user.uid)),
              trailing: user == null
                  ? null
                  : HLButton(
                      'Sign out',
                      ghost: true,
                      small: true,
                      onTap: HLRepo.auth.signOut,
                    ),
            );
          },
        );
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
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

class _NotConnected extends StatelessWidget {
  const _NotConnected();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return HLMeasure(
      max: 560,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('The app opens soon.', style: hlSerif(44, c.ink)),
            const SizedBox(height: 18),
            Text(
              "The page is ready, but sign-in isn't switched on yet. Come back shortly, or read how it works.",
              style: hlSans(17, c.ink2, height: 1.5),
            ),
            const SizedBox(height: 28),
            HLButton('How it works', onTap: () => context.go('/hushlist')),
          ],
        ),
      ),
    );
  }
}

String _authMessage(Object e) {
  if (e is FirebaseAuthException) {
    return switch (e.code) {
      'invalid-email' => "That doesn't look like an email address.",
      'user-not-found' ||
      'wrong-password' ||
      'invalid-credential' => 'That email and password do not match.',
      'email-already-in-use' =>
        'There is already an account for that email. Sign in instead.',
      'weak-password' => 'Use at least 6 characters for the password.',
      'too-many-requests' => 'Too many tries. Wait a minute and try again.',
      'network-request-failed' =>
        'No connection. Check your internet and try again.',
      _ => 'Something went wrong. Try again.',
    };
  }
  return 'Something went wrong. Try again.';
}

/// Public so layout tests can pump it without Firebase.
class HLAuth extends StatefulWidget {
  const HLAuth({super.key});

  @override
  State<HLAuth> createState() => _HLAuthState();
}

class _HLAuthState extends State<HLAuth> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _create = false, _busy = false;
  String? _error, _note;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    if (_create && _name.text.trim().isEmpty) {
      setState(() => _error = 'Tell us what to call you.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _note = null;
    });
    try {
      final a = HLRepo.auth;
      if (_create) {
        try {
          final cred = await a.createUserWithEmailAndPassword(
            email: _email.text.trim(),
            password: _pass.text,
          );
          await cred.user?.updateDisplayName(_name.text.trim());
          await cred.user?.reload();
        } on FirebaseAuthException catch (e) {
          // Already has an account (someone coming back who picked "Make an account"): the right password just signs them in.
          if (e.code != 'email-already-in-use') rethrow;
          await a.signInWithEmailAndPassword(
            email: _email.text.trim(),
            password: _pass.text,
          );
        }
      } else {
        await a.signInWithEmailAndPassword(
          email: _email.text.trim(),
          password: _pass.text,
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = _authMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    if (_email.text.trim().isEmpty) {
      setState(() => _error = 'Type your email first, then tap this again.');
      return;
    }
    try {
      await HLRepo.auth.sendPasswordResetEmail(email: _email.text.trim());
      if (mounted) {
        setState(
          () => _note =
              'If that email has an account, a reset link is on its way.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => _error = _authMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final size = MediaQuery.sizeOf(context);
    // A phone fits the whole form in its window: no tail under it, and less air on a small or zoomed one.
    final phone = hlMobile(size.width);
    final short = phone && size.height < 620;
    return HLMeasure(
      max: 520,
      child: Padding(
        padding: EdgeInsets.only(top: short ? 8 : 32, bottom: phone ? 8 : 72),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _create ? 'Make an account.' : 'Welcome back.',
                style: hlSerif(size.width < 360 ? 36 : 44, c.ink),
              ),
              const SizedBox(height: 12),
              Text(
                _create
                    ? 'It takes a name, an email and a password.'
                    : 'Sign in to see your lists.',
                style: hlSans(16, c.ink2),
              ),
              SizedBox(height: short ? 16 : 26),
              if (_create) ...[
                HLField(
                  'Your name',
                  _name,
                  autofill: const [AutofillHints.givenName],
                  action: TextInputAction.next,
                ),
                const SizedBox(height: 14),
              ],
              HLField(
                'Email',
                _email,
                keyboard: TextInputType.emailAddress,
                autofill: const [AutofillHints.email],
                action: TextInputAction.next,
              ),
              const SizedBox(height: 14),
              HLField(
                'Password',
                _pass,
                obscure: true,
                autofill: [
                  _create ? AutofillHints.newPassword : AutofillHints.password,
                ],
                onSubmitted: (_) => _submit(),
              ),
              HLError(_error),
              if (_note != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_note!, style: hlSans(13.5, c.ink2, height: 1.4)),
                ),
              const SizedBox(height: 22),
              HLButton(
                _create ? 'Create account' : 'Sign in',
                expand: true,
                busy: _busy,
                onTap: _submit,
              ),
              const SizedBox(height: 10),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  _Link(
                    _create ? 'I already have an account' : 'Make an account',
                    () => setState(() {
                      _create = !_create;
                      _error = null;
                      _note = null;
                    }),
                  ),
                  if (!_create) _Link('Forgot password', _reset),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  const _Link(this.text, this.onTap);

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      focusColor: c.fill.withValues(alpha: .2),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        child: Text(text, style: hlSans(14, c.rk, weight: FontWeight.w700)),
      ),
    );
  }
}

// ───────────────────────── signed in ─────────────────────────

enum _View { home, create, join }

class _Signed extends StatefulWidget {
  const _Signed({super.key});

  @override
  State<_Signed> createState() => _SignedState();
}

class _SignedState extends State<_Signed> {
  _View _view = _View.home;
  String? _eventId;

  void _open(String id) => setState(() {
    _eventId = id;
    _view = _View.home;
  });

  @override
  Widget build(BuildContext context) {
    if (_eventId != null) {
      return HLEventView(
        key: ValueKey(_eventId),
        eventId: _eventId!,
        onBack: () {
          HLScope.state(context).setRibbon(Ribbon.holly);
          setState(() => _eventId = null);
        },
      );
    }
    return switch (_view) {
      _View.home => _Home(
        onNew: () => setState(() => _view = _View.create),
        onJoin: () => setState(() => _view = _View.join),
        onOpen: _open,
      ),
      _View.create => HLCreate(
        onBack: () => setState(() => _view = _View.home),
        onDone: _open,
      ),
      _View.join => HLJoin(
        onBack: () => setState(() => _view = _View.home),
        onDone: _open,
      ),
    };
  }
}

class HLBack extends StatelessWidget {
  final VoidCallback onTap;
  final String label;
  const HLBack(this.onTap, {super.key, this.label = 'Back'});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        focusColor: c.fill.withValues(alpha: .2),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.arrow_back_rounded, size: 18, color: c.rk),
              const SizedBox(width: 6),
              Text(label, style: hlSans(14, c.rk, weight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Home extends StatefulWidget {
  final VoidCallback onNew, onJoin;
  final ValueChanged<String> onOpen;
  const _Home({
    required this.onNew,
    required this.onJoin,
    required this.onOpen,
  });

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final w = MediaQuery.sizeOf(context).width;
    return HLMeasure(
      max: 760,
      child: Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              _tab == 0 ? 'Your events' : 'The shelf',
              style: hlSerif(hlMobile(w) ? 38 : 52, c.ink),
            ),
            const SizedBox(height: 20),
            HLSegmented(
              labels: const ['Events', 'Shelf'],
              on: _tab,
              onChanged: (i) => setState(() => _tab = i),
            ),
            const SizedBox(height: 24),
            if (_tab == 0)
              _Events(
                onNew: widget.onNew,
                onJoin: widget.onJoin,
                onOpen: widget.onOpen,
              )
            else
              const _Shelf(),
          ],
        ),
      ),
    );
  }
}

class _Events extends StatelessWidget {
  final VoidCallback onNew, onJoin;
  final ValueChanged<String> onOpen;
  const _Events({
    required this.onNew,
    required this.onJoin,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return StreamBuilder<List<HLEvent>>(
      stream: HLRepo.myEvents(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(
            "Couldn't load your events. Check your connection.",
            style: hlSans(15, c.rk),
          );
        }
        if (!snap.hasData) return const _Loading();
        final events = snap.data!;
        final actions = Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: WrapAlignment.center,
          children: [
            HLButton('New event', icon: Icons.add_rounded, onTap: onNew),
            HLButton('Join with a code', ghost: true, onTap: onJoin),
          ],
        );
        if (events.isEmpty) {
          return HLEmpty(
            icon: Icons.card_giftcard_outlined,
            title: 'No events yet',
            line: 'Start one, or join with a code.',
            action: actions,
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final e in events) _EventCard(e, () => onOpen(e.id)),
            const SizedBox(height: 16),
            Align(alignment: Alignment.centerLeft, child: actions),
          ],
        );
      },
    );
  }
}

String _day(DateTime d) {
  const m = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${m[d.month - 1]} ${d.day}';
}

String hlDay(DateTime d) => _day(d);

class _EventCard extends StatelessWidget {
  final HLEvent e;
  final VoidCallback onTap;
  const _EventCard(this.e, this.onTap);

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final partner = e.partnerOf(HLRepo.uid);
    final sub = !e.paired
        ? 'Waiting for someone to join · code ${e.id}'
        : 'With ${e.nameOf(partner)} · ${e.open ? 'Opened ${_day(e.openOn)}' : 'Opens ${_day(e.openOn)}'}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        label: '${e.name}. $sub',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          focusColor: c.fill.withValues(alpha: .2),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.rule),
            ),
            child: Row(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: HLColors(c.dark, e.ribbon).fill,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        e.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: hlSerif(22, c.ink),
                      ),
                      const SizedBox(height: 4),
                      Text(sub, style: hlSans(13.5, c.ink2, height: 1.4)),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: c.ink2),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ───────────────────────── shelf ─────────────────────────

class _Shelf extends StatelessWidget {
  const _Shelf();

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return FutureBuilder<List<ShelfEntry>>(
      future: HLRepo.shelf(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Text(
            "Couldn't load the shelf. Check your connection.",
            style: hlSans(15, c.rk),
          );
        }
        if (!snap.hasData) return const _Loading();
        final rows = snap.data!.where((s) => s.gave.isNotEmpty).toList();
        if (rows.isEmpty) {
          return const HLEmpty(
            icon: Icons.menu_book_outlined,
            title: 'The shelf is empty',
            line: 'What you give lands here after the day.',
          );
        }
        return Column(
          children: [
            for (final s in rows)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.rule)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.event.name, style: hlSerif(20, c.ink)),
                    const SizedBox(height: 6),
                    for (final g in s.gave)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: g.title,
                                style: hlSans(15, c.ink, height: 1.4),
                              ),
                              TextSpan(
                                text: s.landed[g.id] == null
                                    ? ''
                                    : '  ·  ${s.landed[g.id]!.label}',
                                style: hlSans(14, c.ink2),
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
      },
    );
  }
}

// ───────────────────────── create ─────────────────────────

class HLCreate extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<String> onDone;
  const HLCreate({super.key, required this.onBack, required this.onDone});

  @override
  State<HLCreate> createState() => _HLCreateState();
}

class _HLCreateState extends State<HLCreate> {
  OccasionPreset _occ = occasionPresets.first;
  late final _name = TextEditingController(
    text: '${_occ.name} ${DateTime.now().year}',
  );
  late int _gifts = _occ.gifts;
  late Set<String> _asks = {..._occ.asks};
  late DateTime _open = _nextChristmas();
  late DateTime _buyBy = _open.subtract(const Duration(days: 5));
  bool _busy = false;
  String? _error;

  static DateTime _nextChristmas() {
    final n = DateTime.now();
    final y = DateTime(n.year, 12, 25, 8).isAfter(n) ? n.year : n.year + 1;
    return DateTime(y, 12, 25, 8);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _pick(OccasionPreset o) {
    setState(() {
      _occ = o;
      _name.text = '${o.name} ${DateTime.now().year}';
      _gifts = o.gifts;
      _asks = {...o.asks};
    });
    HLScope.state(context).setRibbon(o.ribbon);
  }

  Future<DateTime?> _date(DateTime initial, DateTime first) => showDatePicker(
    context: context,
    initialDate: initial.isBefore(first) ? first : initial,
    firstDate: first,
    lastDate: DateTime.now().add(const Duration(days: 800)),
    builder: (ctx, child) => Theme(data: Theme.of(context), child: child!),
  );

  Future<void> _go() async {
    if (_name.text.trim().isEmpty) {
      setState(() => _error = 'Give the event a name.');
      return;
    }
    if (_buyBy.isAfter(_open)) {
      setState(() => _error = 'Buy-by has to come before the opening day.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await HLRepo.createEvent(
        name: _name.text.trim(),
        occasion: _occ,
        // No spending limit any more; the rules still want a number, so the preset rides along unused.
        cap: _occ.cap,
        gifts: _gifts,
        asks: _asks.toList(),
        openOn: _open,
        buyBy: _buyBy,
        hidden: true,
      );
      widget.onDone(id);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error =
              "Couldn't create the event. Check your connection and try again.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    Widget dateRow(
      String label,
      DateTime d,
      ValueChanged<DateTime> set,
      DateTime first,
    ) => Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: hlSans(15, c.ink))),
          HLButton(
            hlDay(d),
            ghost: true,
            small: true,
            icon: Icons.calendar_today_outlined,
            onTap: () async {
              final p = await _date(d, first);
              if (p != null) set(DateTime(p.year, p.month, p.day, 8));
            },
          ),
        ],
      ),
    );
    return HLMeasure(
      max: 640,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HLBack(widget.onBack),
            Text('New event', style: hlSerif(44, c.ink)),
            const HLLabel('The occasion'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in occasionPresets)
                  HLChip(
                    o.name,
                    size: 14,
                    on: o == _occ,
                    onTap: () => _pick(o),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            HLField('Name it', _name),
            const HLLabel('The rules'),
            HLStepper(
              label: 'Gifts each',
              value: _gifts,
              max: 20,
              onChanged: (v) => setState(() => _gifts = v),
            ),
            dateRow(
              'Buy by',
              _buyBy,
              (d) => setState(() => _buyBy = d),
              DateTime.now(),
            ),
            dateRow(
              'Opening day',
              _open,
              (d) => setState(() => _open = d),
              DateTime.now(),
            ),
            const HLLabel('Each person asks for'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in _occ.asks)
                  HLChip(
                    a,
                    size: 14,
                    on: _asks.contains(a),
                    onTap: () => setState(
                      () => _asks.contains(a) ? _asks.remove(a) : _asks.add(a),
                    ),
                  ),
              ],
            ),
            const HLLabel('Claims are'),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: c.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.visibility_off_outlined, size: 18, color: c.rk),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Hidden from the person they are for, until the opening day. That is the point of Hushlist, so it is always on.',
                      style: hlSans(14, c.ink, height: 1.45),
                    ),
                  ),
                ],
              ),
            ),
            HLError(_error),
            const SizedBox(height: 26),
            HLButton(
              'Create and get the code',
              expand: true,
              busy: _busy,
              icon: Icons.arrow_forward_rounded,
              onTap: _go,
            ),
          ],
        ),
      ),
    );
  }
}

// ───────────────────────── join ─────────────────────────

class HLJoin extends StatefulWidget {
  final VoidCallback onBack;
  final ValueChanged<String> onDone;
  const HLJoin({super.key, required this.onBack, required this.onDone});

  @override
  State<HLJoin> createState() => _HLJoinState();
}

class _HLJoinState extends State<HLJoin> {
  final _code = TextEditingController();
  HLEvent? _found;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _look() async {
    final code = _code.text.trim().toUpperCase().replaceAll(
      RegExp(r'[^A-Z0-9]'),
      '',
    );
    if (code.length != 8) {
      setState(() => _error = 'Codes are 8 letters and numbers.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _found = null;
    });
    try {
      final e = await HLRepo.peek(code);
      if (!mounted) return;
      if (e == null) {
        setState(
          () => _error = 'No event with that code. Check it with your partner.',
        );
      } else if (e.members.contains(HLRepo.uid)) {
        widget.onDone(e.id);
        return;
      } else if (e.members.length >= 2) {
        setState(() => _error = 'That event already has two people.');
      } else {
        setState(() => _found = e);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = "Couldn't look that up. Check your connection.",
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _join() async {
    setState(() => _busy = true);
    try {
      await HLRepo.join(_found!);
      widget.onDone(_found!.id);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = "Couldn't join. Try again.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    final e = _found;
    return HLMeasure(
      max: 520,
      child: Padding(
        padding: const EdgeInsets.only(top: 8, bottom: 72),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            HLBack(widget.onBack),
            Text('Join with a code', style: hlSerif(44, c.ink)),
            const SizedBox(height: 12),
            Text(
              'Your partner has it. It is 8 letters and numbers.',
              style: hlSans(16, c.ink2),
            ),
            const SizedBox(height: 24),
            HLField(
              'Code',
              _code,
              hint: 'ABCD2345',
              onSubmitted: (_) => _look(),
              action: TextInputAction.go,
            ),
            HLError(_error),
            const SizedBox(height: 18),
            if (e == null)
              HLButton('Look it up', expand: true, busy: _busy, onTap: _look)
            else ...[
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: c.rule),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(e.name, style: hlSerif(24, c.ink)),
                    const SizedBox(height: 6),
                    Text(
                      '${e.nameOf(e.owner)} set it up. Up to ${e.gifts} gift${e.gifts == 1 ? '' : 's'} each, '
                      'buy by ${_day(e.buyBy)}, opens ${_day(e.openOn)}.',
                      style: hlSans(14.5, c.ink2, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              HLButton(
                'Join ${e.nameOf(e.owner)}',
                expand: true,
                busy: _busy,
                onTap: _join,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A screen that sits in the middle of what the browser's bars leave visible, rather than hugging the top.
class _Centered extends StatelessWidget {
  final Widget child;
  const _Centered(this.child);

  @override
  Widget build(BuildContext context) {
    // Less the nav above it and the studio's mark below (HLFooter: 40 + 12 + 24), so the page fits the window and does
    // not scroll.
    final h = (HLViewport.of(context) - 80 - 76).clamp(0.0, double.infinity);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: h),
      child: Center(child: child),
    );
  }
}
