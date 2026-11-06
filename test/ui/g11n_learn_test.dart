import 'dart:convert';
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
import 'package:zerooversight/services/match_save.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/learn_chooser.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';
import 'package:zerooversight/ui/widgets/guided_tour.dart';
import 'package:zerooversight/ui/widgets/region_sheet.dart';

/// G11n: "Learn" is two lessons (the AI and the rescuer): the chooser, the nine hints of the rescuer's lesson on a seeded match,
/// the one-time "The rescuer is open" window, and Arabic pictures (docs/ref/g11n_learn_*_ar.png).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
    await GameRepository.instance.loadAll();
  });

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  void screen(WidgetTester tester, {Size size = const Size(1280, 720)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget app(Widget home, {String locale = 'en', String? fontFamily}) {
    final base = AppTheme.darkTheme;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: fontFamily == null ? base : base.copyWith(textTheme: base.textTheme.apply(fontFamily: fontFamily)),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  /// The seeded rescuer match of the lesson (the screen chooses the base itself).
  MatchController rescuer({bool learn = true}) {
    final c = MatchController(
      scenarioId: 'free_rescuer',
      difficulty: 'normal',
      seed: RescuerLesson.seed,
      config: NewGameConfig(role: 'rescuer', aiName: 'Agency'),
      learn: learn,
    )..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    if (!learn) {
      c.chooseStartRegion(RescuerLesson.baseRegionId);
      c.setSpeed(1);
    }
    return c;
  }

  Future<void> pumpLesson(WidgetTester tester, MatchController c, {String locale = 'en', bool learn = true, String? fontFamily}) async {
    await tester.pumpWidget(app(
      MatchScreen(
        scenarioId: c.scenarioId,
        difficulty: 'normal',
        controller: c,
        learn: learn,
        learnLesson: LearnLesson.rescuer,
        startSequence: false,
        askStartRegion: false,
      ),
      locale: locale,
      fontFamily: fontFamily,
    ));
    await frames(tester);
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
  }

  String cardText(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('tour_text'))).data!;

  Future<void> goHome(WidgetTester tester) async {
    final p = ProgressService.instance..resetForTests();
    p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    await tester.pumpWidget(app(const HomeScreen()));
    await frames(tester);
  }

  group('the lesson chooser', () {
    testWidgets('Learn opens two big equal cards: the AI and the rescuer', (tester) async {
      screen(tester);
      await goHome(tester);
      await tester.tap(find.byKey(const Key('menu_learn')));
      await frames(tester);
      expect(find.byType(LearnChooserScreen), findsOneWidget);
      final ai = find.byKey(const Key('learn_card_ai'));
      final rs = find.byKey(const Key('learn_card_rescuer'));
      expect(ai, findsOneWidget);
      expect(rs, findsOneWidget);
      expect(tester.getSize(ai), tester.getSize(rs));
      expect(find.text('The AI'), findsOneWidget);
      expect(find.text('The rescuer'), findsOneWidget);
      expect(find.byType(MatchScreen), findsNothing, reason: 'nothing starts until a card is tapped');
      await leave(tester);
    });

    testWidgets('the first card is the AI lesson exactly as before: free_rogue, the first type, Normal, no energy', (tester) async {
      screen(tester);
      await goHome(tester);
      final p = ProgressService.instance;
      await tester.tap(find.byKey(const Key('menu_learn')));
      await frames(tester);
      await tester.tap(find.byKey(const Key('learn_card_ai')));
      await frames(tester);
      final m = tester.widget<MatchScreen>(find.byType(MatchScreen));
      expect(m.learn, isTrue);
      expect(m.learnLesson, LearnLesson.ai);
      expect(m.scenarioId, 'free_rogue');
      expect(m.setup!.aiTypeId, 'chat');
      expect(find.byKey(const Key('welcome_card')), findsOneWidget, reason: 'the AI lesson begins as it always did');
      expect(p.energy.current(DateTime.now()), 3, reason: 'Learn costs no energy');
      await leave(tester);
    });

    testWidgets('the second card starts the rescuer lesson although the role is locked, and does not unlock it', (tester) async {
      screen(tester);
      await goHome(tester);
      final p = ProgressService.instance;
      expect(p.rescuerUnlocked, isFalse);
      await tester.tap(find.byKey(const Key('menu_learn')));
      await frames(tester);
      await tester.tap(find.byKey(const Key('learn_card_rescuer')));
      await frames(tester);
      final m = tester.widget<MatchScreen>(find.byType(MatchScreen));
      expect(m.learn, isTrue);
      expect(m.learnLesson, LearnLesson.rescuer);
      expect(m.scenarioId, 'free_rescuer');
      expect(m.seed, RescuerLesson.seed);
      expect(find.byKey(const Key('tour_card')), findsOneWidget);
      expect(find.text('1 of 9'), findsOneWidget);
      expect(p.rescuerUnlocked, isFalse);
      expect(p.energy.current(DateTime.now()), 3, reason: 'a lesson costs no energy');
      expect(find.byKey(const Key('topbar_authority')), findsOneWidget, reason: 'the lesson is a rescuer match');
      await leave(tester);
    });
  });

  group('the rescuer lesson', () {
    test('it has 8 or 9 steps, each with a text in the three languages (Latin digits, no leftover placeholder)', () async {
      expect(kRescuerTourSteps.length, inInclusiveRange(8, 9));
      final ids = kRescuerTourSteps.map((s) => s.id).toSet();
      expect(ids.length, kRescuerTourSteps.length, reason: 'the ids are distinct');
      final seen = <String, Set<String>>{};
      for (final code in ['ar', 'tr', 'en']) {
        final l = await AppLocalizations.delegate.load(Locale(code));
        final texts = [
          l.learnRAuthority,
          l.learnRUnknown,
          l.learnRSend,
          l.learnRResult('X', '9'),
          l.learnRResultAny,
          l.learnRIsolate,
          l.learnRResponse,
          l.learnRDrain,
          l.learnRAi,
          l.learnRFinish,
          l.learnRBackToMenu,
          l.learnOpenTitle,
          l.learnOpenBody,
          l.learnOpenLearn,
          l.learnOpenPlay,
          l.learnChooserHint,
          l.learnCardAiTitle,
          l.learnCardAiBody,
          l.learnCardRescuerTitle,
          l.learnCardRescuerBody,
        ];
        for (final t in texts) {
          expect(t.trim(), isNotEmpty, reason: code);
          expect(RegExp(r'\{[a-zA-Z]+\}').hasMatch(t), isFalse, reason: '$code: $t');
          expect(RegExp('[٠-٩۰-۹]').hasMatch(t), isFalse, reason: '$code uses Latin digits: $t');
          seen.putIfAbsent(t, () => {}).add(code);
        }
      }
      for (final e in seen.entries) {
        expect(e.value.length, 1, reason: 'one text must not serve two languages: ${e.key}');
      }
    });

    testWidgets('stepping through all steps reaches the end; each step shows its text, and the screens open by themselves', (tester) async {
      screen(tester);
      final c = rescuer();
      await pumpLesson(tester, c);
      expect(c.baseRegionId, RescuerLesson.baseRegionId, reason: 'the lesson chose the base itself');
      expect(c.speed, 0, reason: 'the match waits while the lesson talks');

      // 1 authority: the chip of the top row
      expect(find.text('1 of 9'), findsOneWidget);
      expect(cardText(tester), contains('Authority is your power'));
      expect(find.byKey(const Key('topbar_authority')), findsOneWidget);
      expect(tourRectOfAny(tester.element(find.byKey(const Key('tour_card'))), kRescuerTourSteps[0].candidates), isNotNull);

      // 2 an unknown country: its sheet is open and says ???
      await next(tester);
      expect(find.text('2 of 9'), findsOneWidget);
      expect(cardText(tester), contains('???'));
      expect(find.byType(RegionSheet), findsOneWidget);
      final unknownId = c.selectedRegionId!;
      expect(c.state.regions[unknownId]!.isRevealed, isFalse);

      // 3 send a team: the Control screen opens on Operations; the step waits for the team to be sent
      await next(tester);
      expect(find.text('3 of 9'), findsOneWidget);
      expect(find.byType(RegionSheet), findsNothing);
      expect(find.byType(ControlScreen), findsOneWidget);
      expect(find.byKey(const Key('ops_tab')), findsOneWidget);
      expect(find.byKey(const Key('drag_team_0')), findsOneWidget);
      expect(cardText(tester), contains('Operations'));
      expect(tourRectOfAny(tester.element(find.byKey(const Key('tour_card'))), kRescuerTourSteps[2].candidates), isNotNull, reason: 'the ring is on the team');
      final target = c.state.regions.values.firstWhere((r) => !r.isRevealed).id;
      await tester.tap(find.byKey(Key('send_$target')));
      await frames(tester);

      // 4 the result: days passed, the country is known, the screens are closed
      expect(find.text('4 of 9'), findsOneWidget);
      expect(c.state.regions[target]!.isRevealed, isTrue, reason: 'the team investigated it');
      expect(c.teams.every((t) => t.isIdle), isTrue);
      expect(find.byType(ControlScreen), findsNothing);
      expect(cardText(tester), contains(MatchController.regionNameFor(target, 'en')));
      expect(cardText(tester), contains('days later'));

      // 5 isolation: the Isolate tab with the continent cards and their switches and prices
      await next(tester);
      expect(find.text('5 of 9'), findsOneWidget);
      expect(find.byKey(const Key('continent_cuts')), findsOneWidget);
      expect(find.byKey(const Key('cut_europe_fibre')), findsOneWidget);
      expect(find.byKey(const Key('cut_europe_cable')), findsOneWidget);
      expect(find.byKey(const Key('cut_europe_sat')), findsOneWidget);
      expect(cardText(tester), contains('one-time price'));

      // 6 the response tab, on the same screen
      await next(tester);
      expect(find.text('6 of 9'), findsOneWidget);
      expect(find.byType(ControlScreen), findsOneWidget);
      expect(find.byKey(const Key('continent_cuts')), findsNothing);
      expect(cardText(tester), contains('Response tab'));

      // 7 what drains authority: the World screen, its authority column
      await next(tester);
      expect(find.text('7 of 9'), findsOneWidget);
      expect(find.byType(ControlScreen), findsNothing);
      expect(find.byType(RescuerWorldScreen), findsOneWidget);
      expect(find.byKey(const Key('rworld_authority')), findsOneWidget);
      expect(find.byKey(const Key('drain_attention')), findsOneWidget);

      // 8 the AI tab of the World screen: what is known, the expected time
      await next(tester);
      expect(find.text('8 of 9'), findsOneWidget);
      expect(find.byKey(const Key('rworld_ai_eta')), findsOneWidget);
      expect(cardText(tester), contains('expected time'));

      // 9 the end: "Back to the menu"
      await next(tester);
      expect(find.text('9 of 9'), findsOneWidget);
      expect(find.byType(RescuerWorldScreen), findsNothing);
      expect(find.text('Back to the menu'), findsOneWidget);
      expect(find.byKey(const Key('tour_skip')), findsNothing);
      await next(tester);
      expect(find.byKey(const Key('tour_card')), findsNothing);
      expect(tester.takeException(), isNull);
      c.setSpeed(0);
      await leave(tester);
    });

    testWidgets('going on without sending a team still gives the result: the lesson sends one itself', (tester) async {
      screen(tester);
      final c = rescuer();
      await pumpLesson(tester, c);
      await next(tester); // 2
      await next(tester); // 3
      expect(c.teams.every((t) => t.isIdle), isTrue);
      await next(tester); // 4
      expect(find.text('4 of 9'), findsOneWidget);
      expect(c.state.regions.values.where((r) => r.isRevealed).length, greaterThan(2), reason: 'an investigated country is known now');
      expect(c.teams.every((t) => t.isIdle), isTrue);
      expect(tester.takeException(), isNull);
      c.setSpeed(0);
      await leave(tester);
    });

    testWidgets('the Send step also moves on when a team is dragged onto a country', (tester) async {
      screen(tester);
      final c = rescuer();
      await pumpLesson(tester, c);
      await next(tester); // 2
      await next(tester); // 3
      // the first country of the list, the one nearest to the team's card
      final drop = find.byWidgetPredicate((w) => w.key is ValueKey<String> && (w.key! as ValueKey<String>).value.startsWith('drop_')).first;
      final target = ((tester.widget(drop).key!) as ValueKey<String>).value.substring('drop_'.length);
      final from = tester.getCenter(find.byKey(const Key('drag_team_0')));
      final to = tester.getCenter(drop);
      final g = await tester.startGesture(from);
      await tester.pump(const Duration(milliseconds: 100));
      await g.moveTo(to);
      await tester.pump(const Duration(milliseconds: 100));
      await g.up();
      await frames(tester);
      expect(find.text('4 of 9'), findsOneWidget);
      expect(c.state.regions[target]!.isRevealed, isTrue);
      c.setSpeed(0);
      await leave(tester);
    });

    testWidgets('Skip lands on the map of the same match and the match goes on', (tester) async {
      screen(tester);
      final c = rescuer();
      await pumpLesson(tester, c);
      await next(tester); // the country sheet opens
      await tester.tap(find.byKey(const Key('tour_skip')));
      await frames(tester);
      expect(find.byKey(const Key('tour_card')), findsNothing);
      expect(find.byType(RegionSheet), findsNothing, reason: 'the sheet closes with the lesson');
      expect(c.speed, 1);
      c.setSpeed(0);
      await leave(tester);
    });

    testWidgets('Arabic and Turkish: the cards are translated', (tester) async {
      screen(tester);
      final c = rescuer();
      await pumpLesson(tester, c, locale: 'ar');
      expect(find.text('1 من 9'), findsOneWidget);
      expect(find.textContaining('السلطة هي قدرتك'), findsOneWidget);
      await next(tester);
      expect(find.textContaining('؟؟؟'), findsWidgets);
      c.setSpeed(0);
      await leave(tester);
      final t = rescuer();
      await pumpLesson(tester, t, locale: 'tr');
      expect(find.textContaining('Otorite'), findsOneWidget);
      expect(find.text('Geç'), findsOneWidget);
      t.setSpeed(0);
      await leave(tester);
    });

    testWidgets('a lesson never saves, pays or unlocks anything, and offers no ad', (tester) async {
      screen(tester);
      final p = ProgressService.instance..resetForTests();
      final before = (p.research, p.totalWins, p.rescuerUnlocked, p.unlockedAiTypes.length, p.unlockedScenarios.length, p.rescuerIntroShown);
      final c = rescuer();
      await pumpLesson(tester, c);
      for (var i = 0; i < 9; i++) {
        await next(tester);
      }
      await c.saveNow();
      expect(await MatchSaveStore.load(), isNull, reason: 'a lesson is never saved');
      final after = (p.research, p.totalWins, p.rescuerUnlocked, p.unlockedAiTypes.length, p.unlockedScenarios.length, p.rescuerIntroShown);
      expect(after, before);
      for (final hook in const ['intel_report', 'research_boost', 'quick_response', 'delay_opponent', 'extra_team']) {
        expect(c.adBlock(hook), isNotNull, reason: 'no ad hook in a lesson: $hook');
      }
      c.setSpeed(0);
      await leave(tester);
    });
  });

  group('no hint in a normal match', () {
    testWidgets('a normal rescuer match shows no tour card, not even after opening the Control and World screens', (tester) async {
      screen(tester);
      final c = rescuer(learn: false);
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await frames(tester);
      expect(find.byKey(const Key('tour_card')), findsNothing);
      expect(c.speed, 1, reason: 'nobody paused the match');
      await tester.tap(find.byKey(const Key('btn_ai')));
      await frames(tester);
      expect(find.byType(ControlScreen), findsOneWidget);
      expect(find.byKey(const Key('tour_card')), findsNothing);
      await tester.tap(find.byKey(const Key('ai_close')));
      await frames(tester);
      await tester.tap(find.byKey(const Key('btn_world')));
      await frames(tester);
      expect(find.byType(RescuerWorldScreen), findsOneWidget);
      expect(find.byKey(const Key('tour_card')), findsNothing);
      c.setSpeed(0);
      await leave(tester);
    });

    testWidgets('a normal rescuer match that opens the Control screen starts on the first tab, as before', (tester) async {
      screen(tester);
      final c = rescuer(learn: false);
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await frames(tester);
      await tester.tap(find.byKey(const Key('btn_ai')));
      await frames(tester);
      expect(find.byKey(const Key('control_info')), findsOneWidget);
      c.setSpeed(0);
      await leave(tester);
    });
  });

  group('the first-open window of the rescuer', () {
    Future<void> pumpWizard(WidgetTester tester) async {
      await tester.pumpWidget(app(const NewGameScreen(seed: 5)));
      await frames(tester);
    }

    testWidgets('it shows once when the role card is first opened with the rescuer unlocked, and never again', (tester) async {
      screen(tester);
      SharedPreferences.setMockInitialValues({});
      final p = ProgressService.instance..resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      await p.unlock('role:rescuer');
      expect(p.rescuerIntroShown, isFalse);

      await pumpWizard(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsOneWidget);
      expect(find.text('The rescuer is open'), findsOneWidget);
      expect(find.text('The agency advises a short lesson first.'), findsOneWidget);
      expect(find.text('Learn'), findsOneWidget);
      expect(find.text('Play directly'), findsOneWidget);
      expect(p.rescuerIntroShown, isTrue, reason: 'marked the moment it opens');

      await tester.tap(find.byKey(const Key('rescuer_intro_play')));
      await frames(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsNothing);
      expect(find.byType(NewGameScreen), findsOneWidget, reason: 'Play directly just closes it');

      // the second time the role card opens: nothing
      await leave(tester);
      await pumpWizard(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsNothing);
      await leave(tester);
    });

    testWidgets('the flag survives a restart; an old save without it shows the window once; a locked role shows nothing', (tester) async {
      screen(tester);
      SharedPreferences.setMockInitialValues({});
      final p = ProgressService.instance..resetForTests();
      await p.unlock('role:rescuer');
      await p.markRescuerIntroShown();
      p.resetForTests(); // the app is closed ...
      expect(p.rescuerIntroShown, isFalse);
      await p.init(); // ... and opened again
      expect(p.rescuerUnlocked, isTrue);
      expect(p.rescuerIntroShown, isTrue, reason: 'it was saved');
      expect(p.rescuerIntroDue, isFalse);

      final old = jsonEncode({'research': 5, 'rescuerUnlocked': true}); // a save from before this field existed
      SharedPreferences.setMockInitialValues({'zero_oversight_progress_v2': old});
      p.resetForTests();
      await p.init();
      expect(p.rescuerUnlocked, isTrue);
      expect(p.rescuerIntroShown, isFalse, reason: 'the safe default');
      expect(p.rescuerIntroDue, isTrue);

      SharedPreferences.setMockInitialValues({});
      p.resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      await pumpWizard(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsNothing, reason: 'the role is still locked');
      expect(p.rescuerIntroShown, isFalse);
      await leave(tester);
    });

    testWidgets('the Learn button starts the rescuer lesson', (tester) async {
      screen(tester);
      SharedPreferences.setMockInitialValues({});
      final p = ProgressService.instance..resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      await p.unlock('role:rescuer');
      await pumpWizard(tester);
      await tester.tap(find.byKey(const Key('rescuer_intro_learn')));
      await frames(tester);
      final m = tester.widget<MatchScreen>(find.byType(MatchScreen));
      expect(m.learn, isTrue);
      expect(m.learnLesson, LearnLesson.rescuer);
      expect(find.byKey(const Key('tour_card')), findsOneWidget);
      expect(p.energy.current(DateTime.now()), 3, reason: 'the lesson is free');
      await leave(tester);
    });

    testWidgets('it appears in Arabic and Turkish too', (tester) async {
      screen(tester);
      for (final (code, title) in [('ar', 'المنقذ مفتوح الآن'), ('tr', 'Kurtarıcı açıldı')]) {
        SharedPreferences.setMockInitialValues({});
        final p = ProgressService.instance..resetForTests();
        p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
        await p.unlock('role:rescuer');
        await tester.pumpWidget(app(const NewGameScreen(seed: 5), locale: code));
        await frames(tester);
        expect(find.text(title), findsOneWidget, reason: code);
        await leave(tester);
      }
    });
  });

  group('golden pictures (Arabic)', () {
    Future<bool> loadFonts() async {
      final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
      if (fontFile.path.isEmpty) return false;
      await (FontLoader('G11nArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
      final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
      if (icons.existsSync()) {
        await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
      }
      return true;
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

    testWidgets('the lesson chooser', (tester) async {
      if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
      screen(tester, size: const Size(1140, 540));
      await tester.runAsync(() => SvgIcons.preload(['tab_ai', 'tab_control']));
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: app(const LearnChooserScreen(), locale: 'ar', fontFamily: 'G11nArabic')));
      await frames(tester);
      await capture(tester, key, 'docs/ref/g11n_learn_chooser_ar.png');
      await leave(tester);
    });

    testWidgets('two steps of the rescuer lesson: sending a team, and the isolation cards', (tester) async {
      if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
      screen(tester, size: const Size(1140, 540));
      await tester.runAsync(() => SvgIcons.preload(['tab_control', 'tab_isolate', 'tab_response', 'tab_ops', 'cable', 'satellite', 'authority', 'globe', 'points']));
      final c = rescuer();
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(
        key: key,
        child: app(
          MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, learn: true, learnLesson: LearnLesson.rescuer, startSequence: false, askStartRegion: false),
          locale: 'ar',
          fontFamily: 'G11nArabic',
        ),
      ));
      await frames(tester);
      await next(tester); // 2
      await next(tester); // 3: send a team
      await capture(tester, key, 'docs/ref/g11n_learn_step_send_ar.png');
      await next(tester); // 4
      await next(tester); // 5: isolation
      expect(find.byKey(const Key('continent_cuts')), findsOneWidget);
      await capture(tester, key, 'docs/ref/g11n_learn_step_isolate_ar.png');
      c.setSpeed(0);
      await leave(tester);
    });
  });
}
