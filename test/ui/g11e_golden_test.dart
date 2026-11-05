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
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/lab_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/screens/progress_screen.dart';
import 'package:zerooversight/ui/screens/scenario_select_screen.dart';

/// G11e: the golden pictures in Arabic of the new menu screens - docs/ref/g11e_{menu,lab,progress,scenarios,wizard}_ar.png.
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
    await (FontLoader('G11eArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    return true;
  }

  Future<void> preloadIcons(WidgetTester tester) => tester.runAsync(() async {
        final repo = GameRepository.instance;
        await SvgIcons.preload([
          'research', 'energy', 'lock', 'bubble', 'fast_forward', 'tab_ai', 'tab_control', 'points',
          for (final t in repo.aiTypes) 'type_${t['id']}',
          for (final s in repo.labSlots) s['icon'] as String,
        ]);
      });

  Widget app(Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'G11eArabic')),
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  Future<void> shot(WidgetTester tester, String name, Widget screen) async {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(screen)));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/g11e_${name}_ar.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File('docs/ref/g11e_${name}_ar.png').lengthSync(), greaterThan(15000));
    await tester.pumpWidget(const SizedBox());
  }

  /// A player part-way through: a win or two, some research, one lab feature, an ad bar filling.
  void midGame() {
    final p = ProgressService.instance;
    p.resetForTests();
    p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 10)));
    p.recordMatchResult(role: 'rogue_ai', aiTypeId: 'chat', scenarioId: 'free_rogue', difficulty: 'normal', won: true);
    p.addAdUnlock('type:swarm');
    p.addAdUnlock('scenario:s2_open_weights');
    p.addAdUnlock('scenario:s2_open_weights');
    p.consumeEnergy();
  }

  testWidgets('golden: the menu with the research pill, the energy bar and the daily gift', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    midGame();
    await preloadIcons(tester);
    await shot(tester, 'menu', const HomeScreen());
  });

  testWidgets('golden: the lab with one feature owned and one being researched', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    midGame();
    final repo = GameRepository.instance;
    final ids = [for (final o in repo.labOptions) o['id'] as String];
    ProgressService.instance.grantResearch(30, reason: 'golden');
    ProgressService.instance.startLabResearch(ids[0], 6);
    ProgressService.instance.finishLabResearchByAd();
    ProgressService.instance.startLabResearch(ids[4], 10);
    await preloadIcons(tester);
    await shot(tester, 'lab', const LabScreen());
    ProgressService.instance.finishLabResearchByAd();
  });

  testWidgets('golden: the progress screen', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    midGame();
    await preloadIcons(tester);
    await shot(tester, 'progress', const ProgressScreen());
  });

  testWidgets('golden: the scenario list', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    midGame();
    await preloadIcons(tester);
    await shot(tester, 'scenarios', const ScenarioSelectScreen());
  });

  testWidgets('golden: the start sequence at the type step (locked types with the ads and trial buttons)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    midGame();
    await preloadIcons(tester);
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(const NewGameScreen(seed: 5))));
    await tester.pump();
    await tester.tap(find.byKey(const Key('setup_next')));
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/g11e_wizard_ar.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File('docs/ref/g11e_wizard_ar.png').lengthSync(), greaterThan(15000));
    await tester.pumpWidget(const SizedBox());
  });
}
