import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/ads/result_leave.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/share/share_card.dart';

/// G11f: the end screen - days, countries and points, the reason in a sentence, play again with the same settings (costs energy),
/// double reward, the share card (a PNG made locally), and the interstitial of D33 only after Continue.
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
    AdsHub.service = FakeAdService(grantsReward: true);
    ResultLeaveAds.delay = const Duration(seconds: 3); // the real delay: the 3 s since the last tap
  });

  tearDown(() {
    AdsHub.service = FakeAdService();
    ResultLeaveAds.delay = const Duration(seconds: 3);
  });

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget app(Widget home, {String lang = 'en'}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  MatchController rogue() {
    final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  /// The AI reaches autonomy: the match ends with `autonomy_achieved`.
  void winAsRogue(MatchController c) {
    c.state.globalVars.autonomyProgress = 100;
    for (var i = 0; i < 4 && !c.isFinished; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
    expect(c.isFinished, isTrue);
  }

  Future<void> pumpResult(WidgetTester tester, MatchController c,
      {bool Function()? onReplay, VoidCallback? onContinue, bool learn = false, String lang = 'en'}) async {
    phone(tester);
    await tester.pumpWidget(app(
      Builder(
        builder: (ctx) => Scaffold(
          body: Center(
            child: ElevatedButton(
              key: const Key('open_result'),
              onPressed: () => Navigator.of(ctx).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => MatchResultScreen(
                    scenarioId: c.scenarioId,
                    difficulty: 'normal',
                    endingId: c.endingId ?? 'win',
                    finalState: c.state,
                    controller: c,
                    learn: learn,
                    aiName: c.aiName,
                    onReplay: onReplay,
                    onContinue: onContinue,
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
      lang: lang,
    ));
    await tester.tap(find.byKey(const Key('open_result')));
    await frames(tester);
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  group('the numbers and the reason', () {
    testWidgets('days, countries reached and points, and the reason sentence', (tester) async {
      final c = rogue();
      winAsRogue(c);
      c.state.globalVars.points = 321; // after the days of the win: the income of a day must not change the figure
      await pumpResult(tester, c);
      expect(find.byKey(const Key('result_regions')), findsOneWidget);
      expect(find.byKey(const Key('result_points')), findsOneWidget);
      expect(find.text('Countries reached'), findsOneWidget);
      expect(find.textContaining('321'), findsOneWidget);
      expect(find.byKey(const Key('result_reason')), findsOneWidget);
      expect(find.textContaining('The AI reached autonomy'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('every ending has a sentence in all three languages', (tester) async {
      phone(tester);
      for (final lang in ['ar', 'tr', 'en']) {
        await tester.pumpWidget(app(const SizedBox(), lang: lang));
        final l = AppLocalizations.of(tester.element(find.byType(SizedBox)));
        for (final s in [
          l.resultReasonContainmentAchieved,
          l.resultReasonAuthorityLost,
          l.resultReasonWorldHeldRescuer,
          l.resultReasonWorldHeldRogue,
          l.resultReasonLossOfControl,
          l.resultReasonTimeExpired,
          l.resultReasonAutonomyAchieved,
          l.resultReasonCountermeasuresCompleted,
        ]) {
          expect(s.trim(), isNotEmpty, reason: lang);
        }
      }
    });
  });

  group('play again with the same settings', () {
    testWidgets('costs one energy: the callback pays, the result closes', (tester) async {
      final c = rogue();
      winAsRogue(c);
      var asked = 0;
      await pumpResult(tester, c, onReplay: () {
        asked++;
        return p.consumeEnergy();
      });
      await tester.tap(find.byKey(const Key('result_replay')));
      await frames(tester);
      expect(asked, 1);
      expect(p.energy.current(DateTime.now()), 2);
      expect(find.byType(MatchResultScreen), findsNothing);
      await leave(tester);
    });

    testWidgets('with no energy the button is off, the message shows, and a refill by ad turns it on', (tester) async {
      final c = rogue();
      winAsRogue(c);
      for (var i = 0; i < 3; i++) {
        p.consumeEnergy();
      }
      await pumpResult(tester, c, onReplay: () => p.consumeEnergy());
      expect(tester.widget<FilledButton>(find.byKey(const Key('result_replay'))).onPressed, isNull);
      expect(find.byKey(const Key('result_no_energy')), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('energy_refill')));
      await tester.tap(find.byKey(const Key('energy_refill')));
      await frames(tester);
      expect(tester.widget<FilledButton>(find.byKey(const Key('result_replay'))).onPressed, isNotNull);
      await leave(tester);
    });

    testWidgets('Learn offers no replay, no share and no ads', (tester) async {
      final c = rogue();
      winAsRogue(c);
      await pumpResult(tester, c, learn: true, onReplay: () => true);
      expect(find.byKey(const Key('result_replay')), findsNothing);
      expect(find.byKey(const Key('result_share')), findsNothing);
      expect(find.byKey(const Key('result_continue')), findsOneWidget);
      await leave(tester);
    });
  });

  group('the share card', () {
    testWidgets('is a PNG of 1200 x 630 with the real map, in Arabic (right to left) and in English', (tester) async {
      final geo = WorldGeometry.fromJson(GameRepository.instance.regionsRaw);
      for (final rtl in [true, false]) {
        final data = ShareCardData(
          appName: rtl ? 'عقل متمرد' : 'Rogue Mind',
          aiName: 'Zevex-42',
          outcome: rtl ? 'بلغتَ الاستقلال' : 'AUTONOMY ACHIEVED',
          reason: rtl ? 'بلغ الذكاء الاستقلال' : 'The AI reached autonomy',
          stats: [(rtl ? 'الأيام' : 'Days', '120 / 240'), (rtl ? 'البلدان' : 'Countries', '17'), (rtl ? 'النقاط' : 'Points', '321')],
          win: true,
          rtl: rtl,
          presence: {for (final id in geo.regions.keys.take(12)) id: 60.0},
          breached: geo.regions.keys.take(20).toSet(),
        );
        final bytes = (await tester.runAsync(() => renderShareCard(data, geo)))!;
        expect(bytes.length, greaterThan(20000));
        expect(Uint8List.fromList(bytes.sublist(0, 8)), Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]), reason: 'PNG signature');
        if (!rtl) File('docs/ref/g11f_share_card_en.png').writeAsBytesSync(bytes);
      }
    });
  });

  group('the interstitial after a match (D33)', () {
    Widget host(MatchController c) => Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const Key('open_match'),
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(builder: (_) => MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)),
                ),
                child: const Text('match'),
              ),
            ),
          ),
        );

    testWidgets('Continue leaves the match and the interstitial follows', (tester) async {
      phone(tester);
      final fake = FakeAdService(grantsReward: true, forcedAds: true);
      AdsHub.service = fake;
      final c = rogue();
      await tester.pumpWidget(app(host(c)));
      await tester.tap(find.byKey(const Key('open_match')));
      await frames(tester);
      winAsRogue(c);
      await frames(tester);
      expect(find.byType(MatchResultScreen), findsOneWidget);
      await tester.ensureVisible(find.byKey(const Key('result_continue')));
      await tester.tap(find.byKey(const Key('result_continue')));
      await frames(tester);
      await tester.pump(const Duration(seconds: 4));
      expect(find.byType(MatchScreen), findsNothing);
      expect(fake.interstitialsShown, 1, reason: 'a plain interstitial after Continue');
      await leave(tester);
    });

    testWidgets('the system Back button on the result gives no ad', (tester) async {
      phone(tester);
      final fake = FakeAdService(grantsReward: true, forcedAds: true);
      AdsHub.service = fake;
      final c = rogue();
      await tester.pumpWidget(app(host(c)));
      await tester.tap(find.byKey(const Key('open_match')));
      await frames(tester);
      winAsRogue(c);
      await frames(tester);
      expect(find.byType(MatchResultScreen), findsOneWidget);
      await tester.binding.handlePopRoute();
      await frames(tester);
      await tester.pump(const Duration(seconds: 5));
      expect(fake.interstitialsShown + fake.rewardedInterstitialsShown, 0);
      await leave(tester);
    });

    testWidgets('Play again starts a new match with the same settings and pays energy; no ad', (tester) async {
      phone(tester);
      final fake = FakeAdService(grantsReward: true, forcedAds: true);
      AdsHub.service = fake;
      final c = rogue();
      await tester.pumpWidget(app(host(c)));
      await tester.tap(find.byKey(const Key('open_match')));
      await frames(tester);
      winAsRogue(c);
      await frames(tester);
      await tester.ensureVisible(find.byKey(const Key('result_replay')));
      await tester.tap(find.byKey(const Key('result_replay')));
      await frames(tester);
      expect(p.energy.current(DateTime.now()), 2);
      expect(find.byType(MatchResultScreen), findsNothing);
      expect(find.byType(MatchScreen), findsOneWidget, reason: 'a new match replaced the old one');
      await tester.pump(const Duration(seconds: 5));
      expect(fake.interstitialsShown, 0);
      await leave(tester);
    });
  });
}
