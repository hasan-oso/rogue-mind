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
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/share/share_card.dart';

/// G11f: Arabic golden pictures - the end screen, the share card and a "Learn" hint: docs/ref/g11f_{result,share_card,learn}_ar.png.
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
    await (FontLoader('G11fArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    return true;
  }

  Widget app(Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'G11fArabic')),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  MatchController rogue() {
    final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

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
    expect(File(file).lengthSync(), greaterThan(15000));
  }

  testWidgets('golden: the end screen after a win (days, countries, points, reason, play again, share)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    phone(tester);
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
    ProgressService.instance.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    final c = rogue();
    c.state.globalVars.points = 412;
    for (final r in c.state.regions.values.take(17)) {
      c.state.breachedRegionIds.add(r.id);
    }
    c.state.globalVars.autonomyProgress = 100;
    for (var i = 0; i < 4 && !c.isFinished; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
    await tester.runAsync(() => SvgIcons.preload(['energy', 'research']));
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: app(MatchResultScreen(
        scenarioId: c.scenarioId,
        difficulty: 'normal',
        endingId: c.endingId ?? 'win',
        finalState: c.state,
        controller: c,
        aiName: c.aiName,
        onReplay: () => true,
      )),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await capture(tester, key, 'docs/ref/g11f_result_ar.png');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('golden: the share card in Arabic', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    final geo = WorldGeometry.fromJson(GameRepository.instance.regionsRaw);
    final ids = geo.regions.keys.toList();
    final data = ShareCardData(
      appName: 'عقل متمرد',
      aiName: 'Zevex-42',
      outcome: 'بلغتَ الاستقلال',
      reason: 'بلغ الذكاء الاستقلال: اكتمل تقدم الاستقلال 100%.',
      stats: const [('الأيام', '131 من 240'), ('البلدان التي وصلتَ إليها', '17'), ('النقاط', '412')],
      win: true,
      rtl: true,
      presence: {for (var i = 0; i < ids.length; i++) ids[i]: i % 3 == 0 ? 70.0 : (i % 3 == 1 ? 25.0 : 0.0)},
      breached: ids.take(30).toSet(),
      fontFamily: 'G11fArabic',
    );
    final bytes = (await tester.runAsync(() => renderShareCard(data, geo)))!;
    File('docs/ref/g11f_share_card_ar.png').writeAsBytesSync(bytes);
    expect(bytes.length, greaterThan(20000));
  });

  testWidgets('golden: a Learn hint over the match (the AI button step)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    phone(tester);
    final c = rogue();
    // G11k: the picture must not depend on the clock. The pumps below add up to exactly one day at x1 (3000 ms), so a running
    // simulation put a day step (and maybe an event window) on the knife edge of the last pump; the hint does not need time to pass.
    c.setSpeed(0);
    await tester.runAsync(() => SvgIcons.preload(['tab_ai', 'globe', 'points']));
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, learn: true, startSequence: false, askStartRegion: false)),
    ));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    // three Next presses and the country step: the card then points at the AI button
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byKey(const Key('tour_next')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.tap(find.byKey(const Key('tour_next'))); // the "tap a country" step
    await tester.pump(const Duration(milliseconds: 600));
    await tester.tap(find.byKey(const Key('tour_next'))); // the country sheet step
    await tester.pump(const Duration(milliseconds: 600));
    await capture(tester, key, 'docs/ref/g11f_learn_ar.png');
    c.setSpeed(0);
    await tester.pumpWidget(const SizedBox());
  });
}
