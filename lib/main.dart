import 'package:flutter/material.dart';

import 'config/ads_config.dart';

/// Hide the TEST ADS ribbon only for store screenshots: --dart-define=SCREENSHOT_MODE=true.
const bool kScreenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

void main() {
  runApp(const ZeroOversightApp());
}

class ZeroOversightApp extends StatelessWidget {
  const ZeroOversightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Zero Oversight',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
      builder: (context, child) => TestAdsBanner(child: child ?? const SizedBox.shrink()),
      home: const Scaffold(body: Center(child: Text('Zero Oversight'))),
    );
  }
}

/// Shows a "TEST ADS" ribbon on every non-live build (TECH_PLAN §11).
class TestAdsBanner extends StatelessWidget {
  const TestAdsBanner({super.key, required this.child});
  final Widget child;

  static bool get visible => !AdsConfig.live && !kScreenshotMode;

  @override
  Widget build(BuildContext context) {
    if (!visible) return child;
    return Banner(
      message: 'TEST ADS',
      location: BannerLocation.topEnd,
      color: const Color(0xFFFF6B6B),
      child: child,
    );
  }
}
