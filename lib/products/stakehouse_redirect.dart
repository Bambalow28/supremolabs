import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Stakehouse is a static page (web/stakehouse/index.html, built from
/// ../stakehouse). In-app navigation to /stakehouse lands here and hands off
/// to it with a full page load; direct visits never reach Flutter.
class StakehouseRedirect extends StatefulWidget {
  const StakehouseRedirect({super.key});
  @override
  State<StakehouseRedirect> createState() => _StakehouseRedirectState();
}

class _StakehouseRedirectState extends State<StakehouseRedirect> {
  @override
  void initState() {
    super.initState();
    launchUrl(Uri.parse('/stakehouse'), webOnlyWindowName: '_self');
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}
