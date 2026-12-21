import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'study_markup.dart';

web.HTMLDivElement? _room;
var _registered = false;

// Asked for before the markup mounted: applied when it does.
var _lit = false, _hold = false;

/// The drawn room behind the hero, as live markup (SVG + CSS animation). It
/// takes no pointer events: the page scrolls and the files sit on top of it.
Widget studyRoom() {
  if (!_registered) {
    _registered = true;
    ui_web.platformViewRegistry.registerViewFactory('sl-study', (int _) {
      final d = web.document.createElement('div') as web.HTMLDivElement
        ..className = 'sls'
        ..innerHTML = studyMarkup.toJS;
      d.style
        ..width = '100%'
        ..height = '100%';
      d.classList.toggle('lit', _lit);
      d.classList.toggle('hold', _hold);
      return _room = d;
    });
  }
  return const IgnorePointer(child: HtmlElementView(viewType: 'sl-study'));
}

/// The lamp: off (the cat's eyes in the dark) until [on].
void studyLight(bool on) {
  _lit = on;
  _room?.classList.toggle('lit', on);
}

/// Freezes the room's motion while a file is open.
void studyHold(bool on) {
  _hold = on;
  _room?.classList.toggle('hold', on);
}

/// The cat looks toward a file: [dx] from -.5 (left) to .5 (right), null to
/// look ahead again.
void studyLook(double? dx) {
  final s = _room?.style;
  if (s == null) return;
  // The cat is drawn mirrored, so its pupils move the other way.
  s.setProperty('--px', '${dx == null ? 0 : -dx * 7}px');
  s.setProperty('--py', '${dx == null ? 0 : 3}px');
}
