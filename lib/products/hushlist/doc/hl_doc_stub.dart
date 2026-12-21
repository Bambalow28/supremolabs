// Not a browser: there is no document to scroll, so the app scrolls itself as usual.
bool docScrollSupported() => false;
({double top, double bottom, double keyboard}) docEdges() =>
    (top: 0, bottom: 0, keyboard: 0);
({double top, double bottom, double left, double right}) docSafe() =>
    (top: 0, bottom: 0, left: 0, right: 0);
void onDocEdges(void Function() onChange) {}
void docScrollEnable(
  void Function(double y) onScroll,
  void Function(double? y) onTouch,
  double offset,
  double extent,
) {}
void docScrollDisable() {}
void docScrollEdges(int topArgb, int bottomArgb) {}
void docScrollExtent(double extent) {}
void docScrollPlace(double offset) {}
void docScrollTo(double y) {}
void docRemount() {}
void docLeave() {}
({double top, double bottom}) docBars() => (top: 0, bottom: 0);
double docSafeBottom() => 0;
void docPin(bool on) {}
