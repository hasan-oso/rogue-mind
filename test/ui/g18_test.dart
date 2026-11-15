import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/plurals.dart';
import 'package:zerooversight/core/sizes.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/lesson/lesson.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G18 (second stranger report): item 1 (a window stops the clock; the next opens 2 real seconds later), item 2 (the app left = paused,
/// back = paused with "Continue"), item 3 (the news is on the bar 6 real seconds: test/ui/g17_test.dart), item 13 (one plural function).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final p = ProgressService.instance;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    p.resetForTests();
    p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    AdsHub.service = FakeAdService();
  });

  Widget app(Widget home, [String lang = 'en']) => MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  MatchController rogue() {
    final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  group('item 13: one plural function', () {
    testWidgets('Arabic: 1 / 2 / 3-10 / 11+', (tester) async {
      late AppLocalizations l;
      await tester.pumpWidget(app(Builder(builder: (ctx) {
        l = AppLocalizations.of(ctx);
        return const SizedBox();
      }), 'ar'));
      expect(Plurals.points(l, 1), '1 نقطة');
      expect(Plurals.points(l, 2), '2 نقطتان');
      for (final n in [3, 5, 8, 10]) {
        expect(Plurals.points(l, n), '$n نقاط');
      }
      for (final n in [11, 12, 25, 100]) {
        expect(Plurals.points(l, n), '$n نقطة');
      }
      expect(Plurals.days(l, 2), '2 يومان');
      expect(Plurals.days(l, 7), '7 أيام');
      expect(Plurals.days(l, 30), '30 يوماً');
      expect(Plurals.countries(l, 4), '4 بلدان');
    });

    testWidgets('English and Turkish', (tester) async {
      late AppLocalizations en;
      await tester.pumpWidget(app(Builder(builder: (ctx) {
        en = AppLocalizations.of(ctx);
        return const SizedBox();
      })));
      expect(Plurals.points(en, 1), '1 point');
      expect(Plurals.points(en, 8), '8 points');
      expect(Plurals.days(en, 1), '1 day');
      late AppLocalizations tr;
      await tester.pumpWidget(app(Builder(builder: (ctx) {
        tr = AppLocalizations.of(ctx);
        return const SizedBox();
      }), 'tr'));
      expect(Plurals.points(tr, 8), '8 puan');
      expect(Plurals.days(tr, 1), '1 gün');
    });
  });

  group('item 1: the clock stops while a window exists', () {
    test('a hold stops the day clock whatever the speed; the last holder lets it go', () {
      final c = rogue();
      c.holdClock(true, who: 'a');
      c.holdClock(true, who: 'b');
      c.setSpeed(4);
      final day = c.state.day;
      c.stepDay();
      expect(c.state.day, day, reason: 'held: no day passes');
      c.holdClock(false, who: 'a');
      c.stepDay();
      expect(c.state.day, day, reason: 'b still holds');
      c.holdClock(false, who: 'b');
      expect(c.clockHeld, isFalse);
      c.stepDay();
      expect(c.state.day, day + 1);
      c.setSpeed(0);
    });

    test('the gap between two windows is two real seconds', () {
      expect(AppSizes.windowGapMs, 2000);
    });

    testWidgets('a second window waits 2 seconds after the first closed', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = rogue();
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await tester.pump(const Duration(milliseconds: 500));
      final other = c.state.regions.values.firstWhere((r) => r.id != 'amavi' && c.neighborsOf('amavi').contains(r.id));
      other.aiPresence = 40; // the first breach
      c.state.globalVars.countermeasureProgress = 40; // and the discovery on the same day
      c.state.day = 25;
      c.setSpeed(1);
      c.stepDay();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.pendingInfo?.id, InfoWindow.firstBreach);
      expect(c.clockHeld, isTrue);
      expect(find.byKey(const Key('info_window_first_breach')), findsOneWidget);
      await tester.tap(find.byKey(const Key('info_ok_first_breach')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byKey(const Key('info_window_discovery')), findsNothing, reason: 'less than 2 s since the first closed');
      expect(c.clockHeld, isTrue, reason: 'the clock still stands: a window is waiting for its turn');
      await tester.pump(const Duration(milliseconds: 2000));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('info_window_discovery')), findsOneWidget);
      await tester.tap(find.byKey(const Key('info_ok_discovery')));
      await tester.pump(const Duration(milliseconds: 2500));
      await tester.pump(const Duration(milliseconds: 300));
      expect(c.clockHeld, isFalse);
      c.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('item 19: the banner space never covers the time or an indicator', () {
    for (final (w, h) in [(800.0, 450.0), (1140.0, 540.0), (1280.0, 720.0)]) {
      testWidgets('match screen at ${w.toInt()} x ${h.toInt()}', (tester) async {
        tester.view.physicalSize = Size(w, h);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });
        final c = rogue();
        await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        final slot = tester.getRect(find.byKey(const Key('banner_slot')));
        for (final k in ['topbar_day', 'topbar_points']) {
          expect(tester.getRect(find.byKey(Key(k))).overlaps(slot), isFalse, reason: '$k is clear of the banner slot');
        }
        // the slot is as big as it is reserved: it never grows over its neighbours
        expect(slot.height, AppSizes.bannerRowHeight);
        c.setSpeed(0);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });

  group('item 16: a lesson button takes no touch just after its step appears', () {
    testWidgets('Got it is ignored for 450 ms, then works', (tester) async {
      final saved = LessonController.settleMs;
      LessonController.settleMs = 450;
      addTearDown(() => LessonController.settleMs = saved);
      final c = rogue()..setSpeed(0);
      final plan = LessonPlan(kind: LearnLesson.ai, steps: [
        LessonStep(id: 'one', group: 1, text: (l, nf, x) => 'one'),
        LessonStep(id: 'two', group: 2, text: (l, nf, x) => 'two'),
      ]);
      final lesson = LessonController(plan: plan, ctx: LessonCtx(c: c, tab: ValueNotifier<int>(0), showScreen: (s, {int tab = 0}) {}, closeScreens: () {}, focusOn: (_) {}), onFinish: () {});
      lesson.begin();
      lesson.gotIt();
      expect(lesson.step.id, 'one', reason: 'a stray tap right after the step appeared');
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
      lesson.gotIt();
      expect(lesson.step.id, 'two');
    });
  });

  group('item 2: leaving the app pauses the match', () {
    testWidgets('paused when the app is left; back = paused with a Continue button', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = rogue();
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await tester.pump(const Duration(milliseconds: 500));
      c.setSpeed(1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(c.speed, 0, reason: 'any state but resumed pauses');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      final day = c.state.day;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('resume_card')), findsOneWidget);
      expect(c.speed, 0);
      expect(c.state.day, day, reason: 'not a day passed while the app was away');
      await tester.tap(find.byKey(const Key('resume_continue')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('resume_card')), findsNothing);
      expect(c.speed, 1, reason: 'the speed of before comes back');
      c.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
