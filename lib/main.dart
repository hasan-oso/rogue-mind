import 'package:engine/engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'config/ads_config.dart';
import 'l10n/gen/app_localizations.dart';

/// Hide the TEST ADS ribbon only for store screenshots: --dart-define=SCREENSHOT_MODE=true.
const bool kScreenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (kDebugMode || !AdsConfig.live) {
    try {
      final validator = await DataValidator.fromAssetLoader(
        (path) => rootBundle.loadString(path),
      );
      final rawScenarios = await rootBundle.loadString('data/scenarios.json');
      final result = validator.validateAll(scenariosRawContent: rawScenarios);
      if (!result.isValid) {
        debugPrint('DATA VALIDATION ERRORS:\n${result.errors.join('\n')}');
      } else {
        debugPrint('Data validation passed at startup.');
      }
    } catch (e) {
      debugPrint('Startup data validation check: $e');
    }
  }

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
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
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
