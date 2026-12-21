// The hub. The study opening (a man, a cat, and the apps as case files on his
// desk), then the lineup: each app a film poster on a reel. Shaped from
// mockups/study/index.html.
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/motion.dart';
import '../app/site_shell.dart' show slVersion;
import '../products/hushlist/doc/hl_doc.dart';
import '../products/hushlist/doc/hl_doc_stub.dart'
    if (dart.library.js_interop) '../products/hushlist/doc/hl_doc_web.dart'
    as doc;
import 'bond.dart';
import 'lineup.dart';
import 'study.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    // On a phone the browser scrolls this page (so Safari's bars fold away),
    // which needs the canvas mounted in the document: a fresh load.
    doc.docRemount();
  }

  @override
  void dispose() {
    _scroll.dispose();
    doc.docLeave();
    super.dispose();
  }

  void _scrollTo(double offset) {
    if (!_scroll.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(offset);
      return;
    }
    _scroll.animateTo(
      offset,
      duration: const Duration(milliseconds: 900),
      curve: Bond.ease,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageFrame(
      child: WindowFrame(
        child: Scaffold(
          backgroundColor: Bond.ink,
          body: DocScrollHost(
            controller: _scroll,
            topColor: Bond.ink,
            bottomColor: Bond.ink,
            builder: (context, physics) => _body(context, physics),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context, ScrollPhysics? physics) {
    final pad = MediaQuery.paddingOf(context);
    // On a phone the browser's bars float over the page: keep the nav and the
    // study clear of them (the page itself runs on under them).
    final bars = doc.docScrollSupported()
        ? doc.docBars()
        : (top: 0.0, bottom: 0.0);
    final status = bars.top > 0 ? bars.top - 64 : 0.0; // status bar + URL strip
    return LayoutBuilder(
      builder: (context, box) {
        final vh = box.maxHeight - pad.vertical;
        final w = box.maxWidth;
        final gutter = (w * .04).clamp(20.0, 56.0);
        // On a phone the nav is part of the page and scrolls away with it; on a
        // wider screen it stays pinned over the study.
        final narrow = w < 600;
        final navTop = status > 0 ? status : 24.0;
        final navH = narrow ? 44.0 : (status > 0 ? 44.0 : 0.0);
        final top = narrow
            ? navTop + navH
            : status + navH; // the study starts below the nav
        Widget nav() => Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _NavLink('Supremo Labs', ink: Bond.mute, onTap: () => _scrollTo(0)),
            _NavLink('About', onTap: () => context.push('/about')),
          ],
        );
        final bottom = bars.bottom;
        final heroVh = vh - top - bottom;
        return Stack(
          children: [
            SingleChildScrollView(
              controller: _scroll,
              physics: physics,
              padding: EdgeInsets.only(top: pad.top, bottom: pad.bottom),
              child: Column(
                children: [
                  narrow
                      ? SizedBox(
                          height: top,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              gutter,
                              navTop,
                              gutter,
                              0,
                            ),
                            child: Align(
                              alignment: Alignment.topCenter,
                              child: nav(),
                            ),
                          ),
                        )
                      : SizedBox(height: top),
                  StudyHero(scroll: _scroll, height: heroVh),
                  Lineup(viewportHeight: vh),
                  Padding(
                    padding: EdgeInsets.only(top: 40, bottom: 40 + bottom),
                    child: Text(
                      '© SUPREMO LABS · $slVersion',
                      style: Bond.caps(10, Bond.mute, ls: .3),
                    ),
                  ),
                ],
              ),
            ),
            if (!narrow)
              Positioned(
                top: pad.top,
                left: 0,
                right: 0,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xCC050505), Color(0x00050505)],
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      gutter,
                      status > 0 ? status : 24,
                      gutter,
                      24,
                    ),
                    child: nav(),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _NavLink extends StatelessWidget {
  final String label;
  final Color ink;
  final VoidCallback onTap;
  const _NavLink(this.label, {this.ink = Bond.mute, required this.onTap});

  @override
  Widget build(BuildContext context) => Flexible(
    flex: label.length,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Hover(
        onTap: onTap,
        builder: (context, hovered) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Text(
            label.toUpperCase(),
            style: Bond.caps(11, hovered ? Bond.gold : ink, ls: .32),
          ),
        ),
      ),
    ),
  );
}
