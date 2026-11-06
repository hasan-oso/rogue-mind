import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/widgets/ad_reason.dart';
import 'package:zerooversight/ui/widgets/hook_ad_button.dart';

/// G14: (1) the speed buttons are not held back by the 45 s cooldown between ads (x4 right after x2 answers); they stay under
/// the match and day caps. (2) Every refusal of an ad button shows its reason at once as a short text: one test per reason.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() {
    ProgressService.instance.resetForTests();
    AdsHub.service = FakeAdService(grantsReward: true);
  });
  tearDown(() {
    ProgressService.instance.resetForTests();
    AdsHub.service = FakeAdService();
  });

  var now = DateTime(2026, 5, 1, 9);
  setUp(() => now = DateTime(2026, 5, 1, 9));

  MatchController rogue({int day = 130}) {
    final c = MatchController(
      scenarioId: 'free_rogue',
      difficulty: 'normal',
      seed: 7,
      config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'),
      adClock: () => now,
    )..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    c.state.day = day;
    addTearDown(c.dispose);
    return c;
  }

  AppLocalizations en() => lookupAppLocalizations(const Locale('en'));
  AppLocalizations ar() => lookupAppLocalizations(const Locale('ar'));
  String? reason(MatchController c, String hook) => adReasonText(en(), c, hook);

  group('the speed buttons ignore the 45 s cooldown between ads', () {
    test('the gate: speed_x2 / speed_x4 skip the global cooldown, the other hooks do not', () {
      final config = jsonDecode(File('data/ads_config.json').readAsStringSync()) as Map<String, dynamic>;
      final g = MatchAdGate(adsConfig: config, adHooksStartDay: 30, now: () => now);
      g.recordShown();
      expect(g.blockFor('speed_x2', day: 0), isNull);
      expect(g.blockFor('speed_x4', day: 0), isNull);
      expect(g.blockFor('delay_opponent', day: 40), MatchAdBlock.globalCooldown);
      expect(g.globalWaitLeft('speed_x4'), Duration.zero);
      expect(g.globalWaitLeft('delay_opponent'), const Duration(seconds: 45));
    });

    test('x4 right after x2 (no time passes) is allowed and granted', () async {
      final c = rogue(day: 5);
      expect(await c.watchAdFor('speed_x2'), AdWatchOutcome.granted);
      expect(c.adBlockInfo('speed_x4'), isNull, reason: 'the 45 s gap does not hold the speed buttons');
      expect(await c.watchAdFor('speed_x4'), AdWatchOutcome.granted);
      expect(c.isSpeedUnlocked(4), isTrue);
    });

    test('the other hooks still wait the 45 s after a speed ad; the speed ad starts that wait', () async {
      final c = rogue();
      expect(await c.watchAdFor('speed_x2'), AdWatchOutcome.granted);
      final other = c.adBlockInfo('delay_opponent');
      expect(other?.block, MatchAdBlock.globalCooldown);
      expect(other?.seconds, 45);
    });

    test('the match cap (8) and the day cap (16) still hold the speed buttons', () {
      final config = jsonDecode(File('data/ads_config.json').readAsStringSync()) as Map<String, dynamic>;
      var today = 0;
      final g = MatchAdGate(adsConfig: config, adHooksStartDay: 30, now: () => now, rewardedToday: () => today);
      for (final h in ['research_boost', 'delay_opponent', 'intel_report', 'intel_report', 'reveal_region', 'reveal_region', 'extra_team', 'extra_team']) {
        g.recordEarned(h);
      }
      expect(g.usedThisMatch, 8);
      expect(g.blockFor('speed_x2', day: 0), MatchAdBlock.matchCap);
      today = 16;
      expect(MatchAdGate(adsConfig: config, adHooksStartDay: 30, now: () => now, rewardedToday: () => today).blockFor('speed_x4', day: 0), MatchAdBlock.dayCap);
    });
  });

  group('every refusal shows its reason (one test per reason)', () {
    test('too early: "from day 120" (the points button opens on day 120)', () {
      final c = rogue(day: 10);
      expect(reason(c, 'research_boost'), 'from day 120');
      expect(adReasonText(ar(), c, 'research_boost'), 'من اليوم 120');
    });

    test('hook cooldown: the seconds left, counting down with the clock', () async {
      final c = rogue();
      expect(await c.watchAdFor('intel_report'), AdWatchOutcome.granted); // cooldown 180 s
      expect(c.adBlockInfo('intel_report')?.block, MatchAdBlock.hookCooldown);
      expect(reason(c, 'intel_report'), 'in 180 s');
      now = now.add(const Duration(seconds: 142));
      expect(reason(c, 'intel_report'), 'in 38 s');
      expect(adReasonText(ar(), c, 'intel_report'), 'بعد 38 ث');
    });

    test('global cooldown: "in 38 s" 7 s after an ad', () async {
      final c = rogue();
      expect(await c.watchAdFor('intel_report'), AdWatchOutcome.granted);
      now = now.add(const Duration(seconds: 7));
      final info = c.adBlockInfo('delay_opponent');
      expect(info?.block, MatchAdBlock.globalCooldown);
      expect(reason(c, 'delay_opponent'), 'in 38 s');
    });

    test('hook cap: "Limit of this button reached"', () async {
      final c = rogue();
      expect(await c.watchAdFor('delay_opponent'), AdWatchOutcome.granted); // maxPerMatch 1, no cooldown of its own
      now = now.add(const Duration(minutes: 5));
      expect(c.adBlockInfo('delay_opponent')?.block, MatchAdBlock.hookCap);
      expect(reason(c, 'delay_opponent'), 'Limit of this button reached');
    });

    test('day cap: "Daily limit reached"', () async {
      final c = rogue();
      for (var i = 0; i < 16; i++) {
        ProgressService.instance.countRewardedToday();
      }
      expect(c.adBlockInfo('delay_opponent')?.block, MatchAdBlock.dayCap);
      expect(reason(c, 'delay_opponent'), 'Daily limit reached');
      expect(reason(c, 'speed_x2'), 'Daily limit reached');
    });

    test('match cap: "Match limit reached"', () {
      expect(adReasonOf(en(), const AdBlockInfo(MatchAdBlock.matchCap)), 'Match limit reached');
      expect(adReasonOf(ar(), const AdBlockInfo(MatchAdBlock.matchCap)), 'بلغت حد المباراة');
    });

    test('once only: "Already used this match" (the double reward)', () async {
      final c = rogue(day: 5);
      expect(await c.watchAdFor('double_reward'), AdWatchOutcome.granted);
      expect(c.adBlockInfo('double_reward')?.block, MatchAdBlock.onceOnly);
      expect(reason(c, 'double_reward'), 'Already used this match');
    });

    test('an ad is running: "Another ad is running"', () {
      expect(adReasonOf(en(), const AdBlockInfo(MatchAdBlock.busy)), 'Another ad is running');
    });

    test('the next ad is still loading: "No ad available now"', () {
      AdsHub.service = FakeAdService(available: false);
      final c = rogue();
      final info = c.adBlockInfo('delay_opponent');
      expect(info?.block, MatchAdBlock.busy);
      expect(info?.adLoading, isTrue);
      expect(reason(c, 'delay_opponent'), 'No ad available now');
      expect(adReasonText(ar(), c, 'delay_opponent'), 'لا إعلان متاح الآن');
    });

    test('ads cannot run (consent refused): "No ad available now"', () {
      AdsHub.service = FakeAdService(off: true);
      final c = rogue();
      expect(c.adBlockInfo('delay_opponent')?.block, MatchAdBlock.adUnavailable);
      expect(reason(c, 'delay_opponent'), 'No ad available now');
    });

    test('switched off in the data: "Not available"; a button that works has no reason', () {
      final c = rogue();
      expect(reason(c, 'event_reroll'), 'Not available');
      expect(reason(c, 'delay_opponent'), isNull);
    });

    test('Turkish and English texts carry Latin digits', () async {
      final c = rogue();
      await c.watchAdFor('intel_report');
      final tr = adReasonText(lookupAppLocalizations(const Locale('tr')), c, 'intel_report');
      expect(tr, '180 sn sonra');
    });
  });

  group('the reason is on the screen at once', () {
    void phone(WidgetTester tester) {
      tester.view.physicalSize = const Size(1140, 540);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    Widget app(Widget home) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          locale: const Locale('en'),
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

    testWidgets('a hook button shows its reason beside it and counts down every second', (tester) async {
      final c = rogue(day: 10);
      await tester.pumpWidget(app(Scaffold(body: Center(child: HookAdButton(controller: c, hookId: 'research_boost', label: 'Points')))));
      expect(find.byKey(const Key('ad_reason_research_boost')), findsOneWidget);
      expect((tester.widget<Text>(find.byKey(const Key('ad_reason_research_boost')))).data, 'from day 120');

      // a cooldown: the seconds go down with the clock, every second
      c.state.day = 130;
      await c.watchAdFor('intel_report');
      await tester.pumpWidget(app(Scaffold(body: Center(child: HookAdButton(controller: c, hookId: 'intel_report', label: 'Intel')))));
      expect((tester.widget<Text>(find.byKey(const Key('ad_reason_intel_report')))).data, 'in 180 s');
      now = now.add(const Duration(seconds: 30));
      await tester.pump(const Duration(seconds: 1));
      expect((tester.widget<Text>(find.byKey(const Key('ad_reason_intel_report')))).data, 'in 150 s');
      now = now.add(const Duration(seconds: 200));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('ad_reason_intel_report')), findsNothing, reason: 'the text goes when the button opens');
      await tester.pumpWidget(const SizedBox());
    });

    for (final cause in ['loading', 'off', 'day']) {
      testWidgets('tapping the locked x2 with $cause shows the reason in the top bar (no silence)', (tester) async {
        phone(tester);
        if (cause == 'loading') AdsHub.service = FakeAdService(available: false);
        if (cause == 'off') AdsHub.service = FakeAdService(off: true);
        final c = MatchController(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 5, adClock: () => now)..init();
        addTearDown(c.dispose);
        c.setSpeed(1);
        if (cause == 'day') {
          for (var i = 0; i < 16; i++) {
            ProgressService.instance.countRewardedToday();
          }
        }
        await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c)));
        await frames(tester);
        await tester.tap(find.byKey(const Key('speed_2')));
        await frames(tester);
        final text = (tester.widget<Text>(find.descendant(of: find.byKey(const Key('topbar_ad_note')), matching: find.byType(Text)))).data;
        expect(text, cause == 'day' ? 'Daily limit reached' : 'No ad available now');
        expect(c.isSpeedUnlocked(2), isFalse);
        c.setSpeed(0);
        await tester.pump(const Duration(seconds: 5)); // the note goes by itself
        expect(find.byKey(const Key('topbar_ad_note')), findsNothing);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}
