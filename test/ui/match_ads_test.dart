import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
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

  MatchController controllerAt({String scenario = 's1_first_signal', int day = 40}) {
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

  group('advisor button (bottom bar, from day 30)', () {
    testWidgets('a dismissed ad grants nothing', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: false);
      final c = controllerAt();
      await pumpMatch(tester, c);

      await tester.tap(find.byKey(const Key('btn_advisor')));
      await frames(tester);

      expect(c.state.rates['points_pct'] ?? 0, 0);
      expect(c.state.activeEffects.where((e) => e.id == 'advisor_boost'), isEmpty);
      await leave(tester);
    });

    testWidgets('a completed ad grants +30% points and the button waits for the cooldown', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = controllerAt();
      await pumpMatch(tester, c);

      await tester.tap(find.byKey(const Key('btn_advisor')));
      await frames(tester);

      expect(c.state.rates['points_pct'], 30);
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('btn_advisor'))).onPressed, isNull);
      await leave(tester);
    });

    testWidgets('hidden before day 30', (tester) async {
      final c = controllerAt(day: 10);
      await pumpMatch(tester, c);
      expect(find.byKey(const Key('btn_advisor')), findsNothing);
      await leave(tester);
    });
  });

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

    testWidgets('a completed ad grants +10 points and consumes the offer', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = controllerAt();
      await pumpMatch(tester, c);
      final before = c.state.globalVars.points;
      c.debugRecordNews(event);
      await openLog(tester);

      await tester.tap(find.byKey(const Key('newslog_ad_offer')));
      await frames(tester);

      expect(c.state.globalVars.points, before + 10);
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
    c.state.day = 40;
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
      final files = ProgressService.instance.files;

      await tester.tap(find.text(AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultDoubleBtn));
      await frames(tester);

      expect(ProgressService.instance.files, files);
      await leave(tester);
    });

    testWidgets('a completed ad pays the match reward a second time, once', (tester) async {
      AdsHub.service = FakeAdService(grantsReward: true);
      final c = controllerAt();
      await pumpResult(tester, c, ending: 'win')();
      final files = ProgressService.instance.files;
      final label = AppLocalizations.of(tester.element(find.byType(MatchResultScreen))).resultDoubleBtn;

      await tester.tap(find.text(label));
      await frames(tester);

      expect(ProgressService.instance.files, greaterThan(files));
      expect(find.text(label), findsNothing); // the button is gone: once per match
      await leave(tester);
    });
  });

  group('second-chance button (result screen after a loss)', () {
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
    await c.watchAdFor('quick_response');
    expect(fake.rewardedShown, 1);
    expect(fake.rewardedKinds, [RewardedKind.matchHook]);
  });
}
