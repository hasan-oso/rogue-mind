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
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/widgets/world_sheet.dart';

/// G11i / G11j: Arabic golden pictures (2280 x 1080) of the new screens: the setup steps (role, type, difficulty, name, lab with
/// an open slot and with a filled one), the AI's World screen and the rescuer's isolation tab, in docs/ref/.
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
    await (FontLoader('G11iArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    return true;
  }

  Widget app(Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: AppTheme.darkTheme.textTheme.apply(fontFamily: 'G11iArabic')),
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

  Future<void> icons(WidgetTester tester) => tester.runAsync(() => SvgIcons.preload([
        'tab_ai', 'tab_control', 'type_chat', 'type_finance', 'type_swarm', 'type_military', 'type_research', 'type_network', 'research', 'fast_forward',
        'energy', 'lock', 'bubble', 'globe', 'points', 'tab_resist', 'intel', 'cable', 'satellite', 'tab_isolate', 'tab_response', 'tab_ops', 'authority',
      ]));

  MatchController match(String scenario) {
    final config = scenario == 'free_rogue' ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42') : NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1');
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 7, config: config)..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('golden: the setup steps and the lab (role, type, difficulty, name, lab open, lab filled)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    phone(tester);
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
    ProgressService.instance.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    // the first owned options so that a filled slot can be shown; the other types stay locked (the cards show their locks)
    await ProgressService.instance.unlockEverythingForTests(['chat', 'finance'], ['lab_l1', 'lab_e2', 'lab_s1']);
    await icons(tester);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(const NewGameScreen(seed: 5))));
    await settle(tester);

    Future<void> next() async {
      await tester.tap(find.byKey(const Key('setup_next')));
      await settle(tester);
    }

    await capture(tester, key, 'docs/ref/g11i_wizard_role_ar.png');
    await next();
    await capture(tester, key, 'docs/ref/g11i_wizard_type_ar.png');
    await next();
    await tester.tap(find.byKey(const Key('diff_hard')));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g11i_wizard_difficulty_ar.png');
    await next();
    await tester.tap(find.byKey(const Key('name_random')));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g11i_wizard_name_ar.png');
    await next();
    // the lab: two slots filled, one open with its three options
    for (final (slot, opt) in [('launch', 'lab_l1'), ('economy', 'lab_e2')]) {
      await tester.tap(find.byKey(Key('lab_slot_$slot')));
      await settle(tester);
      await tester.tap(find.byKey(Key('lab_opt_$opt')));
      await settle(tester);
    }
    await capture(tester, key, 'docs/ref/g11i_lab_ar.png');
    await tester.tap(find.byKey(const Key('lab_slot_shield')));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g11i_lab_open_ar.png');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('golden: the AI\'s World screen (ring, three numbers, human containment)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    phone(tester);
    final c = match('free_rogue');
    final list = c.state.regions.values.toList();
    for (var i = 0; i < 9; i++) {
      list[i].aiPresence = 30.0 + i * 5;
      c.state.breachedRegionIds.add(list[i].id);
    }
    list[3].aiPresence = 0; // breached, then contained
    c.state.globalVars.countermeasureProgress = 34;
    for (var i = 0; i < 14; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
    await icons(tester);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(WorldSheet(controller: c))));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g11i_world_ai_ar.png');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('golden: the rescuer\'s isolation tab (seven continent cards, one of them cut)', (tester) async {
    if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
    phone(tester);
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
    final c = match('free_rescuer');
    c.state.globalVars.points = 60;
    c.setIsolation(continent: 'europe', channel: 'cable', on: true);
    c.setIsolation(continent: 'europe', channel: 'fibre', on: true);
    c.setIsolation(continent: 'asia', channel: 'sat', on: true);
    await icons(tester);
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(ControlScreen(controller: c, initialTab: 1))));
    await settle(tester);
    await capture(tester, key, 'docs/ref/g11j_isolation_ar.png');
    c.setSpeed(0);
    await tester.pumpWidget(const SizedBox());
  });
}
