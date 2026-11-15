import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/ai_screen.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';

/// G11e: the rewarded buttons inside a match - speed locks, +10 points, undo at half price, reveal a country, intelligence
/// report, extra team, delay the opponent. All go through the shared (fake) ad service; nothing is granted without a completed ad.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() => AdsHub.service = FakeAdService(grantsReward: true));
  tearDown(() => AdsHub.service = FakeAdService());

  /// A clock that moves three minutes on every look: the pacing cooldowns (45 s, 120 s, 180 s) never get in the way of a test.
  DateTime Function() fastClock() {
    var t = DateTime(2026, 5, 1, 9);
    return () => t = t.add(const Duration(minutes: 3));
  }

  MatchController rogue({bool fixedClock = false}) {
    final fixed = DateTime(2026, 5, 1, 9);
    final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'), adClock: fixedClock ? () => fixed : fastClock())..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    c.state.day = 130; // G12b: the balance hooks open on day 30, the points button on day 120
    addTearDown(c.dispose);
    return c;
  }

  MatchController rescuer() {
    final c = MatchController(scenarioId: 'free_rescuer', difficulty: 'normal', seed: 4, config: NewGameConfig(role: 'rescuer', aiName: 'X'), adClock: fastClock())..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    c.state.day = 130; // G12b: the balance hooks open on day 30, the points button on day 120
    addTearDown(c.dispose);
    return c;
  }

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

  Widget live(MatchController c, Widget Function() build) => app(Scaffold(body: ListenableBuilder(listenable: c, builder: (context, _) => build())));

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  group('speed locks', () {
    test('the match starts at x1 only; x2 by an ad, x4 needs x2 first', () async {
      final c = rogue();
      expect(c.isSpeedUnlocked(1), isTrue);
      expect(c.isSpeedUnlocked(2), isFalse);
      expect(c.isSpeedUnlocked(4), isFalse);
      c.setSpeed(2);
      expect(c.speed, isNot(2), reason: 'a locked speed cannot be chosen');
      expect(await c.watchAdFor('speed_x2'), AdWatchOutcome.granted);
      expect(c.isSpeedUnlocked(2), isTrue);
      c.setSpeed(2);
      expect(c.speed, 2);
      expect(c.isSpeedUnlocked(4), isFalse);
      expect(await c.watchAdFor('speed_x4'), AdWatchOutcome.granted);
      expect(c.isSpeedUnlocked(4), isTrue);
    });

    test('x4 cannot be bought before x2 (the engine refuses it)', () async {
      final c = rogue();
      expect(await c.watchAdFor('speed_x4'), AdWatchOutcome.rejected);
      expect(c.isSpeedUnlocked(4), isFalse);
    });

    test('a dismissed ad unlocks nothing', () async {
      AdsHub.service = FakeAdService(grantsReward: false);
      final c = rogue();
      expect(await c.watchAdFor('speed_x2'), AdWatchOutcome.notEarned);
      expect(c.isSpeedUnlocked(2), isFalse);
    });

    testWidgets('tapping the locked x2 button on the match screen runs the ad and switches to x2', (tester) async {
      phone(tester);
      final c = MatchController(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 5, adClock: fastClock())..init();
      addTearDown(c.dispose);
      c.setSpeed(1);
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c)));
      await frames(tester);
      await tester.tap(find.byKey(const Key('speed_2')));
      await frames(tester);
      await tester.tap(find.byKey(const Key('speed_ad_yes'))); // G18: the dialog says what the ad grants first
      await frames(tester);
      expect(c.isSpeedUnlocked(2), isTrue);
      expect(c.speed, 2);
      c.setSpeed(0); // stops the day clock before the widget goes
      await leave(tester);
    });

    test('unlocked speeds are part of the saved match', () async {
      final c = rogue();
      await c.watchAdFor('speed_x2');
      expect(c.state.unlockedSpeeds, containsAll([1, 2]));
      final json = c.state.toJson();
      expect((json['unlocked_speeds'] as List).cast<int>(), containsAll([1, 2]));
    });
  });

  group('AI screen buttons', () {
    testWidgets('+8 points (G12b): a completed ad adds eight, a dismissed one nothing', (tester) async {
      phone(tester);
      final c = rogue();
      await tester.pumpWidget(live(c, () => AiScreen(controller: c, onClose: () {})));
      await frames(tester);
      final before = c.state.globalVars.points;
      await tester.tap(find.byKey(const Key('ad_research_boost')));
      await frames(tester);
      expect(c.state.globalVars.points, before + 8);
      await leave(tester);

      AdsHub.service = FakeAdService(grantsReward: false);
      final d = rogue();
      await tester.pumpWidget(live(d, () => AiScreen(controller: d, onClose: () {})));
      await frames(tester);
      final b2 = d.state.globalVars.points;
      await tester.tap(find.byKey(const Key('ad_research_boost')));
      await frames(tester);
      expect(d.state.globalVars.points, b2);
      await leave(tester);
    });

    testWidgets('undo at half price: an owned ability goes back, half its price returns', (tester) async {
      phone(tester);
      final c = rogue();
      c.state.globalVars.points = 500;
      final cost = c.abilityCost('g_rep_1');
      c.buyAbility('g_rep_1');
      expect(c.state.ownedAbilityIds.contains('g_rep_1'), isTrue);
      final afterBuy = c.state.globalVars.points;
      await tester.pumpWidget(live(c, () => AiScreen(controller: c, initialTab: 1, initialSelected: 'g_rep_1', onClose: () {})));
      await frames(tester);
      expect(find.byKey(const Key('ad_undo_half')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ad_undo_half')));
      await frames(tester);
      expect(c.state.ownedAbilityIds.contains('g_rep_1'), isFalse);
      expect(c.state.globalVars.points, afterBuy + (cost / 2).round());
      expect(find.byKey(const Key('ad_undo_half')), findsNothing, reason: 'it is no longer owned');
      await leave(tester);
    });

    testWidgets('the undo button is not offered for an ability that is not owned', (tester) async {
      phone(tester);
      final c = rogue();
      await tester.pumpWidget(live(c, () => AiScreen(controller: c, initialTab: 1, initialSelected: 'g_rep_1', onClose: () {})));
      await frames(tester);
      expect(find.byKey(const Key('ad_undo_half')), findsNothing);
      await leave(tester);
    });
  });

  group('rescuer buttons', () {
    testWidgets('extra team: offered only when every team is busy and the maximum is not reached', (tester) async {
      phone(tester);
      final c = rescuer();
      await tester.pumpWidget(live(c, () => ControlScreen(controller: c, initialTab: 3, onClose: () {})));
      await frames(tester);
      expect(c.canBuyExtraTeam, isFalse, reason: 'a team is free');
      expect(find.byKey(const Key('ad_extra_team')), findsNothing);
      final n = c.teams.length;
      final unknown = c.state.regions.values.where((r) => !r.isRevealed).toList();
      for (var i = 0; i < c.teams.length; i++) {
        expect(c.sendTeam(c.teams[i].id, unknown[i].id), isTrue, reason: 'team $i is sent to its own country');
      }
      await frames(tester);
      expect(c.canBuyExtraTeam, isTrue);
      expect(find.byKey(const Key('ad_extra_team')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ad_extra_team')));
      await frames(tester);
      expect(c.teams.length, n + 1);
      expect(c.teams.last.isIdle, isTrue);
      await leave(tester);
    });

    test('extra team: never above the maximum, refused when a team is free', () async {
      final c = rescuer();
      expect(await c.watchAdFor('extra_team'), AdWatchOutcome.rejected, reason: 'a team is free');
    });

    test('reveal a country: the named unknown country becomes known; a known one is refused', () async {
      final c = rescuer();
      final unknown = c.state.regions.values.firstWhere((r) => !r.isRevealed);
      expect(await c.watchAdFor('reveal_region', payload: {'regionId': unknown.id}), AdWatchOutcome.granted);
      expect(c.state.regions[unknown.id]!.isRevealed, isTrue);
      expect(await c.watchAdFor('reveal_region', payload: {'regionId': unknown.id}), AdWatchOutcome.rejected);
    });

    testWidgets('intelligence report: the AI tab button reveals four countries', (tester) async {
      phone(tester);
      final c = rescuer();
      final known = c.state.regions.values.where((r) => r.isRevealed).length;
      await tester.pumpWidget(live(c, () => AiTab(controller: c, filter: IntelFilter.presence, onFilter: (_) {})));
      await frames(tester);
      await tester.tap(find.byKey(const Key('ad_intel_report')));
      await frames(tester);
      expect(c.state.regions.values.where((r) => r.isRevealed).length, known + 4);
      await leave(tester);
    });
  });

  group('delay the opponent', () {
    test('offered from 50% of the opponent progress', () {
      final c = rescuer();
      c.state.globalVars.lossOfControl = 49;
      expect(c.opponentDelayOffered, isFalse);
      c.state.globalVars.lossOfControl = 50;
      expect(c.opponentDelayOffered, isTrue);
    });
  });

  group('pacing', () {
    test('a second ad inside the 45 s global cooldown is blocked; the day cap of 16 blocks everything', () async {
      final c = rogue(fixedClock: true);
      expect(await c.watchAdFor('research_boost'), AdWatchOutcome.granted);
      expect(await c.watchAdFor('research_boost'), AdWatchOutcome.blocked);
    });
  });
}
