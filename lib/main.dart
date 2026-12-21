import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:http/http.dart' as http;
import 'products/marketpulse/mp_proxy.dart';
import 'app/router.dart';
import 'products/hushlist/doc/hl_doc.dart';
import 'theme/sl_theme.dart';

void main() async {
  // Clean paths (/travelsync) instead of hash URLs (/#/travelsync).
  usePathUrlStrategy();
  WidgetsFlutterBinding.ensureInitialized();
  // Backends start lazily: `backendsReady` (BackendGate, hoopsync stats,
  // travelsync search) boots them on first use, so marketing pages never pay
  // for five Firebase apps and their auth iframes.
  await MPProxy.load();
  // MarketPulse's console reaches feeds through MPClient; see mp_proxy.dart.
  http.runWithClient(() => runApp(const SupremoLabsApp()), MPClient.new);
}

// Flutter's default web ScrollBehavior only lets touch/stylus drag a
// scrollable — a mouse click-drag is ignored. Every horizontal rail on the
// site (WorkIt's screens, the home crate) wants mouse drag too.
class _AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    ...super.dragDevices,
    PointerDeviceKind.mouse,
  };
}

class SupremoLabsApp extends StatelessWidget {
  const SupremoLabsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Supremo Labs',
      debugShowCheckedModeBanner: false,
      theme: slTheme(),
      scrollBehavior: _AppScrollBehavior(),
      routerConfig: appRouter,
      // On a phone the canvas reaches past the window (see PageFrame). Framing the navigator itself, not each page, puts
      // sheets and dialogs in the window too: a bottom sheet ends at the screen's bottom, not 256px below it.
      builder: (context, child) =>
          PageFrame(child: WindowFrame(color: null, child: child!)),
    );
  }
}
