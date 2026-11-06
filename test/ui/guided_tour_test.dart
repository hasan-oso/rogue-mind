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
import 'package:zerooversight/ui/lesson/lesson.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11f / G12a: "Learn" basics: the lesson state machine (an action step moves on only with its condition, an explaining step only with
/// "Got it", the closing run), Learn is never saved and pays nothing, the menu opens the chooser, and a normal match has no lesson.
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

  LessonCtx ctxOf(MatchController c) => LessonCtx(c: c, tab: ValueNotifier<int>(0), showScreen: (s, {int tab = 0}) {}, closeScreens: () {}, focusOn: (_) {});

  testWidgets('the lesson state machine: Got it only on explaining steps, an action step only by its condition, then the closing run', (tester) async {
    final c = controller()..setSpeed(0);
    var flag = false;
    var finished = 0;
    var entered = <String>[];
    final plan = LessonPlan(kind: LearnLesson.ai, steps: [
      LessonStep(id: 'one', group: 1, text: (l, nf, x) => 'one', onEnter: (x) => entered.add('one')),
      LessonStep(id: 'two', group: 2, text: (l, nf, x) => 'two', done: (x) => flag, onEnter: (x) => entered.add('two')),
      LessonStep(id: 'three', group: 2, text: (l, nf, x) => 'three', onEnter: (x) => entered.add('three')),
    ]);
    expect(plan.groups, 2, reason: 'steps of one group share a number');
    final lesson = LessonController(plan: plan, ctx: ctxOf(c), onFinish: () => finished++);
    lesson.begin();
    expect(lesson.step.id, 'one');
    expect(lesson.groupNumber, 1);
    expect(c.speed, 0, reason: 'the match waits while a step is showing');

    lesson.poke();
    expect(lesson.step.id, 'one', reason: 'an explaining step does not move on by itself');
    lesson.gotIt();
    expect(lesson.step.id, 'two');
    expect(lesson.groupNumber, 2);

    lesson.gotIt();
    expect(lesson.step.id, 'two', reason: 'Got it does nothing on an action step');
    lesson.poke();
    expect(lesson.step.id, 'two', reason: 'the condition does not hold yet');
    flag = true;
    lesson.poke();
    expect(lesson.step.id, 'three', reason: 'the real change moved the step on');
    expect(lesson.groupNumber, 2);
    expect(lesson.isLast, isTrue);

    lesson.gotIt();
    expect(lesson.closing, isTrue);
    expect(finished, 1);
    lesson.gotIt();
    lesson.poke();
    expect(finished, 1, reason: 'the closing run starts once');
    expect(entered, ['one', 'two', 'three']);
    lesson.end();
    expect(lesson.ended, isTrue);
    c.setSpeed(0);
  });

  testWidgets('a step that waits for days runs the clock until its condition holds, then stops it and shows', (tester) async {
    final c = controller()..setSpeed(0);
    final plan = LessonPlan(kind: LearnLesson.ai, steps: [
      LessonStep(id: 'wait', group: 1, text: (l, nf, x) => 'wait', runUntil: (x) => x.c.state.day >= 2),
      LessonStep(id: 'end', group: 2, text: (l, nf, x) => 'end'),
    ]);
    final lesson = LessonController(plan: plan, ctx: ctxOf(c), onFinish: () {});
    lesson.begin();
    expect(lesson.pending, isTrue);
    expect(c.speed, 1, reason: 'the days pass');
    lesson.gotIt();
    expect(lesson.step.id, 'wait', reason: 'nothing is shown, nothing moves, until the days have passed');
    c.stepDay();
    lesson.poke();
    expect(lesson.pending, isTrue);
    c.stepDay();
    lesson.poke();
    expect(lesson.pending, isFalse);
    expect(c.speed, 0, reason: 'the clock stops when the step is shown');
    lesson.end();
  });

  testWidgets('only the country a step names counts for a touch on the map', (tester) async {
    final c = controller()..setSpeed(0);
    final plan = LessonPlan(kind: LearnLesson.ai, steps: [
      LessonStep(id: 'tap', group: 1, text: (l, nf, x) => 'tap', onlyRegion: (x) => 'amavi', done: (x) => x.pendingBase == 'amavi'),
      LessonStep(id: 'end', group: 2, text: (l, nf, x) => 'end'),
    ]);
    final lesson = LessonController(plan: plan, ctx: ctxOf(c), onFinish: () {});
    lesson.begin();
    expect(lesson.allowsRegion('amavi'), isTrue);
    expect(lesson.allowsRegion('lirren'), isFalse);
    lesson.advance();
    expect(lesson.allowsRegion('lirren'), isFalse, reason: 'a step with no country takes no map touch');
    lesson.end();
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

  testWidgets('the result of a Learn match pays no research and unlocks nothing, and shows no ad, share or replay', (tester) async {
    final c = controller()..setSpeed(0);
    final p = ProgressService.instance..resetForTests();
    final before = p.research;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: MatchResultScreen(scenarioId: 'free_rogue', difficulty: 'normal', endingId: 'win', finalState: c.state, learn: true, totalDays: 60),
      ),
    );
    await frames(tester);
    expect(p.research, before);
    expect(p.rescuerUnlocked, isFalse);
    expect(p.totalWins, 0);
    expect(find.byKey(const Key('result_replay')), findsNothing);
    expect(find.byKey(const Key('result_share')), findsNothing);
    expect(find.textContaining('/ 60'), findsNothing);
    expect(find.textContaining('60'), findsWidgets, reason: 'the result counts the lesson\'s 60 days, not 240');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a normal match (not Learn) has no lesson at all, and keeps its x2 / x4 buttons', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final c = controller(learn: false);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false),
    ));
    await frames(tester);
    expect(find.byKey(const Key('lesson_bubble')), findsNothing);
    expect(find.byKey(const Key('lesson_skip')), findsNothing);
    expect(find.byKey(const Key('speed_2')), findsOneWidget);
    expect(c.speed, 1);
    c.setSpeed(0);
    await tester.pumpWidget(const SizedBox());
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
    await tester.tap(find.byKey(const Key('learn_card_ai')));
    await frames(tester);
    final screen = tester.widget<MatchScreen>(find.byType(MatchScreen));
    expect(screen.learn, isTrue);
    expect(screen.scenarioId, 'free_rogue');
    expect(screen.setup!.aiTypeId, 'chat');
    expect(p.energy.current(DateTime.now()), 3, reason: 'Learn costs no energy');
    expect(find.byKey(const Key('lesson_bubble')), findsOneWidget);
    LessonController.debugCurrent!.end();
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
  });
}
