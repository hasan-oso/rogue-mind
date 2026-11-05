import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';
import 'package:zerooversight/ui/widgets/world_sheet.dart';

/// G11m: Arabic golden pictures (2280 x 1080) of the three tabs of both World screens, in docs/ref/g11m_world_{ai,rescuer}_
/// {world,contain,data}_ar.png (for the rescuer the middle one is the "AI" tab).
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
    await (FontLoader('G11mArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    return true;
  }

  Widget app(Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'G11mArabic')),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> capture(WidgetTester tester, GlobalKey key, String file) async {
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File(file).lengthSync(), greaterThan(15000), reason: file);
  }

  Future<void> icons(WidgetTester tester) => tester.runAsync(() => SvgIcons.preload(['globe', 'tab_isolate', 'research', 'tab_ai', 'authority', 'intel']));

  DateTime Function() fastClock() {
    var t = DateTime(2026, 5, 1, 9);
    return () => t = t.add(const Duration(minutes: 3));
  }

  MatchController match(String scenario) {
    final config = scenario == 'free_rogue' ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42') : NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1');
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 7, config: config, adClock: fastClock())..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  void days(MatchController c, int n, {void Function(int)? each}) {
    for (var i = 0; i < n; i++) {
      each?.call(i);
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
  }

  Future<void> shoot(WidgetTester tester, Widget screen, String file) async {
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(screen)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await capture(tester, key, file);
  }

  testWidgets('golden: the AI\'s World screen, three tabs', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    phone(tester);
    final c = match('free_rogue');
    final list = c.state.regions.values.toList();
    // a mid-match picture: the AI grows in a dozen countries over 45 days, one of them is pushed back to nothing, the humans have
    // started to react and have reached halfway (so the "delay the opponent" ad is offered)
    days(c, 45, each: (d) {
      for (var i = 0; i < 12; i++) {
        if (d >= i * 2) list[i].aiPresence = (list[i].aiPresence + 1.6 + i * 0.15).clamp(0.0, 100.0);
        c.state.breachedRegionIds.add(list[i].id);
      }
      list[3].aiPresence = d > 30 ? 0 : list[3].aiPresence;
      c.state.globalVars.countermeasureProgress = 30.0 + d * 0.9;
      c.state.globalVars.attention = 55;
    });
    list[14].oversight = 70;
    list[15].oversight = 65;
    await icons(tester);
    await shoot(tester, WorldSheet(controller: c), 'docs/ref/g11m_world_ai_world_ar.png');
    await shoot(tester, WorldSheet(controller: c, initialTab: 1), 'docs/ref/g11m_world_ai_contain_ar.png');
    await shoot(tester, WorldSheet(controller: c, initialTab: 2), 'docs/ref/g11m_world_ai_data_ar.png');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('golden: the rescuer\'s World screen, three tabs (World with the authority, AI, Data)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    phone(tester);
    final c = match('free_rescuer');
    final list = c.state.regions.values.toList();
    for (var i = 0; i < 14; i++) {
      list[i].isRevealed = true;
    }
    days(c, 40, each: (d) {
      for (var i = 0; i < 9; i++) {
        if (d >= i * 3) list[i].aiPresence = (list[i].aiPresence + 1.2 + i * 0.2).clamp(0.0, 100.0);
      }
      c.state.globalVars.containmentProgress = 5.0 + d * 0.6;
      c.state.globalVars.lossOfControl = 20.0 + d * 0.8;
      c.state.globalVars.attention = 52;
    });
    c.state.authorityLossKind = 'panic_spread';
    await icons(tester);
    Widget screen(int tab) => ListenableBuilder(listenable: c, builder: (context, _) => RescuerWorldScreen(controller: c, initialTab: tab, onClose: () {}));
    await shoot(tester, screen(0), 'docs/ref/g11m_world_rescuer_world_ar.png');
    await shoot(tester, screen(1), 'docs/ref/g11m_world_rescuer_contain_ar.png');
    await shoot(tester, screen(2), 'docs/ref/g11m_world_rescuer_data_ar.png');
    await tester.pumpWidget(const SizedBox());
  });
}
