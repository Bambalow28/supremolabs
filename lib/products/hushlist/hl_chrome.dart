// Page chrome shared by /hushlist and /hushlist/app: the studio wordmark, the
// paper toggle, and the centred measure.
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'doc/hl_doc.dart';
import 'hl_logo.dart';
import 'hl_theme.dart';

/// Centred column with a side gutter that tightens on small screens.
class HLMeasure extends StatelessWidget {
  final Widget child;
  final double max;
  const HLMeasure({super.key, required this.child, this.max = 1160});

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.sizeOf(context).width;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: max),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: w < 480 ? 20 : 24),
          child: child,
        ),
      ),
    );
  }
}

class HLNav extends StatelessWidget {
  final Widget? trailing;

  /// In the logo's place: inside an event on a phone, its name tag, which goes back.
  final Widget? lead;
  const HLNav({super.key, this.trailing, this.lead});

  @override
  Widget build(BuildContext context) {
    return HLMeasure(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: lead ?? const HLHomeLink(),
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 12), trailing!],
          ],
        ),
      ),
    );
  }
}

/// The studio's mark at the foot of every page: small, centred, in grey. Nothing to press.
class HLFooter extends StatelessWidget {
  const HLFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HLScope.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 24),
      child: Center(
        child: Text(
          'SUPREMOLABS',
          textAlign: TextAlign.center,
          style: GoogleFonts.bigShouldersDisplay(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 3,
            color: c.ink2,
            height: 1,
          ),
        ),
      ),
    );
  }
}

/// Nav on top, footer on the floor: when the body is short the footer still
/// sits at the bottom of the window, not straight under the content.
class HLFrame extends StatelessWidget {
  final Widget body;
  final Widget? trailing;
  const HLFrame({super.key, required this.body, this.trailing});

  @override
  Widget build(BuildContext context) {
    final bar = HLViewport.barOf(context);
    final slot = HLBottomBar.leadOf(context);
    if (slot == null) return _build(context, bar, null);
    return ValueListenableBuilder<Widget?>(
      valueListenable: slot,
      builder: (context, lead, _) => _build(context, bar, lead),
    );
  }

  Widget _build(BuildContext context, Widget? bar, Widget? lead) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: HLViewport.of(context)),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HLNav(trailing: trailing, lead: lead),
              body,
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Inside an event (a lead in the nav) the page is the event's, not the studio's: no mark.
              if (lead == null) const HLFooter(),
              // An unseen copy of the pinned bar holds its height, so the footer lands just above it.
              if (bar != null)
                IgnorePointer(
                  child: ExcludeSemantics(
                    child: ExcludeFocus(
                      child: Opacity(
                        opacity: 0,
                        child: MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            padding: EdgeInsets.only(
                              bottom: HLViewport.barInsetOf(context),
                            ),
                          ),
                          child: bar,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
