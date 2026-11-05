import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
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
import 'package:zerooversight/services/region_edge.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';

/// G11c: the start sequence (menu, role, type, difficulty, name, lab, empty map, welcome, country choice) and its helpers.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  /// Route animations need a frame to start and time to finish; pumpAndSettle never ends with the map animating.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget app(Widget home, {String lang = 'ar'}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  group('AI names', () {
    test('typed names are cleaned: letters of any script, digits, spaces and hyphens; at most 16 characters', () {
      expect(AiNames.sanitize('  Kalyn   27 '), 'Kalyn 27');
      expect(AiNames.sanitize('مرحبا!@#\$%^&*()_+ عالم'), 'مرحبا عالم');
      expect(AiNames.sanitize('Güneş-İ<script>'), 'Güneş-İscript');
      expect(AiNames.sanitize('x' * 40).length, 16);
      expect(AiNames.sanitize('!!!'), '');
      expect(AiNames.sanitize('a b c d e f g h i j k l m n o p').length, lessThanOrEqualTo(16));
    });

    test('random names come from the data syllables, are short, stable per seed and varied across seeds', () {
      final parts = (GameRepository.instance.aiTypesRaw['nameParts'] as Map).cast<String, dynamic>();
      final seen = <String>{};
      for (var seed = 0; seed < 40; seed++) {
        final n = AiNames.random(parts, seed);
        expect(n, AiNames.random(parts, seed));
        expect(n.length, lessThanOrEqualTo(AiNames.maxLength));
        expect(AiNames.sanitize(n), n, reason: 'a random name survives the cleaning');
        seen.add(n);
      }
      expect(seen.length, greaterThan(25));
    });
  });

  group('region edge', () {
    test('every country has a best and a worst metric that differ, and a balanced one is neutral', () {
      final regions = GameRepository.instance.regionsData.map(RegionState.fromJson).toList();
      var neutral = 0;
      for (final r in regions) {
        final e = RegionEdge.of(r, regions);
        expect(e.pro, isNot(e.con));
        expect(e.proScore, greaterThanOrEqualTo(0));
        if (e.isNeutral) neutral++;
      }
      expect(neutral, lessThan(regions.length ~/ 2), reason: 'most countries have a real edge');
      // a country that is best at infrastructure shows it
      final top = regions.reduce((a, b) => a.compute >= b.compute ? a : b);
      expect(RegionEdge.of(top, regions).proScore, greaterThan(1.0));
    });
  });

  group('progress: what is unlocked', () {
    test('only the first type is open at the start; the rest open by hand in test builds and persist', () async {
      SharedPreferences.setMockInitialValues({});
      final p = ProgressService.instance..resetUnlocksForTests();
      expect(p.isAiTypeUnlocked('chat'), isTrue);
      expect(p.isAiTypeUnlocked('finance'), isFalse);
      expect(p.rescuerUnlocked, isFalse);
      expect(p.isLabOptionOwned('lab_l1'), isFalse);
      await p.unlockEverythingForTests(['chat', 'finance'], ['lab_l1']);
      expect(p.isAiTypeUnlocked('finance'), isTrue);
      expect(p.rescuerUnlocked, isTrue);
      expect(p.isLabOptionOwned('lab_l1'), isTrue);
      await p.init(); // reads what was saved
      expect(p.isAiTypeUnlocked('finance'), isTrue);
      expect(p.isLabOptionOwned('lab_l1'), isTrue);
    });
  });

  testWidgets('menu: six buttons, Play opens the start sequence, Learn and Progress are not open yet', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const HomeScreen()));
    await tester.pump();
    for (final k in ['menu_play', 'menu_learn', 'menu_scenarios', 'menu_lab', 'menu_progress', 'menu_settings']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('menu_continue')), findsNothing, reason: 'no saved match yet');
    expect(tester.widget<OutlinedButton>(find.descendant(of: find.byKey(const Key('menu_learn')), matching: find.byType(OutlinedButton))).onPressed, isNull);
    await tester.tap(find.byKey(const Key('menu_play')));
    await tester.pumpAndSettle();
    expect(find.byType(NewGameScreen), findsOneWidget);
  });

  group('the start sequence wizard', () {
    Future<NewGameConfig?> run(WidgetTester tester, Future<void> Function() script, {String lang = 'ar', bool unlocked = false}) async {
      phone(tester);
      SharedPreferences.setMockInitialValues({});
      ProgressService.instance.resetUnlocksForTests();
      if (unlocked) {
        await ProgressService.instance.unlockEverythingForTests(
          [for (final t in GameRepository.instance.aiTypes) t['id'] as String],
          [for (final o in GameRepository.instance.labOptions) o['id'] as String],
        );
      }
      NewGameConfig? out;
      await tester.pumpWidget(app(NewGameScreen(seed: 5, openMatch: (c) => out = c), lang: lang));
      await tester.pump();
      await script();
      return out;
    }

    Future<void> next(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('setup_next')));
      await tester.pump();
    }

    testWidgets('a new player: the AI role with the first type, Normal, a random name, no lab picks', (tester) async {
      final cfg = await run(tester, () async {
        // the rescuer is locked: the card says how it opens and tapping it changes nothing
        expect(find.text('يُفتح بأول فوز أو 3 إعلانات'), findsOneWidget);
        await tester.tap(find.byKey(const Key('role_rescuer')));
        await tester.pump();
        await next(tester); // -> type
        expect(find.byKey(const Key('type_chat')), findsOneWidget);
        await tester.tap(find.byKey(const Key('type_swarm')));
        await tester.pump();
        await next(tester); // -> difficulty
        await next(tester); // -> name
        await next(tester); // -> lab
        expect(find.byKey(const Key('lab_slot_launch')), findsOneWidget);
        expect(find.byKey(const Key('lab_borrow')), findsOneWidget);
        await tester.tap(find.byKey(const Key('lab_opt_lab_l1')));
        await tester.pump();
        expect(find.byKey(const Key('setup_start')), findsOneWidget);
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg, isNotNull);
      expect(cfg!.role, 'rogue_ai');
      expect(cfg.aiTypeId, 'chat', reason: 'the locked swarm type could not be picked');
      expect(cfg.difficulty, 'normal');
      expect(cfg.aiName, isNotEmpty);
      expect(cfg.aiName.length, lessThanOrEqualTo(16));
      expect(cfg.labPicks, isEmpty, reason: 'an option that is not owned cannot be taken');
      expect(cfg.scenarioId, 'free_rogue');
    });

    testWidgets('everything open: swarm, Expert, a typed name, one option per slot (a second pick in a slot replaces)', (tester) async {
      final cfg = await run(tester, unlocked: true, () async {
        await next(tester); // role stays the AI
        await tester.tap(find.byKey(const Key('type_swarm')));
        await tester.pump();
        await next(tester);
        await tester.tap(find.byKey(const Key('diff_expert')));
        await tester.pump();
        await next(tester);
        await tester.enterText(find.byKey(const Key('name_field')), '  Nova!!  9 ');
        await tester.pump();
        expect((tester.widget<TextField>(find.byKey(const Key('name_field')))).controller!.text, 'Nova 9');
        await next(tester);
        await tester.tap(find.byKey(const Key('lab_opt_lab_l1')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lab_opt_lab_l3')));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lab_opt_lab_e2')));
        await tester.pump();
        expect(find.text('2 من 5'), findsOneWidget);
        await tester.tap(find.byKey(const Key('lab_opt_lab_e2')));
        await tester.pump();
        expect(find.text('1 من 5'), findsOneWidget, reason: 'a second tap takes the pick back');
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg!.aiTypeId, 'swarm');
      expect(cfg.difficulty, 'expert');
      expect(cfg.aiName, 'Nova 9');
      expect(cfg.labPicks, {'launch': 'lab_l3'});
      final fx = cfg.labEffects(GameRepository.instance);
      expect(fx.freeFirstAbility, isTrue);
      expect(fx.startPointsAdd, 0);
    });

    testWidgets('the random button fills the name field with a clean name', (tester) async {
      final cfg = await run(tester, () async {
        await next(tester);
        await next(tester);
        await next(tester);
        await tester.tap(find.byKey(const Key('name_random')));
        await tester.pump();
        final text = (tester.widget<TextField>(find.byKey(const Key('name_field')))).controller!.text;
        expect(text, isNotEmpty);
        await next(tester);
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg!.aiName, isNotEmpty);
    });

    testWidgets('the rescuer: no type step, the name is the agency, the matching free scenario', (tester) async {
      final cfg = await run(tester, unlocked: true, () async {
        await tester.tap(find.byKey(const Key('role_rescuer')));
        await tester.pump();
        expect(find.byKey(const Key('step_type')), findsNothing);
        await next(tester); // difficulty
        await tester.tap(find.byKey(const Key('diff_hard')));
        await tester.pump();
        await next(tester); // name
        expect(find.byKey(const Key('agency_name')), findsOneWidget);
        expect(find.byKey(const Key('name_field')), findsNothing);
        await next(tester); // lab
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg!.isRescuer, isTrue);
      expect(cfg.scenarioId, 'free_rescuer');
      expect(cfg.difficulty, 'hard');
      expect(cfg.aiName, 'الهيئة');
    });

    testWidgets('English and Turkish show the wizard too', (tester) async {
      for (final lang in ['en', 'tr']) {
        await run(tester, lang: lang, () async {
          expect(find.byKey(const Key('role_rogue')), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    });
  });

  group('inside the match: empty map, welcome window, country choice, start', () {
    MatchController controller(String type, {bool rescuer = false}) {
      final c = MatchController(
        scenarioId: rescuer ? 'free_rescuer' : 'free_rogue',
        difficulty: 'normal',
        seed: 11,
        config: NewGameConfig(role: rescuer ? 'rescuer' : 'rogue_ai', aiTypeId: type, aiName: rescuer ? 'الهيئة' : 'Zevex-42'),
      )..init();
      return c;
    }

    testWidgets('the AI role: empty map -> welcome -> pick a country (edge line) -> start -> bottom bar and AI screen', (tester) async {
      phone(tester);
      await tester.runAsync(() => SvgIcons.preload([for (final a in GameRepository.instance.abilitiesForRole('rogue_ai')) a['id'] as String]));
      final c = controller('chat');
      addTearDown(c.dispose);
      await tester.pumpWidget(app(MatchScreen(scenarioId: 'free_rogue', difficulty: 'normal', controller: c, startSequence: true, introZoom: false)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // 1. the map is empty and the clock stands still
      WorldMapWidget map() => tester.widget<WorldMapWidget>(find.byType(WorldMapWidget));
      expect(map().regions.every((r) => !r.isRevealed && r.aiPresence == 0), isTrue);
      expect(c.speed, 0);
      expect(c.state.day, 0);

      // 2. the welcome window names the AI and its type
      expect(find.byKey(const Key('welcome_card')), findsOneWidget);
      expect(find.textContaining('Zevex-42'), findsOneWidget);
      await tester.tap(find.byKey(const Key('welcome_ok')));
      await settle(tester);
      expect(find.byKey(const Key('welcome_card')), findsNothing);

      // 3. the country choice card; tapping a country shows its edge and flaw in one line
      expect(find.byKey(const Key('start_choice_card')), findsOneWidget);
      expect(find.byKey(const Key('start_choice_confirm')), findsNothing);
      final amavi = c.state.regions['amavi']!;
      map().onRegionSelected!(amavi);
      await tester.pump();
      expect(find.byKey(const Key('start_choice_confirm')), findsOneWidget);
      expect(find.text('ابدأ هنا'), findsOneWidget);
      expect(find.textContaining('، لكن '), findsOneWidget, reason: 'the edge line: "<pro>, but <con>"');

      // 4. start: presence in the chosen country, news with the name, the match runs
      await tester.tap(find.byKey(const Key('start_choice_confirm')));
      await tester.pump();
      expect(c.state.baseRegionId, 'amavi');
      expect(c.state.regions['amavi']!.aiPresence, greaterThan(0));
      expect(c.latestNews!.text['en'], 'Zevex-42 begins in ${MatchController.regionNameFor('amavi', 'en')}');
      expect(map().regions.any((r) => r.isRevealed && r.aiPresence > 0), isTrue, reason: 'the map shows the world now');
      expect(c.speed, isNot(0));
      c.setSpeed(0);
      await tester.pump();

      // 5. the bottom bar of the AI role: three counters and the AI / world buttons
      expect(find.byKey(const Key('cell_breached')), findsOneWidget);
      expect(find.byKey(const Key('cell_selected')), findsOneWidget);
      expect(find.byKey(const Key('cell_contained')), findsOneWidget);
      expect(find.byKey(const Key('btn_ai')), findsOneWidget);
      expect(find.byKey(const Key('btn_world')), findsOneWidget);
      expect(find.byKey(const Key('btn_abilities')), findsNothing);
      expect(c.breachedCount, 1);
      await tester.tap(find.byKey(const Key('btn_ai')));
      await settle(tester);
      expect(find.byKey(const Key('ai_screen')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ai_close')));
      await settle(tester);
      expect(find.byKey(const Key('ai_screen')), findsNothing);
    });

    testWidgets('a swarm names its extra countries in the news and breaches all three', (tester) async {
      phone(tester);
      final c = controller('swarm');
      addTearDown(c.dispose);
      await tester.pumpWidget(app(MatchScreen(scenarioId: 'free_rogue', difficulty: 'normal', controller: c, startSequence: true, introZoom: false)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key('welcome_ok')));
      await settle(tester);
      tester.widget<WorldMapWidget>(find.byType(WorldMapWidget)).onRegionSelected!(c.state.regions['mitlan']!);
      await tester.pump();
      await tester.tap(find.byKey(const Key('start_choice_confirm')));
      await tester.pump();
      expect(c.state.startRegionIds.length, 3);
      expect(c.newsHistory.where((n) => n.kind == 'start').length, 3, reason: 'one headline each for the chosen country and the two it names');
      expect(c.breachedCount, 3);
      c.setSpeed(0);
      await tester.pump();
    });

    testWidgets('the rescuer of free play also gets the welcome window and then chooses the agency base', (tester) async {
      phone(tester);
      final c = controller('chat', rescuer: true);
      addTearDown(c.dispose);
      await tester.pumpWidget(app(MatchScreen(scenarioId: 'free_rescuer', difficulty: 'normal', controller: c, startSequence: true, introZoom: false, showTutorial: false)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('welcome_card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('welcome_ok')));
      await settle(tester);
      expect(find.byKey(const Key('start_choice_card')), findsOneWidget);
      tester.widget<WorldMapWidget>(find.byType(WorldMapWidget)).onRegionSelected!(c.state.regions['haldis']!);
      await tester.pump();
      await tester.tap(find.byKey(const Key('start_choice_confirm')));
      await tester.pump();
      expect(c.state.baseRegionId, 'haldis');
      c.setSpeed(0);
      await tester.pump();
    });
  });
}
