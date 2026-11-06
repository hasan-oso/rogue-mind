import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/ads/match_ad_gate.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/widgets/adversary_sheet.dart';
import 'package:zerooversight/ui/widgets/event_dialog.dart';
import 'package:zerooversight/ui/widgets/news_log_sheet.dart';

/// g9e: every in-match ad button goes through the shared ad service (AdFlow); no reward without a completed watch.
/// One group per button: advisor, delay the adversary, event hook, double reward, second chance.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  tearDown(() => AdsHub.service = FakeAdService());

  /// Routes and dialogs need two frames to appear (push, then build); the map animation never settles.
  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  MatchController controllerAt({String scenario = 's1_first_signal', int day = 130}) {
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 5)..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    c.state.day = day;
    return c;
  }

  Future<void> pumpMatch(WidgetTester tester, MatchController c) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c),
      ),
    );
    await frames(tester);
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  // G11e: the advisor hook is switched off in data/ads_config.json (no button); its tests were removed with it.

  group('delay-the-adversary button (adversary sheet)', () {
    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('btn_adversary')));
      await frames(tester);
      expect(find.byType(AdversarySheet), findsOneWidget);
    }

    testWidgets('a dismissed ad does not pause the adversary', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: false);
      final c = controllerAt();
      await pumpMatch(tester, c);
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('adversary_delay_ad')));
      await frames(tester);

      expect(c.state.cooldowns['opponent_paused_days'] ?? 0, 0);
      await leave(tester);
    });

    testWidgets('a completed ad pauses the adversary for 7 days and disables the button', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = controllerAt();
      c.state.globalVars.lossOfControl = 60; // G11e: the button is offered from 50% of the opponent's progress
      await pumpMatch(tester, c);
      await openSheet(tester);

      await tester.tap(find.byKey(const Key('adversary_delay_ad')));
      await frames(tester);

      expect(c.state.cooldowns['opponent_paused_days'], 7);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('adversary_delay_ad'))).onPressed, isNull);
      await leave(tester);
    });
  });

  group('headline ad offer (news log, G10f: no window)', () {
    final event = <String, dynamic>{
      'id': 'test_event',
      'kind': 'news',
      'text': {'en': 'A quiet day.'},
      'adHook': 'research_boost',
      'adHookOffer': {'en': 'Boost research'},
    };

    Future<void> openLog(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('btn_newslog')));
      await frames(tester);
      expect(find.byType(NewsLogSheet), findsOneWidget);
    }

    testWidgets('a headline opens no window and the ad offer waits in the news log', (tester) async {
      final c = controllerAt();
      await pumpMatch(tester, c);

      c.debugRecordNews(event);
      await frames(tester);

      expect(find.byType(EventDialog), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      await openLog(tester);
      expect(find.byKey(const Key('newslog_ad_offer')), findsOneWidget);
      expect(find.text('Boost research'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a dismissed ad grants nothing and keeps the offer', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: false);
      final c = controllerAt();
      await pumpMatch(tester, c);
      final before = c.state.globalVars.points;
      c.debugRecordNews(event);
      await openLog(tester);

      await tester.tap(find.byKey(const Key('newslog_ad_offer')));
      await frames(tester);

      expect(c.state.globalVars.points, before);
      expect(find.byKey(const Key('newslog_ad_offer')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a completed ad grants the points of the button (8 for both roles, G12b) and consumes the offer', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = controllerAt();
      await pumpMatch(tester, c);
      final before = c.state.globalVars.points;
      c.debugRecordNews(event);
      await openLog(tester);

      await tester.tap(find.byKey(const Key('newslog_ad_offer')));
      await frames(tester);

      expect(c.state.globalVars.points, before + c.pointsBoostValue);
      expect(c.pointsBoostValue, 8, reason: 'G12b: +8 points for both roles');
      expect(find.byKey(const Key('newslog_ad_offer')), findsNothing);
      await leave(tester);
    });

    testWidgets('the offer expires with the headline', (tester) async {
      final c = controllerAt();
      await pumpMatch(tester, c);
      c.debugRecordNews(event);
      expect(c.openNewsAdOffer, isNotNull);
      c.state.day += MatchController.newsHeadlineDays + 1;
      expect(c.openNewsAdOffer, isNull);
      await leave(tester);
    });
  });

  /// A finished match behind a result screen pushed from a button, to read the route's result.
  Future<bool?> Function() pumpResult(WidgetTester tester, MatchController c, {required String ending}) {
    bool? popped;
    var done = false;
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    return () async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open_result'),
                  onPressed: () async {
                    popped = await Navigator.of(ctx).push<bool>(
                      MaterialPageRoute<bool>(
                        builder: (_) => MatchResultScreen(
                          scenarioId: c.scenarioId,
                          difficulty: 'normal',
                          endingId: ending,
                          finalState: c.state,
                          controller: c,
                        ),
                      ),
                    );
                    done = true;
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open_result')));
      await frames(tester);
      expect(find.byType(MatchResultScreen), findsOneWidget);
      return done ? popped : null;
    };
  }

  void finishMatch(MatchController c, {required double loc}) {
    c.state.day = 130;
    c.state.globalVars.lossOfControl = loc;
    for (var i = 0; i < 6 && !c.isFinished; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
    expect(c.isFinished, isTrue);
  }

  group('double-reward button (result screen)', () {
    testWidgets('a dismissed ad pays nothing extra', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: false);
      final c = controllerAt();
      await pumpResult(tester, c, ending: 'win')();
      final research = ProgressService.instance.research;

      await tester.tap(find.text(AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultDoubleBtn));
      await frames(tester);

      expect(ProgressService.instance.research, research);
      await leave(tester);
    });

    testWidgets('a completed ad pays the match reward a second time, once', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = controllerAt();
      await pumpResult(tester, c, ending: 'win')();
      final research = ProgressService.instance.research;
      final label = AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultDoubleBtn;

      await tester.tap(find.text(label));
      await frames(tester);

      expect(ProgressService.instance.research, greaterThan(research));
      expect(find.text(label), findsNothing); // the button is gone: once per match
      await leave(tester);
    });
  });

  group('second-chance button (result screen after a loss)', () {
    // G13: the AI type chat has no second chance: the result shows the card's line and no ad button
    MatchController lostAi(String type) {
      final c = MatchController(
        scenarioId: 'free_rogue',
        difficulty: 'normal',
        seed: 5,
        config: NewGameConfig(aiTypeId: type, aiName: 'Zevex-42'),
      )..init();
      addTearDown(c.dispose);
      c.setSpeed(0);
      c.chooseStartRegion('amavi');
      c.state.day = 130;
      c.state.globalVars.countermeasureProgress = 100;
      for (var i = 0; i < 6 && !c.isFinished; i++) {
        if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
        c.stepDay();
      }
      expect(c.isFinished, isTrue);
      return c;
    }

    testWidgets('chat (AI role): no second-chance button, the card line is shown instead', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = lostAi('chat');
      expect(c.noSecondChance, isTrue);
      expect(c.adBlock('second_chance'), MatchAdBlock.disabled);
      await pumpResult(tester, c, ending: c.endingId ?? 'lose')();
      final label = AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultSecondChanceBtn;
      expect(find.text(label), findsNothing);
      expect(find.byKey(const Key('result_no_second_chance')), findsOneWidget);
      expect(find.textContaining('No second chance'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('another AI type (finance) keeps the button and shows no such line', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = lostAi('finance');
      expect(c.noSecondChance, isFalse);
      await pumpResult(tester, c, ending: c.endingId ?? 'lose')();
      final label = AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultSecondChanceBtn;
      expect(find.text(label), findsOneWidget);
      expect(find.byKey(const Key('result_no_second_chance')), findsNothing);
      await leave(tester);
    });

    testWidgets('a dismissed ad keeps the loss', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: false);
      final c = controllerAt();
      finishMatch(c, loc: 95);
      await pumpResult(tester, c, ending: c.endingId ?? 'lose')();

      final label = AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultSecondChanceBtn;
      await tester.tap(find.text(label));
      await frames(tester);

      expect(c.isFinished, isTrue);
      expect(find.byType(MatchResultScreen), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a completed ad reopens the match (loss of control back to 70) and closes the result', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = controllerAt();
      finishMatch(c, loc: 95);
      final read = await pumpResult(tester, c, ending: c.endingId ?? 'lose')();
      expect(read, isNull);

      final label = AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultSecondChanceBtn;
      await tester.tap(find.text(label));
      await frames(tester);

      expect(c.isFinished, isFalse);
      expect(c.state.globalVars.lossOfControl, 70.0);
      expect(find.byType(MatchResultScreen), findsNothing);
      await leave(tester);
    });
  });

  test('the controller blocks a second ad inside the 45 s global cooldown', () async {
    AdsHub.service = FakeAdService(grantsReward: true);
    final c = controllerAt();
    expect(await c.watchAdFor('research_boost'), AdWatchOutcome.granted);
    expect(c.adBlock('intel_report'), isNotNull);
    expect(await c.watchAdFor('intel_report'), AdWatchOutcome.blocked);
  });

  test('rewarded kinds go through the shared service: the fake sees exactly one ad per granted button', () async {
    final fake = FakeAdService(grantsReward: true);
    AdsHub.service = fake;
    final c = controllerAt();
    await c.watchAdFor('research_boost');
    expect(fake.rewardedShown, 1);
    expect(fake.rewardedKinds, [RewardedKind.matchHook]);
  });
}
