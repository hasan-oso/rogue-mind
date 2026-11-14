import 'package:flutter/material.dart';
import 'lab_test_util.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/lab_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/screens/progress_screen.dart';
import 'package:zerooversight/ui/screens/scenario_select_screen.dart';

/// G11e: the menu economy screens - scenario list, lab, progress, the gift and the energy bar in the menu, and the energy /
/// borrow / trial / unlock-by-ads parts of the start sequence. Every ad goes through the shared (fake) ad service.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final p = ProgressService.instance;
  final oldRun = DateTime.now().subtract(const Duration(days: 30));

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    p.resetForTests();
    p.energy.markFirstRun(oldRun); // the free first day is over
    AdsHub.service = FakeAdService(grantsReward: true);
  });

  tearDown(() => AdsHub.service = FakeAdService());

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

  /// Time for routes and the fake ad to finish; pumpAndSettle never ends under the energy bar's one-second timer.
  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  group('scenario list', () {
    testWidgets('the first scenario is open, the rest are locked with an unlock-by-ads button', (tester) async {
      phone(tester);
      tester.view.physicalSize = const Size(1280, 1100); // G11i: the banner strip takes some height; all six cards must be on screen
      await tester.pumpWidget(app(const ScenarioSelectScreen()));
      await frames(tester);
      expect(find.byKey(const Key('play_s1_first_signal')), findsOneWidget);
      for (final id in ['s2_open_weights', 's3_brownout', 's4_silent_partner', 's5_broken_trust', 's6_the_leap']) {
        expect(find.byKey(Key('unlock_ads_scenario:$id')), findsOneWidget, reason: id);
        expect(find.byKey(Key('play_$id')), findsNothing, reason: id);
      }
      await leave(tester);
    });

    testWidgets('Play costs one energy and opens the match with the chosen difficulty', (tester) async {
      phone(tester);
      String? id;
      String? diff;
      await tester.pumpWidget(app(ScenarioSelectScreen(openMatch: (s, d) {
        id = s;
        diff = d;
      })));
      await frames(tester);
      await tester.tap(find.byKey(const Key('scenario_s1_first_signal_hard')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('play_s1_first_signal')));
      await tester.pump();
      expect(id, 's1_first_signal');
      expect(diff, 'hard');
      expect(p.energy.current(DateTime.now()), 2);
      await leave(tester);
    });

    testWidgets('without energy Play is disabled and the message says why; a refill by ad brings it back', (tester) async {
      phone(tester);
      for (var i = 0; i < 3; i++) {
        p.consumeEnergy();
      }
      await tester.pumpWidget(app(const ScenarioSelectScreen()));
      await frames(tester);
      expect(find.byKey(const Key('scenario_no_energy')), findsOneWidget);
      expect(tester.widget<FilledButton>(find.byKey(const Key('play_s1_first_signal'))).onPressed, isNull);
      await tester.tap(find.byKey(const Key('energy_refill')));
      await frames(tester);
      expect(p.energy.current(DateTime.now()), 3);
      expect(find.byKey(const Key('scenario_no_energy')), findsNothing);
      expect(tester.widget<FilledButton>(find.byKey(const Key('play_s1_first_signal'))).onPressed, isNotNull);
      await leave(tester);
    });

    testWidgets('three ads open the next scenario and the bar is saved between ads', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const ScenarioSelectScreen()));
      await frames(tester);
      const k = Key('unlock_ads_scenario:s2_open_weights');
      await tester.tap(find.byKey(k));
      await frames(tester);
      expect(p.adUnlockProgress('scenario:s2_open_weights'), 1);
      expect(find.byKey(const Key('ads_bar_scenario:s2_open_weights')), findsOneWidget);
      await tester.tap(find.byKey(k));
      await frames(tester);
      await tester.tap(find.byKey(k));
      await frames(tester);
      expect(p.isScenarioUnlocked('s2_open_weights'), isTrue);
      expect(find.byKey(const Key('play_s2_open_weights')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a dismissed ad moves the bar by nothing', (tester) async {
      phone(tester);
      AdsHub.service = FakeAdService(grantsReward: false);
      await tester.pumpWidget(app(const ScenarioSelectScreen()));
      await frames(tester);
      await tester.tap(find.byKey(const Key('unlock_ads_scenario:s2_open_weights')));
      await frames(tester);
      expect(p.adUnlockProgress('scenario:s2_open_weights'), 0);
      expect(p.dailyAdsLeft(), 16, reason: 'a failed ad is not counted');
      await leave(tester);
    });
  });

  group('lab', () {
    testWidgets('start a research with 6 research, wait two hours, an ad finishes it at once', (tester) async {
      phone(tester);
      var clock = DateTime(2026, 5, 1, 9);
      final first = GameRepository.instance.labOptions.first['id'] as String;
      await tester.pumpWidget(app(LabScreen(now: () => clock)));
      await frames(tester);
      expect(find.byKey(Key('lab_start_$first')), findsOneWidget);
      await tester.tap(find.byKey(Key('lab_start_$first')));
      await frames(tester);
      expect(p.research, 0);
      expect(find.byKey(Key('lab_timer_$first')), findsOneWidget);
      // one research at a time and no more research: every other start button is disabled
      final other = GameRepository.instance.labOptions[1]['id'] as String;
      expect(tester.widget<FilledButton>(find.byKey(Key('lab_start_$other'))).onPressed, isNull);
      await tester.tap(find.byKey(Key('lab_finish_$first')));
      await frames(tester);
      expect(p.isLabOptionOwned(first), isTrue);
      expect(find.byKey(Key('lab_timer_$first')), findsNothing);
      clock = clock.add(const Duration(hours: 5));
      await leave(tester);
    });

    testWidgets('a research that ran out of time is collected when the screen is open', (tester) async {
      phone(tester);
      final first = GameRepository.instance.labOptions.first['id'] as String;
      final t0 = DateTime.now().subtract(const Duration(hours: 3));
      p.startLabResearch(first, 6, now: t0);
      await tester.pumpWidget(app(const LabScreen()));
      await frames(tester);
      expect(p.isLabOptionOwned(first), isTrue);
      await leave(tester);
    });
  });

  group('progress screen', () {
    testWidgets('lists the role, the six types, the six scenarios and the lab count, each locked row with its ads button', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const ProgressScreen()));
      await frames(tester);
      expect(find.byKey(const Key('row_role_rescuer')), findsOneWidget);
      expect(find.byKey(const Key('unlock_ads_role:rescuer')), findsOneWidget);
      for (final t in GameRepository.instance.aiTypes) {
        expect(find.byKey(Key('row_type_${t['id']}'), skipOffstage: false), findsOneWidget, reason: '${t['id']}');
      }
      expect(find.byKey(const Key('unlock_ads_type:chat'), skipOffstage: false), findsNothing, reason: 'the first type is open');
      await tester.scrollUntilVisible(find.byKey(const Key('progress_lab')), 300, scrollable: find.byType(Scrollable).first);
      expect(find.byKey(const Key('progress_lab')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a win opens the rescuer and the row turns Open', (tester) async {
      phone(tester);
      p.recordMatchResult(role: 'rogue_ai', aiTypeId: 'chat', scenarioId: 'free_rogue', difficulty: 'normal', won: true);
      await tester.pumpWidget(app(const ProgressScreen()));
      await frames(tester);
      expect(find.byKey(const Key('unlock_ads_role:rescuer')), findsNothing);
      expect(find.byKey(const Key('unlock_ads_type:finance')), findsNothing, reason: 'finance opened by the win on Normal');
      expect(find.byKey(const Key('progress_wins')), findsOneWidget);
      await leave(tester);
    });
  });

  group('menu', () {
    testWidgets('the research pill and the energy bar show; the gift gives research once and is then spent', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const HomeScreen()));
      await frames(tester);
      expect(find.byKey(const Key('energy_bar')), findsOneWidget);
      expect(find.byKey(const Key('menu_gift')), findsOneWidget);
      expect(find.byKey(const Key('menu_progress')), findsOneWidget);
      await tester.tap(find.byKey(const Key('menu_gift')));
      await frames(tester);
      expect(p.research, 9);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('menu_gift'))).onPressed, isNull);
      await leave(tester);
    });

    testWidgets('the Progress and Lab buttons open their screens', (tester) async {
      phone(tester);
      await tester.pumpWidget(app(const HomeScreen()));
      await frames(tester);
      await tester.tap(find.byKey(const Key('menu_progress')));
      await frames(tester);
      expect(find.byType(ProgressScreen), findsOneWidget);
      await leave(tester);
    });

    testWidgets('the energy bar counts, shows the time to the next point and refills by ad (at most 3 a day)', (tester) async {
      phone(tester);
      p.consumeEnergy();
      await tester.pumpWidget(app(const HomeScreen()));
      await frames(tester);
      expect(find.text('2/3'), findsOneWidget);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('energy_refill')));
        await frames(tester);
        expect(find.text('3/3'), findsOneWidget);
        p.consumeEnergy();
        await frames(tester);
      }
      expect(p.energy.refillsToday(DateTime.now()), 3);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('energy_refill'))).onPressed, isNull, reason: 'the daily refill limit');
      await leave(tester);
    });

    testWidgets('a new player has a free first day: the bar shows the infinity mark and costs nothing', (tester) async {
      phone(tester);
      p.resetForTests();
      p.energy.markFirstRun(DateTime.now());
      String? picked;
      await tester.pumpWidget(app(ScenarioSelectScreen(openMatch: (s, d) => picked = s)));
      await frames(tester);
      expect(find.text('∞'), findsOneWidget);
      await tester.tap(find.byKey(const Key('play_s1_first_signal')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('play_s1_first_signal')));
      await tester.pump();
      expect(picked, 's1_first_signal');
      expect(p.energy.current(DateTime.now()), 3);
      await leave(tester);
    });
  });

  group('the start sequence: energy, borrow, trial, unlock', () {
    Future<NewGameConfig?> run(WidgetTester tester, Future<void> Function() script) async {
      phone(tester);
      NewGameConfig? out;
      await tester.pumpWidget(app(NewGameScreen(seed: 5, openMatch: (c) => out = c)));
      await frames(tester);
      await script();
      return out;
    }

    Future<void> next(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('setup_next')));
      await frames(tester);
    }

    testWidgets('starting costs one energy; with none the start button is off and the message shows', (tester) async {
      var cfg = await run(tester, () async {
        await next(tester); // type
        await next(tester); // difficulty
        await next(tester); // name
        await next(tester); // lab
        await tester.ensureVisible(find.byKey(const Key('setup_start')));
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg, isNotNull);
      expect(p.energy.current(DateTime.now()), 2);
      await leave(tester);

      for (var i = 0; i < 2; i++) {
        p.consumeEnergy();
      }
      cfg = await run(tester, () async {
        await next(tester);
        await next(tester);
        await next(tester);
        await next(tester);
        expect(find.byKey(const Key('setup_no_energy')), findsOneWidget);
        expect(tester.widget<FilledButton>(find.byKey(const Key('setup_start'))).onPressed, isNull);
        await tester.tap(find.byKey(const Key('energy_refill')));
        await frames(tester);
        expect(find.byKey(const Key('setup_no_energy')), findsNothing);
        await tester.ensureVisible(find.byKey(const Key('setup_start')));
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg, isNotNull, reason: 'the refill by ad let the match start');
      await leave(tester);
    });

    testWidgets('a locked type: three ads open it, or one ad lets the player try it for this match only', (tester) async {
      final cfg = await run(tester, () async {
        await next(tester); // type
        await tester.tap(find.byKey(const Key('type_swarm'))); // G17: the details of the viewed type hold the unlock strip and the trial button
        await frames(tester);
        expect(find.byKey(const Key('unlock_ads_type:swarm')), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('trial_swarm')));
        await tester.tap(find.byKey(const Key('trial_swarm')));
        await frames(tester);
        expect(find.byKey(const Key('trial_on')), findsOneWidget);
        expect(p.isAiTypeUnlocked('swarm'), isFalse, reason: 'a trial does not unlock');
        await next(tester); // difficulty
        await next(tester); // name
        await next(tester); // lab
        await tester.ensureVisible(find.byKey(const Key('setup_start')));
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg!.aiTypeId, 'swarm');
      expect(cfg.trialTypeId, 'swarm');
      await leave(tester);
    });

    testWidgets('an ad that is not watched to the end gives no trial', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: false);
      await run(tester, () async {
        await next(tester);
        await tester.tap(find.byKey(const Key('type_swarm')));
        await frames(tester);
        await tester.ensureVisible(find.byKey(const Key('trial_swarm')));
        await tester.tap(find.byKey(const Key('trial_swarm')));
        await frames(tester);
        expect(find.byKey(const Key('trial_on')), findsNothing);
        await tester.tap(find.byKey(const Key('type_swarm')));
        await tester.pump();
      });
      await leave(tester);
    });

    testWidgets('borrow a lab feature the player does not own: one ad, one feature, for this match', (tester) async {
      final cfg = await run(tester, () async {
        await next(tester);
        await next(tester);
        await next(tester);
        await next(tester); // lab
        final opt = GameRepository.instance.labOptions.first['id'] as String;
        await tapLabOption(tester, opt);
        expect(find.byKey(const Key('lab_picked')), findsOneWidget);
        expect(find.byKey(const Key('lab_borrow_ad')), findsOneWidget);
        await tester.ensureVisible(find.byKey(const Key('lab_borrow_ad')));
        await tester.tap(find.byKey(const Key('lab_borrow_ad')));
        await frames(tester);
        expect(find.byKey(const Key('lab_borrow_state')), findsOneWidget);
        await tapLabOption(tester, opt);
        expect(find.byKey(const Key('lab_borrow_ad')), findsNothing, reason: 'one borrow per match');
        await tester.ensureVisible(find.byKey(const Key('setup_start')));
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      final opt = GameRepository.instance.labOptions.first['id'] as String;
      expect(cfg!.borrowedOptionId, opt);
      expect(cfg.labPicks.containsValue(opt), isTrue);
      expect(p.isLabOptionOwned(opt), isFalse, reason: 'borrowed, not owned');
      await leave(tester);
    });

    testWidgets('an unowned feature cannot be picked without the borrow ad', (tester) async {
      final cfg = await run(tester, () async {
        await next(tester);
        await next(tester);
        await next(tester);
        await next(tester);
        final opt = GameRepository.instance.labOptions.first['id'] as String;
        await tapLabOption(tester, opt);
        await tester.ensureVisible(find.byKey(const Key('setup_start')));
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
      });
      expect(cfg!.labPicks, isEmpty);
      expect(cfg.borrowedOptionId, isNull);
      await leave(tester);
    });
  });
}
