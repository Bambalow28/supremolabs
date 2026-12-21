import 'package:web/web.dart' as web;

const _site = '#0B0D10';

void paintBars(int? argb, bool dark) {
  final c = argb == null
      ? _site
      : '#${(argb & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
  // Where the canvas is mounted in the page (HLDocPage) the page paints its own edges.
  if (web.document.getElementById('hl-app') == null) {
    web.document.documentElement?.setAttribute(
      'style',
      'background:$c;color-scheme:${dark || argb == null ? 'dark' : 'light'}',
    );
  }
  var m = web.document.querySelector('meta[name=theme-color]');
  if (m == null) {
    m = web.document.createElement('meta')..setAttribute('name', 'theme-color');
    web.document.head?.append(m);
  }
  m.setAttribute('content', c);
}
