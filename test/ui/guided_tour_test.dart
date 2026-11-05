import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/match_save.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/ai_screen.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/widgets/guided_tour.dart';
import 'package:zerooversight/ui/widgets/region_sheet.dart';

/// G11f: "Learn" - a guided free-play match of nine hints that follow the real screens, skippable, in the three languages;
/// it costs no energy, is never saved, and pays nothing.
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

  MatchController controller({bool learn = true}) {
    final c = MatchController(
      scenarioId: 'free_rogue',
      difficulty: 'normal',
      seed: 5,
      config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'),
      learn: learn,
    )..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(1);
    return c;
  }

  Future<void> pumpMatch(WidgetTester tester, MatchController c, {bool learn = true, String locale = 'en'}) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, learn: learn, startSequence: false, askStartRegion: false),
      ),
    );
    await frames(tester);
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
  }

  testWidgets('the nine steps follow the real screens; finishing resumes the match at its speed', (tester) async {
    final c = controller();
    await pumpMatch(tester, c);

    expect(find.byKey(const Key('tour_card')), findsOneWidget);
    expect(find.textContaining('current day out of 240'), findsOneWidget);
    expect(find.text('1 of 9'), findsOneWidget);
    expect(c.speed, 0, reason: 'the match waits while the tour talks');

    await next(tester);
    expect(find.textContaining('your points'), findsOneWidget);
    await next(tester);
    expect(find.textContaining('humans and their countermeasures'), findsOneWidget);
    await next(tester);
    expect(find.textContaining('Tap any country'), findsOneWidget);

    // step 4 waits for a tap on the map; going on without one opens a country sheet for step 5
    await next(tester);
    expect(find.textContaining('the country\'s state'), findsOneWidget);
    expect(find.byType(RegionSheet), findsOneWidget);

    await next(tester);
    expect(find.textContaining('Open the AI screen'), findsOneWidget);
    expect(find.byType(RegionSheet), findsNothing, reason: 'the sheet closes so the bottom bar can be shown');

    // the player taps the AI button: the tour moves on by itself and stays above the new screen
    await tester.tap(find.byKey(const Key('btn_ai')));
    await frames(tester);
    expect(find.byType(AiScreen), findsOneWidget);
    expect(find.textContaining('Each node is an ability'), findsOneWidget);
    expect(find.byKey(const Key('tour_card')), findsOneWidget);

    await next(tester);
    expect(find.textContaining('Close the screen'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ai_close')));
    await frames(tester);
    expect(find.byType(AiScreen), findsNothing);
    expect(find.textContaining('basics'), findsOneWidget);
    expect(find.text('9 of 9'), findsOneWidget);
    expect(find.byKey(const Key('tour_skip')), findsNothing, reason: 'nothing to skip at the last step');

    await next(tester); // "Start playing"
    expect(find.byKey(const Key('tour_card')), findsNothing);
    expect(c.speed, 1, reason: 'the match goes on at the speed it had');
    c.setSpeed(0); // stop the day timer before the test ends
    await leave(tester);
  });

  testWidgets('Skip ends the tour at once and the match resumes', (tester) async {
    final c = controller();
    await pumpMatch(tester, c);
    expect(c.speed, 0);
    await tester.tap(find.byKey(const Key('tour_skip')));
    await frames(tester);
    expect(find.byKey(const Key('tour_card')), findsNothing);
    expect(c.speed, 1);
    c.setSpeed(0);
    await leave(tester);
  });

  testWidgets('a normal match (not Learn) has no hints at all', (tester) async {
    final c = controller(learn: false);
    await pumpMatch(tester, c, learn: false);
    expect(find.byKey(const Key('tour_card')), findsNothing);
    expect(c.speed, 1);
    c.setSpeed(0);
    await leave(tester);
  });

  testWidgets('the steps wait for what the player does: a tap on a country, opening and closing the AI screen', (tester) async {
    var done = false;
    final t = GuidedTourController(onFinished: (_) => done = true);
    expect(t.step.id, 'day');
    t.regionTapped();
    expect(t.step.id, 'day', reason: 'a region tap only counts on the region step');
    for (var i = 0; i < 3; i++) {
      t.next();
    }
    expect(t.step.id, 'region');
    t.aiOpened();
    expect(t.step.id, 'region');
    t.regionTapped();
    expect(t.step.id, 'region_sheet');
    t.next();
    expect(t.step.id, 'ai_button');
    t.aiClosed();
    expect(t.step.id, 'ai_button');
    t.aiOpened();
    expect(t.step.id, 'ai_nodes');
    t.next();
    expect(t.step.id, 'ai_close');
    t.aiClosed();
    expect(t.step.id, 'finish');
    expect(t.isLast, isTrue);
    t.next();
    expect(done, isTrue);
    expect(t.finished, isTrue);
  });

  testWidgets('Learn is never saved: no match to continue appears', (tester) async {
    final c = controller()..setSpeed(0);
    await c.saveNow();
    expect(await MatchSaveStore.load(), isNull);
    final normal = controller(learn: false)..setSpeed(0);
    await normal.saveNow();
    expect(await MatchSaveStore.load(), isNotNull);
    await MatchSaveStore.clear();
  });

  testWidgets('the result of a Learn match pays no research and unlocks nothing', (tester) async {
    final c = controller()..setSpeed(0);
    final p = ProgressService.instance..resetForTests();
    final before = p.research;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: MatchResultScreen(scenarioId: 'free_rogue', difficulty: 'normal', endingId: 'win', finalState: c.state, learn: true),
      ),
    );
    await frames(tester);
    expect(p.research, before);
    expect(p.rescuerUnlocked, isFalse);
    expect(p.totalWins, 0);
    await leave(tester);
  });

  testWidgets('Arabic and Turkish: the hints are translated, with Latin digits', (tester) async {
    final c = controller();
    await pumpMatch(tester, c, locale: 'ar');
    expect(find.textContaining('اليوم الحالي من 240'), findsOneWidget);
    expect(find.text('1 من 9'), findsOneWidget);
    await leave(tester);
    await pumpMatch(tester, controller(), locale: 'tr');
    expect(find.textContaining('240 günün'), findsOneWidget);
    expect(find.text('Geç'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('the menu Learn button opens the chooser, and its AI card a Learn match without touching the energy', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final p = ProgressService.instance..resetForTests();
    p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const HomeScreen(),
    ));
    await frames(tester);
    await tester.tap(find.byKey(const Key('menu_learn')));
    await frames(tester);
    await tester.tap(find.byKey(const Key('learn_card_ai'))); // G11n: Learn first asks which lesson; the first card is this one
    await frames(tester);
    final screen = tester.widget<MatchScreen>(find.byType(MatchScreen));
    expect(screen.learn, isTrue);
    expect(screen.scenarioId, 'free_rogue');
    expect(screen.setup!.aiTypeId, 'chat');
    expect(p.energy.current(DateTime.now()), 3, reason: 'Learn costs no energy');
    await tester.pumpWidget(const SizedBox());
  });
}
