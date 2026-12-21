// /hushlist/invite/<token> — the page an invitation email links to. It says who
// is asking, asks you to log in or sign up, then lets you accept or decline.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../doc/hl_doc.dart';
import '../hl_chrome.dart';
import '../hl_parts.dart';
import '../hl_theme.dart';
import 'hl_app_page.dart';
import 'hl_forms.dart';
import 'hl_models.dart';
import 'hl_options.dart';
import 'hl_repo.dart';

class HushlistInvitePage extends StatelessWidget {
  final String token;
  const HushlistInvitePage(this.token, {super.key});

  @override
  Widget build(BuildContext context) => HLScope(child: _InviteRoot(token));
}

class _InviteRoot extends StatelessWidget {
  final String token;
  const _InviteRoot(this.token);

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    Widget body;
    if (!hushlistConfigured) {
      body = const _Msg('Invitations open soon.', 'Come back shortly.');
    } else {
      body = FutureBuilder<void>(
        future: HLRepo.ready,
        builder: (context, ready) {
          if (ready.connectionState != ConnectionState.done) {
            return const _Spin();
          }
          return StreamBuilder<User?>(
            stream: HLRepo.auth.authStateChanges(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const _Spin();
              }
              return InviteView(token, signedIn: snap.data != null);
            },
          );
        },
      );
    }
    return HLDocPage(
      color: c.paper,
      child: HLFrame(body: body),
    );
  }
}

class _Spin extends StatelessWidget {
  const _Spin();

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

class _Msg extends StatelessWidget {
  final String title, body;
  final Widget? action;
  const _Msg(this.title, this.body, {this.action});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return HLMeasure(
      max: 560,
      child: Padding(
        padding: const EdgeInsets.only(top: 48),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: hlSerif(40, c.ink)),
            const SizedBox(height: 14),
            Text(body, style: hlSans(16.5, c.ink2, height: 1.5)),
            if (action != null) ...[const SizedBox(height: 26), action!],
          ],
        ),
      ),
    );
  }
}

/// Public so layout tests can pump it with a ready invitation.
class InviteView extends StatefulWidget {
  final String token;
  final bool signedIn;
  final HLInvitation? preset;
  const InviteView(
    this.token, {
    super.key,
    required this.signedIn,
    this.preset,
  });

  @override
  State<InviteView> createState() => _InviteViewState();
}

class _InviteViewState extends State<InviteView> {
  late Future<HLInvitation?> _invite = widget.preset != null
      ? Future.value(widget.preset)
      : _load();

  // A dead connection leaves Firestore waiting for good: give up and offer another go.
  Future<HLInvitation?> _load() =>
      HLRepo.invite(widget.token).timeout(const Duration(seconds: 12));
  bool _busy = false;
  String? _error;

  Future<void> _answer(HLInvitation i, bool accept) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await HLRepo.respond(i, accept: accept);
      if (mounted) context.go('/hushlist/app');
    } catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e is StateError
              ? e.message
              : "Couldn't save your answer. Try again.";
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return FutureBuilder<HLInvitation?>(
      future: _invite,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const _Spin();
        }
        if (snap.hasError) {
          return _Msg(
            "Couldn't load this invitation.",
            'Check your connection and try again.',
            action: HLButton(
              'Try again',
              onTap: () => setState(() {
                _invite = _load();
              }),
            ),
          );
        }
        final i = snap.data;
        if (i == null) {
          return _Msg(
            'This invitation is no longer here.',
            'It may have been cancelled. Ask them to send a new one.',
            action: HLButton(
              'Go to Hushlist',
              onTap: () => context.go('/hushlist/app'),
            ),
          );
        }
        if (!i.pending) {
          return _Msg(
            i.status == 'accepted'
                ? 'You already accepted.'
                : 'You already declined.',
            i.eventName,
            action: HLButton(
              'Open Hushlist',
              onTap: () => context.go('/hushlist/app'),
            ),
          );
        }
        final wrongAccount = widget.signedIn && HLRepo.email != i.to;
        return HLMeasure(
          max: 560,
          child: Padding(
            padding: const EdgeInsets.only(top: 48),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i.fromName} invited you to ${i.eventName}',
                  style: hlSerif(40, c.ink),
                ),
                const SizedBox(height: 14),
                Text(
                  'Hushlist is a wishlist for two. You each add what you want, '
                  'the other quietly takes it, and nobody sees what is gone until the day.',
                  style: hlSans(16.5, c.ink2, height: 1.5),
                ),
                const SizedBox(height: 28),
                if (!widget.signedIn) ...[
                  Text(
                    'Log in or make an account with ${i.to} to answer.',
                    style: hlSans(15, c.ink, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 16),
                  const HLAuth(),
                ] else if (wrongAccount) ...[
                  Text(
                    'This invitation was sent to ${i.to}, but you are signed in as ${HLRepo.email}. '
                    'Sign out and log in with ${i.to}.',
                    style: hlSans(15, c.rk, height: 1.5),
                  ),
                  const SizedBox(height: 18),
                  HLButton('Sign out', ghost: true, onTap: HLRepo.auth.signOut),
                ] else ...[
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      HLButton(
                        'Accept',
                        busy: _busy,
                        onTap: () => _answer(i, true),
                      ),
                      HLButton(
                        'Decline',
                        ghost: true,
                        onTap: _busy ? null : () => _answer(i, false),
                      ),
                    ],
                  ),
                  HLError(_error),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
