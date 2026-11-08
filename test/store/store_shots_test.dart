import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../ui/lab_test_util.dart';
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
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/ai_screen.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/services/match_save.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';

/// Store screenshots: renders six real scenes of the current build in ar / en / tr and writes 18 PNGs of exactly 1920 x 1080
/// (960 x 540 logical at pixel ratio 2, landscape) to store/screenshots/LANG/landscape/NN_name.png.
///
/// Run only on purpose (it rewrites files):  $env:STORE_SHOTS='1'; flutter test test/store/store_shots_test.dart
/// Without STORE_SHOTS=1 every test is skipped. STORE_SCENES=01,03 (the number prefixes) limits the scenes while iterating.
/// The states are played through the controller (days stepped, countries revealed, presence set) - nothing is drawn by hand.
/// The same seed is used for every language; the real satellite picture is under the map; text uses a system font
/// (Segoe UI / Tahoma: Arabic, Latin and Turkish) because flutter_test's own font draws boxes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final enabled = Platform.environment['STORE_SHOTS'] == '1';
  final only = (Platform.environment['STORE_SCENES'] ?? '').split(',').where((s) => s.isNotEmpty).toSet();
  const langs = ['ar', 'en', 'tr'];
  final seed = int.tryParse(Platform.environment['STORE_SEED'] ?? '') ?? 3;
  const family = 'StoreShotFont';
  // G15: the device form: phone (1920x1080), tablet7 (1920x1200) or tablet10 (2560x1600), all landscape; STORE_FORM=tablet7 / tablet10
  final form = Platform.environment['STORE_FORM'] ?? 'phone';
  final forms = <String, (Size, int, int)>{'phone': (const Size(960, 540), 1920, 1080), 'tablet7': (const Size(960, 600), 1920, 1200), 'tablet10': (const Size(1280, 800), 2560, 1600)};
  final spec = forms[form]!;

  setUpAll(() async {
    if (!enabled) return;
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
  });

  tearDown(() {
    WorldMapWidget.defaultLabelFontFamily = null;
    WorldImage.enabled = false;
    AdsHub.service = FakeAdService();
  });

  Future<bool> loadFonts() async {
    final dir = 'C:/Windows/Fonts';
    final regular = ['$dir/segoeui.ttf', '$dir/tahoma.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (regular.path.isEmpty) return false;
    final loader = FontLoader(family)..addFont(Future.value(ByteData.sublistView(regular.readAsBytesSync())));
    // the heavier faces too: a style asked at w600 / w700 must find a real face, or the engine falls back to a font without glyphs
    for (final extra in regular.path.endsWith('segoeui.ttf') ? ['seguisb.ttf', 'segoeuib.ttf'] : ['tahomabd.ttf']) {
      final f = File('$dir/$extra');
      if (f.existsSync()) loader.addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    }
    await loader.load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    WorldMapWidget.defaultLabelFontFamily = family;
    return true;
  }

  /// The game's theme with the system font everywhere, buttons included (the theme's elevated-button style names its own TextStyle
  /// without a family, which would draw boxes).
  ThemeData theme() {
    final base = AppTheme.darkTheme;
    final elevated = base.elevatedButtonTheme.style;
    final style = elevated?.textStyle?.resolve(const {});
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: family),
      primaryTextTheme: base.primaryTextTheme.apply(fontFamily: family),
      elevatedButtonTheme: ElevatedButtonThemeData(style: (elevated ?? const ButtonStyle()).copyWith(textStyle: WidgetStatePropertyAll((style ?? const TextStyle()).copyWith(fontFamily: family)))),
    );
  }

  Widget app(String lang, Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: theme(),
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  DateTime Function() fastClock() {
    var t = DateTime(2026, 5, 1, 9);
    return () => t = t.add(const Duration(minutes: 3));
  }

  MatchController match(String scenario) {
    final config = scenario == 'free_rogue' ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42') : NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1');
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: seed, config: config, adClock: fastClock())..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  bool strikeOpen(MatchController c) => c.pendingInfo?.id.startsWith('strike_') ?? false;

  /// Steps [n] days (choosing the first option of every decision). With [untilStrike] it stops as soon as a strike window of the
  /// adversary is open and leaves it open (up to [n] days).
  void days(MatchController c, int n, {void Function(int)? each, bool untilStrike = false}) {
    for (var i = 0; i < n; i++) {
      each?.call(i);
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      while (c.pendingInfo != null && !(untilStrike && strikeOpen(c))) {
        c.dismissInfo();
      }
      if (untilStrike && strikeOpen(c)) return;
      c.stepDay();
      if (untilStrike && strikeOpen(c)) return;
    }
    while (c.pendingInfo != null) {
      c.dismissInfo();
    }
  }

  /// A rescuer match around day 45: the AI in a dozen countries, about twenty countries investigated, points in hand.
  MatchController rescuerMidGame({bool untilStrike = false}) {
    final c = match('free_rescuer');
    final list = c.state.regions.values.toList();
    for (var i = 0; i < 20; i++) {
      list[i].isRevealed = true;
    }
    days(c, untilStrike ? 150 : 45, untilStrike: untilStrike, each: (d) {
      for (var i = 0; i < 12; i++) {
        if (d >= i * 3) list[i].aiPresence = (list[i].aiPresence + 1.3 + i * 0.2).clamp(0.0, 100.0);
      }
      c.state.globalVars.containmentProgress = 5.0 + d * 0.6;
      c.state.globalVars.lossOfControl = 20.0 + d * 0.6;
      c.state.globalVars.attention = 52;
    });
    c.state.investigations = 20;
    c.state.globalVars.points = 24;
    return c;
  }

  /// A rogue-AI match around day 45: spread over many countries, some points.
  MatchController rogueMidGame() {
    final c = match('free_rogue');
    final list = c.state.regions.values.toList();
    days(c, 45, each: (d) {
      for (var i = 0; i < 20; i++) {
        if (d >= i * 2) list[i].aiPresence = (list[i].aiPresence + 1.6 + i * 0.1).clamp(0.0, 100.0);
        c.state.breachedRegionIds.add(list[i].id);
      }
      c.state.globalVars.countermeasureProgress = 25.0 + d * 0.5;
      c.state.globalVars.attention = 50;
    });
    c.state.globalVars.points = 180;
    return c;
  }

  Future<void> icons(WidgetTester tester) => tester.runAsync(() async {
        final repo = GameRepository.instance;
        await SvgIcons.preload([
          'tab_ai', 'globe', 'points', 'authority', 'energy', 'intel', 'research', 'lock', 'bubble', 'fast_forward', 'tab_control',
          'tab_isolate', 'tab_response', 'tab_ops', 'tab_spread', 'tab_abilities', 'tab_resist', 'cable', 'satellite',
          for (final role in ['rescuer', 'rogue_ai']) for (final a in repo.abilitiesForRole(role)) a['id'] as String,
          for (final t in repo.aiTypes) 'type_${t['id']}',
          for (final s in repo.labSlots) s['icon'] as String,
        ]);
        await WorldImage.load();
      });

  Future<void> capture(WidgetTester tester, GlobalKey key, String lang, String name) async {
    final file = File('store/screenshots/$lang/${form == 'phone' ? 'landscape' : form}/$name.png');
    file.parent.createSync(recursive: true);
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      expect((image.width, image.height), (spec.$2, spec.$3));
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(file.lengthSync(), greaterThan(30000), reason: file.path);
  }

  /// Pumps [screen] under the app shell and settles animations, then writes the picture.
  Future<void> shoot(WidgetTester tester, String lang, String name, Widget screen, {int settleMs = 1500}) async {
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app(lang, screen)));
    await tester.pump();
    for (var i = 0; i < settleMs ~/ 300; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(tester.takeException(), isNull, reason: '$lang/$name');
    await capture(tester, key, lang, name);
    await tester.pumpWidget(const SizedBox());
  }

  Widget matchScreen(MatchController c) => MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false);

  Widget live(MatchController c, Widget Function() build) => ListenableBuilder(listenable: c, builder: (context, _) => build());

  // name -> how the scene is built for one language (a fresh controller each time, the same seed)
  final scenes = <String, Future<void> Function(WidgetTester, String)>{
    '01_contain_the_spread': (tester, lang) async {
      final c = rescuerMidGame();
      await icons(tester);
      await shoot(tester, lang, '01_contain_the_spread', matchScreen(c));
    },
    '02_play_the_ai': (tester, lang) async {
      final c = rogueMidGame();
      await icons(tester);
      await shoot(tester, lang, '02_play_the_ai', matchScreen(c));
    },
    '03_decisions_strikes': (tester, lang) async {
      // the adversary's strike on the rescuer's match: the urgent headline on top, rings on the countries it hit, the window over the map
      final c = rescuerMidGame(untilStrike: true);
      expect(strikeOpen(c), isTrue, reason: 'a strike window must be open');
      await icons(tester);
      await shoot(tester, lang, '03_decisions_strikes', matchScreen(c));
    },
    '04_abilities': (tester, lang) async {
      final c = rescuerMidGame();
      c.state.globalVars.points = 400;
      for (final id in ['r_res_1', 'r_res_2', 'r_res_3', 'r_inf_1', 'r_inf_2', 'r_gov_1', 'r_gov_2', 'r_soc_1']) {
        c.buyAbility(id);
      }
      c.state.globalVars.points = 60;
      await icons(tester);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: app(lang, Scaffold(body: live(c, () => ControlScreen(controller: c, initialTab: 0, onClose: () {}))))));
      await tester.pump(const Duration(milliseconds: 600));
      // select an ability that can be bought now, so the details panel shows its effect and price
      await tester.tap(find.byKey(const Key('node_r_res_4')));
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.takeException(), isNull, reason: '$lang/04');
      await capture(tester, key, lang, '04_abilities');
      await tester.pumpWidget(const SizedBox());
    },
    '05_world_screen': (tester, lang) async {
      final c = rescuerMidGame();
      await icons(tester);
      await shoot(tester, lang, '05_world_screen', live(c, () => RescuerWorldScreen(controller: c, initialTab: 1, onClose: () {})));
    },
    // The lab board of the new-match wizard (the menu itself is a plain list of buttons; this is the best-looking real screen of the
    // menu side): everything unlocked, four of the five lab slots filled.
    '06_menu_daily_lab': (tester, lang) async {
      MatchSaveStore.hasSave.value = false;
      final p = ProgressService.instance;
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      await p.unlockEverythingForTests(
        [for (final t in GameRepository.instance.aiTypes) t['id'] as String],
        [for (final o in GameRepository.instance.labOptions) o['id'] as String],
      );
      await icons(tester);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: app(lang, const NewGameScreen(seed: 5, openMatch: null))));
      await tester.pump();
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('setup_next')));
        await tester.pump();
      }
      for (final slot in GameRepository.instance.labSlots.take(4)) {
        await tapLabOption(tester, ((slot['options'] as List).first as Map)['id'] as String);
      }
      await tester.pump(const Duration(milliseconds: 800));
      expect(find.byKey(const Key('lab_board')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: '$lang/06');
      await capture(tester, key, lang, '06_menu_daily_lab');
      await tester.pumpWidget(const SizedBox());
    },
    // G15: the AI's spread tree with a node selected (its price and effect on the right)
    '07_ai_spread_tree': (tester, lang) async {
      final c = rogueMidGame();
      c.state.globalVars.points = 400;
      for (final id in ['g_rep_1', 'g_rep_2', 'g_rep_3', 'g_ste_1', 'g_ste_2']) {
        c.buyAbility(id);
      }
      c.state.globalVars.points = 120;
      await icons(tester);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: app(lang, Scaffold(body: live(c, () => AiScreen(controller: c, initialTab: 1, onClose: () {}))))));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.byKey(const Key('node_g_rep_4')));
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.takeException(), isNull, reason: '$lang/07');
      await capture(tester, key, lang, '07_ai_spread_tree');
      await tester.pumpWidget(const SizedBox());
    },
    // G15: the rescuer's isolation tab: the continent cards with the one-time payment, one continent already cut
    '08_isolation': (tester, lang) async {
      final c = rescuerMidGame();
      c.state.globalVars.points = 90;
      final europe = [for (final r in c.state.regions.values) if (r.continent == 'europe') r.id];
      expect(europe, isNotEmpty);
      c.setIsolation(continent: 'europe', channel: 'fibre', on: true);
      await icons(tester);
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: app(lang, Scaffold(body: live(c, () => ControlScreen(controller: c, initialTab: 1, onClose: () {}))))));
      await tester.pump(const Duration(milliseconds: 800));
      expect(tester.takeException(), isNull, reason: '$lang/08');
      await capture(tester, key, lang, '08_isolation');
      await tester.pumpWidget(const SizedBox());
    },
  };

  for (final lang in langs) {
    for (final entry in scenes.entries) {
      final id = entry.key.substring(0, 2);
      testWidgets('store shot $lang/${entry.key}', skip: !enabled || (only.isNotEmpty && !only.contains(id)), (tester) async {
        if (!await loadFonts()) return markTestSkipped('no system font with Arabic');
        tester.view.physicalSize = spec.$1;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        SharedPreferences.setMockInitialValues({});
        ProgressService.instance.resetForTests();
        AdsHub.service = FakeAdService();
        WorldImage.enabled = true;
        await entry.value(tester, lang);
      });
    }
  }
}
