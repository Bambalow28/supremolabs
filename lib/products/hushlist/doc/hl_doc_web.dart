import 'dart:async';
import 'dart:math' as math;
import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Only on touch devices: with a mouse the app's own wheel scrolling is already right.
bool docScrollSupported() =>
    _coarse && web.document.getElementById('hl-app') != null;

bool get _coarse => web.window.matchMedia('(pointer: coarse)').matches;

/// The pages the bootstrap mounts in the document on a touch device (see flutter_bootstrap.js): Hushlist, and the home page.
bool get _mountPath {
  final p = web.window.location.pathname;
  return p == '/' || p == '/about' || p.startsWith('/hushlist');
}

/// A phone or tablet that reached a Hushlist page without the bootstrap mounting the canvas for it (an in-app link from another
/// page): only a fresh load can mount it, so the page reloads once.
void docRemount() {
  if (_coarse && _mountPath && web.document.getElementById('hl-app') == null) {
    web.window.location.reload();
  }
}

/// Leaving Hushlist from a document-mounted canvas: the other pages expect the ordinary full-window mount, so reload on them.
void docLeave() {
  if (web.document.getElementById('hl-app') == null) return;
  // The router has moved on by the next tick.
  Timer(const Duration(milliseconds: 150), () {
    if (!_mountPath) {
      web.window.location.reload();
    }
  });
}

web.HTMLElement get _host =>
    web.document.getElementById('hl-app')! as web.HTMLElement;
web.HTMLElement get _root => web.document.documentElement! as web.HTMLElement;

/// How far the app's canvas (#hl-app, see index.html) reaches past the top and bottom of the page's window, and how much of it
/// the on-screen keyboard covers, in logical pixels. The canvas is drawn taller than the window so the page can run under
/// Safari's status bar and toolbar.
({double top, double bottom, double keyboard}) docEdges() {
  final host = _host;
  final top = -host.offsetTop.toDouble();
  final window = _root.clientHeight.toDouble();
  final vv = web.window.visualViewport!;
  final visibleBottom = vv.offsetTop + vv.height;
  // A shorter visual viewport is the keyboard (Safari's own bars resize the window itself, not just the visual viewport).
  final keyboard = window - visibleBottom > 120
      ? host.offsetHeight - top - visibleBottom
      : 0.0;
  return (
    top: top,
    bottom: host.offsetHeight - top - window,
    keyboard: keyboard,
  );
}

/// The notch, status bar and home indicator when the site runs as an installed web app (added to the home screen), which draws
/// right to the screen's edges. In a browser tab Safari's own bars already keep the page clear of them, so this is zero there.
({double top, double bottom, double left, double right}) docSafe() {
  const none = (top: 0.0, bottom: 0.0, left: 0.0, right: 0.0);
  if (!web.window.matchMedia('(display-mode: standalone)').matches) return none;
  final probe = web.document.createElement('div') as web.HTMLElement
    ..style.cssText =
        'position:fixed;visibility:hidden;pointer-events:none;padding:env(safe-area-inset-top) env(safe-area-inset-right) env(safe-area-inset-bottom) env(safe-area-inset-left)';
  web.document.body!.append(probe);
  final c = web.window.getComputedStyle(probe);
  double px(String v) =>
      double.tryParse(c.getPropertyValue(v).replaceAll('px', '')) ?? 0;
  final r = (
    top: px('padding-top'),
    bottom: px('padding-bottom'),
    left: px('padding-left'),
    right: px('padding-right'),
  );
  probe.remove();
  return r;
}

/// Calls [onChange] whenever [docEdges] may have changed: Safari's bars folding, rotation, the keyboard.
void onDocEdges(void Function() onChange) {
  final cb = ((web.Event _) => onChange()).toJS;
  web.window.addEventListener('resize', cb);
  web.window.visualViewport!.addEventListener('resize', cb);
  web.window.addEventListener('orientationchange', cb);
  // Safari does not always report the keyboard going away: look again as a field loses focus, once it has finished closing.
  final later = ((web.Event _) {
    for (final ms in [150, 400, 800]) {
      Timer(Duration(milliseconds: ms), onChange);
    }
  }).toJS;
  web.window.addEventListener('focusout', later);
  web.window.visualViewport!.addEventListener('scroll', later);
}

web.EventListener? _listener, _touch;
const _touchTypes = ['touchstart', 'touchmove', 'touchend', 'touchcancel'];
web.HTMLElement? _spacer;
String _topCss = '', _bottomCss = '', _painted = '';

/// Hands vertical scrolling to the browser's page scroll (see index.html's `hl-doc` rules): an invisible spacer gives the page the
/// app's height, and the canvas rides along in the page, so the browser moves it natively at full frame rate even when a Flutter
/// frame is late, and mobile Safari folds its bars away and shows the page under them.
/// [onScroll] receives the page's scroll position, which the app mirrors into its own scroll view; [onTouch] the finger's y
/// (null once it lifts), which keeps arriving while the browser scrolls and Safari's scroll reports lag behind.
void docScrollEnable(
  void Function(double y) onScroll,
  void Function(double? y) onTouch,
  double offset,
  double extent,
) {
  docScrollDisable();
  final spacer = web.document.createElement('div') as web.HTMLElement
    ..id = 'hl-doc-spacer'
    ..style.width = '1px'
    ..style.pointerEvents = 'none';
  web.document.body!.append(spacer);
  _spacer = spacer;
  docScrollExtent(extent);
  _root.classList.add('hl-doc');
  _listener = ((web.Event _) {
    final y = web.window.scrollY;
    _paintEdge(y);
    onScroll(y);
  }).toJS;
  final passive = web.AddEventListenerOptions(passive: true);
  web.window.addEventListener('scroll', _listener, passive);
  _touch = ((web.TouchEvent e) {
    final t = e.touches;
    onTouch(t.length == 0 ? null : t.item(0)!.clientY);
  }).toJS;
  for (final type in _touchTypes) {
    web.window.addEventListener(type, _touch, passive);
  }
  web.window.scrollTo(0.toJS, offset);
  docScrollPlace(offset);
  _paintEdge(offset);
}

/// The page is as tall as the app's content: its scrollable length plus the window (dvh follows Safari's bars as they fold).
void docScrollExtent(double extent) {
  _spacer?.style.height = 'calc(${extent.round()}px + 100dvh)';
}

/// Moves the canvas to where the app has drawn [offset]. Called right after a Flutter frame, in the same task the frame is
/// rasterized in, so the browser shows the new position and the new pixels together.
void docScrollPlace(double offset) {
  _host.style.transform = 'translateY(${offset}px)';
}

/// Holds the canvas still in the window (see index.html's hl-pin), for a screen with tabs pinned to the bottom: riding in the
/// page, the canvas moves with the browser's scroll a frame before the app puts it back, and the tabs would wobble.
/// Safari leaves a held-still canvas out of the strips under its status bar and toolbar and shows the page's own colour
/// there, so the tabs are drawn in that colour too.
void docPin(bool on) => _root.classList.toggle('hl-pin', on);

String _css(int argb) =>
    'rgb(${(argb >> 16) & 255},${(argb >> 8) & 255},${argb & 255})';

/// Scrolls the page to [y]; for when the app scrolls itself (an anchor link).
void docScrollTo(double y) => web.window.scrollTo(0.toJS, y);

/// Safari paints the strips past the page's ends (behind its status bar at the very top, under its toolbar at the very bottom,
/// and when you pull past either end) with the page background: the header's colour at the top, the floor's further down.
void docScrollEdges(int topArgb, int bottomArgb) {
  _topCss = _css(topArgb);
  _bottomCss = _css(bottomArgb);
  _paintEdge(web.window.scrollY);
}

void _paintEdge(num y) {
  final c = y > 200 ? _bottomCss : _topCss;
  if (c.isEmpty || c == _painted) return;
  _painted = c;
  _root.style.backgroundColor = c;
}

void docScrollDisable() {
  if (_listener != null) web.window.removeEventListener('scroll', _listener);
  for (final type in _touchTypes) {
    if (_touch != null) web.window.removeEventListener(type, _touch);
  }
  _listener = _touch = null;
  _spacer?.remove();
  _spacer = null;
  _root.classList.remove('hl-doc');
  _root.classList.remove('hl-pin');
  _root.style.removeProperty('background-color');
  _host.style.removeProperty('transform');
  // The canvas reaches past the window, so the page can stay scrolled a few hundred pixels after the spacer goes. A dialog opened
  // now is centred on the canvas, so the window must be back at the canvas's top for it to be centred on what you see.
  web.window.scrollTo(0.toJS, 0);
  _topCss = _bottomCss = _painted = '';
}

/// The home indicator's room at the screen's bottom (env(safe-area-inset-bottom)); 0 without a notch, and on a desktop.
double docSafeBottom() {
  final probe = web.document.createElement('div') as web.HTMLElement
    ..style.cssText =
        'position:fixed;visibility:hidden;pointer-events:none;padding-bottom:env(safe-area-inset-bottom)';
  web.document.body!.append(probe);
  final v = web.window
      .getComputedStyle(probe)
      .getPropertyValue('padding-bottom');
  probe.remove();
  return double.tryParse(v.replaceAll('px', '')) ?? 0;
}

/// Room to keep clear of the browser's own bars, which float over the page. The top gets none,
/// so the header starts at the page's top; the bottom has a floor for the toolbar.
({double top, double bottom}) docBars() {
  final probe = web.document.createElement('div') as web.HTMLElement
    ..style.cssText =
        'position:fixed;visibility:hidden;pointer-events:none;padding:env(safe-area-inset-top) 0 env(safe-area-inset-bottom) 0';
  web.document.body!.append(probe);
  final c = web.window.getComputedStyle(probe);
  double px(String v) =>
      double.tryParse(c.getPropertyValue(v).replaceAll('px', '')) ?? 0;
  final r = (top: px('padding-top'), bottom: px('padding-bottom'));
  probe.remove();
  // The header starts at the top of the page: nothing is added above it.
  web.window.localStorage.removeItem('hl_top');
  const top = 0.0;
  return (top: top, bottom: math.max(r.bottom, 20) + 76);
}
