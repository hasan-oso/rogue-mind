import 'ads/first_ad_notice.dart';
import 'dart:async';
import 'dart:ui' as ui;
import 'package:engine/engine.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'ads/admob_ad_service.dart';
import 'ads/ads_hub.dart';

import 'config/ads_config.dart';
import 'core/immersive.dart';
import 'core/theme.dart';
import 'l10n/gen/app_localizations.dart';
import 'services/game_repository.dart';
import 'services/progress_service.dart';
import 'ui/map/map_perf_probe.dart';
import 'services/audio_service.dart';
import 'ui/map/world_image.dart';
import 'ui/map/world_map.dart';
import 'ui/map/world_painter.dart';
import 'ui/screens/home_screen.dart';
import 'ui/screens/loading_screen.dart';

/// Hide the TEST ADS ribbon only for store screenshots: --dart-define=SCREENSHOT_MODE=true.
const bool kScreenshotMode = bool.fromEnvironment('SCREENSHOT_MODE');

/// Frame-timing probe of the world map (tool/perf_phone.ps1): --dart-define=PERF_PROBE=true.
const bool kPerfProbe = bool.fromEnvironment('PERF_PROBE');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Immersive.start(); // immersive full screen in every screen (G10)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  await GameRepository.instance.loadAll();
  await ProgressService.instance.init();

  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      // Initialize AdMob & UMP (safe no-throw wrapper)
      // The one ad service of the game (test units unless live mode is explicitly enabled): every rewarded button
      // goes through it (AdsHub -> MatchController.watchAdFor).
      final adService = AdMobAdService();
      AdsHub.service = adService;
      unawaited(adService.init());
    } catch (e) {
      debugPrint('AdService init note: $e');
    }
  }

  // G15: the startup data check is a development aid: a release package (tester or store) does not run it
  if (kDebugMode) {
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

  if (kPerfProbe) {
    final perf = PerfOptions.fromRoute(ui.PlatformDispatcher.instance.defaultRouteName);
    WorldMapWidget.backdropEnabled = perf.backdrop;
    WorldMapWidget.probeLayers = perf.layers;
    WorldLabelCache.shadows = perf.shadow;
    WorldImage.enabled = perf.image;
    WorldMapWidget.networkEnabled = perf.net;
    AudioService.instance.musicVolume = 0; // the probe is silent (not saved)
    runApp(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MapPerfProbe(options: perf),
      ),
    );
    return;
  }
  runApp(const ZeroOversightApp());
}

class ZeroOversightApp extends StatelessWidget {
  const ZeroOversightApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: ProgressService.instance,
      builder: (context, _) {
        final langCode = ProgressService.instance.languageCode;
        return MaterialApp(
          navigatorKey: appNavigatorKey, // G17: the one-time ad notice is shown through it
          onGenerateTitle: (ctx) => AppLocalizations.of(ctx).appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          locale: langCode != null ? Locale(langCode) : null,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => TestAdsBanner(child: child ?? const SizedBox.shrink()),
          home: const StartupGate(next: HomeScreen()),
        );
      },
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
      message: AppLocalizations.of(context).adsTestBanner,
      location: BannerLocation.topEnd,
      color: const Color(0xFFFF6B6B),
      child: child,
    );
  }
}
