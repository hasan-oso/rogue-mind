import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11l: Arabic golden pictures (2280 x 1080) of the match layout for both roles: docs/ref/g11l_match_{ai,rescuer}_ar.png.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  Future<bool> loadFonts() async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) return false;
    await (FontLoader('G11lArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    return true;
  }

  Future<void> shot(WidgetTester tester, String scenario, String file) async {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
    AdsHub.service = FakeAdService();
    final config = scenario == 'free_rogue' ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42') : NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1');
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 7, config: config)..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    c.setSpeed(0);
    await tester.runAsync(() => SvgIcons.preload(['tab_ai', 'globe', 'points', 'authority', 'energy']));
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'G11lArabic')),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false),
      ),
    ));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File(file).lengthSync(), greaterThan(15000), reason: file);
    await tester.pumpWidget(const SizedBox());
  }

  testWidgets('golden: the AI match layout in Arabic', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    await shot(tester, 'free_rogue', 'docs/ref/g11l_match_ai_ar.png');
  });

  testWidgets('golden: the rescuer match layout in Arabic', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    await shot(tester, 'free_rescuer', 'docs/ref/g11l_match_rescuer_ar.png');
  });
}
