// Form pieces for the app: inputs, steppers, and modals that keep the page's
// paper (modals live above the page, so they have to be re-wrapped).
import 'package:flutter/material.dart';

import '../hl_parts.dart';
import '../hl_theme.dart';

InputDecoration hlDeco(
  HLColors c,
  String label, {
  String? hint,
  Widget? suffix,
  String? error,
}) {
  OutlineInputBorder b(Color color, [double w = 1.2]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: w),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    errorText: error,
    suffixIcon: suffix,
    filled: true,
    fillColor: c.card,
    labelStyle: hlSans(14, c.ink2),
    floatingLabelStyle: hlSans(13, c.rk, weight: FontWeight.w700),
    hintStyle: hlSans(14, c.ink2),
    errorStyle: hlSans(12.5, c.rk, weight: FontWeight.w600),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    enabledBorder: b(c.rule),
    focusedBorder: b(c.fill, 2),
    errorBorder: b(c.rk),
    focusedErrorBorder: b(c.rk, 2),
  );
}

class HLField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String? hint, error;
  final bool obscure;
  final TextInputType? keyboard;
  final int maxLines;
  final ValueChanged<String>? onSubmitted, onChanged;
  final Widget? suffix;
  final Iterable<String>? autofill;
  final TextInputAction? action;

  const HLField(
    this.label,
    this.controller, {
    super.key,
    this.hint,
    this.error,
    this.obscure = false,
    this.keyboard,
    this.maxLines = 1,
    this.onSubmitted,
    this.onChanged,
    this.suffix,
    this.autofill,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboard,
      maxLines: maxLines,
      autofillHints: autofill,
      textInputAction: action,
      onSubmitted: onSubmitted,
      onChanged: onChanged,
      style: hlSans(15, c.ink),
      cursorColor: c.fill,
      decoration: hlDeco(c, label, hint: hint, error: error, suffix: suffix),
    );
  }
}

class HLStepper extends StatelessWidget {
  final String label;
  final int value;
  final int step, min, max;
  final String Function(int) show;
  final ValueChanged<int> onChanged;

  const HLStepper({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
    this.step = 1,
    this.min = 1,
    this.max = 10000,
    String Function(int)? show,
  }) : show = show ?? _plain;

  static String _plain(int v) => '$v';

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    Widget round(IconData i, String tip, VoidCallback? on) => Semantics(
      button: true,
      enabled: on != null,
      label: tip,
      child: InkWell(
        onTap: on,
        customBorder: const CircleBorder(),
        focusColor: c.fill.withValues(alpha: .25),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: c.card,
            border: Border.all(color: c.rule),
          ),
          child: Icon(i, size: 18, color: on == null ? c.rule : c.ink2),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.rule)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: hlSans(15, c.ink))),
          round(
            Icons.remove_rounded,
            'Less $label',
            value - step >= min ? () => onChanged(value - step) : null,
          ),
          SizedBox(
            width: 76,
            child: Text(
              show(value),
              textAlign: TextAlign.center,
              style: hlSerif(24, c.ink, height: 1),
            ),
          ),
          round(
            Icons.add_rounded,
            'More $label',
            value + step <= max ? () => onChanged(value + step) : null,
          ),
        ],
      ),
    );
  }
}

class HLSegmented extends StatelessWidget {
  final List<String> labels;
  final int on;
  final ValueChanged<int> onChanged;
  const HLSegmented({
    super.key,
    required this.labels,
    required this.on,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.paper2,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == on,
                child: InkWell(
                  onTap: () => onChanged(i),
                  borderRadius: BorderRadius.circular(10),
                  focusColor: c.fill.withValues(alpha: .25),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 6,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == on ? c.card : null,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      labels[i],
                      textAlign: TextAlign.center,
                      style: hlSans(
                        13,
                        i == on ? c.ink : c.ink2,
                        weight: i == on ? FontWeight.w700 : FontWeight.w500,
                        height: 1.2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Small caps label above a field group.
class HLLabel extends StatelessWidget {
  final String text;
  const HLLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: hlSans(
          11,
          c.ink2,
          weight: FontWeight.w700,
          spacing: 1.1,
          height: 1,
        ),
      ),
    );
  }
}

/// A modal that sits on the page's own paper, centred and capped in width.
Future<T?> showHLSheet<T>(
  BuildContext context,
  Widget Function(BuildContext) builder,
) {
  final ribbon = HLScope.of(context).ribbon;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 600),
    builder: (_) => HLScope(
      initial: ribbon,
      child: Builder(
        builder: (ctx) {
          final c = HLScope.of(ctx);
          return Container(
            decoration: BoxDecoration(
              color: c.paper,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(24),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              20,
              10,
              20,
              20 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: c.rule,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  builder(ctx),
                ],
              ),
            ),
          );
        },
      ),
    ),
  );
}

Future<bool> hlConfirm(
  BuildContext context,
  String title,
  String body,
  String yes,
) async {
  final ribbon = HLScope.of(context).ribbon;
  final r = await showDialog<bool>(
    context: context,
    builder: (_) => HLScope(
      initial: ribbon,
      child: Builder(
        builder: (ctx) {
          final c = HLScope.of(ctx);
          return AlertDialog(
            backgroundColor: c.card,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            title: Text(title, style: hlSerif(22, c.ink)),
            content: Text(body, style: hlSans(15, c.ink2, height: 1.5)),
            actions: [
              HLButton(
                'Not now',
                ghost: true,
                small: true,
                onTap: () => Navigator.pop(ctx, false),
              ),
              HLButton(yes, small: true, onTap: () => Navigator.pop(ctx, true)),
            ],
          );
        },
      ),
    ),
  );
  return r ?? false;
}

/// A calm one-line problem, in the ribbon colour.
class HLError extends StatelessWidget {
  final String? message;
  const HLError(this.message, {super.key});

  @override
  Widget build(BuildContext context) {
    if (message == null) return const SizedBox.shrink();
    final c = HLScope.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        liveRegion: true,
        child: Text(
          message!,
          style: hlSans(13.5, c.rk, weight: FontWeight.w600, height: 1.4),
        ),
      ),
    );
  }
}
