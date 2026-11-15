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
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/widgets/event_dialog.dart';

/// G11i: the five windows of free play (docs/G11_SPEC.md 3.4) really appear, one test each: the welcome, the first breach, the
/// discovery, a decision (the new data/free_events.json) and the end.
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
  });

  tearDown(() => AdsHub.service = FakeAdService());

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  Widget app(Widget home) => MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  MatchController free(String scenario, {bool start = true, int seed = 7}) {
    final config = scenario == 'free_rogue' ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42') : NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1');
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: seed, config: config)..init();
    c.setSpeed(0);
    if (start) {
      c.chooseStartRegion('amavi');
      c.setSpeed(0);
    }
    addTearDown(c.dispose);
    return c;
  }

  Future<void> openMatch(WidgetTester tester, MatchController c) async {
    phone(tester);
    await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
    await frames(tester);
  }

  testWidgets('1. the welcome window opens first in a free match', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(MatchScreen(
      scenarioId: 'free_rogue',
      difficulty: 'normal',
      seed: 7,
      setup: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'),
    )));
    await frames(tester);
    expect(find.byKey(const Key('welcome_card')), findsOneWidget);
    await tester.tap(find.byKey(const Key('welcome_ok')));
    await frames(tester);
    expect(find.byKey(const Key('welcome_card')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  for (final scenario in ['free_rogue', 'free_rescuer']) {
    testWidgets('2. $scenario: the first breach opens its window once, and the clock waits for the answer', (tester) async {
      final c = free(scenario);
      await openMatch(tester, c);
      expect(find.byKey(const Key('info_window_first_breach')), findsNothing);
      // the AI takes a second country
      final other = c.state.regions.values.firstWhere((r) => r.id != 'amavi' && c.neighborsOf('amavi').contains(r.id));
      other.aiPresence = 40;
      c.setSpeed(1);
      c.stepDay();
      await frames(tester);
      expect(c.pendingInfo?.id, InfoWindow.firstBreach);
      expect(find.byKey(const Key('info_window_first_breach')), findsOneWidget);
      expect(c.speed, 0, reason: 'the match waits while the window is open');
      await tester.tap(find.byKey(const Key('info_ok_first_breach')));
      await frames(tester);
      expect(find.byKey(const Key('info_window_first_breach')), findsNothing);
      // another window may follow (the discovery): answer whatever is pending
      for (var i = 0; i < 3 && c.pendingInfo != null; i++) {
        await tester.pump(const Duration(milliseconds: 2500)); // G18: the next window opens 2 seconds after the previous one closed
        await frames(tester);
        await tester.tap(find.byKey(Key('info_ok_${c.pendingInfo!.id}')));
        await frames(tester);
      }
      expect(c.pendingInfo, isNull);
      expect(c.speed, 1, reason: 'the speed of before the windows comes back');
      // a second breach does not open it again
      final third = c.state.regions.values.firstWhere((r) => r.id != 'amavi' && r.id != other.id && r.aiPresence < 5);
      third.aiPresence = 40;
      c.stepDay();
      await frames(tester);
      expect(find.byKey(const Key('info_window_first_breach')), findsNothing);
      c.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('3. the discovery window opens when the world finds the AI (rogue)', (tester) async {
    final c = free('free_rogue');
    await openMatch(tester, c);
    c.state.globalVars.countermeasureProgress = 40; // the humans have started to move: undetected is over
    c.state.day = 25; // G17: the AI player is discovered from day 20 on a quiet match (normal)
    c.setSpeed(1);
    c.stepDay();
    await frames(tester);
    final ids = <String>[];
    // the first breach may come before it: answer windows until the discovery shows
    for (var i = 0; i < 3 && find.byKey(const Key('info_window_discovery')).evaluate().isEmpty; i++) {
      final id = c.pendingInfo?.id;
      if (id == null) break;
      ids.add(id);
      await tester.tap(find.byKey(Key('info_ok_$id')));
      await frames(tester);
    }
    expect(find.byKey(const Key('info_window_discovery')), findsOneWidget);
    final l = AppLocalizations.of(tester.element(find.byType(MatchScreen)));
    expect(find.text(l.windowDiscoveryRogue), findsOneWidget);
    await tester.tap(find.byKey(const Key('info_ok_discovery')));
    await frames(tester);
    expect(find.byKey(const Key('info_window_discovery')), findsNothing);
    c.setSpeed(0);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('3b. the discovery window opens for the rescuer when the AI is identified', (tester) async {
    final c = free('free_rescuer');
    await openMatch(tester, c);
    c.state.globalVars.lossOfControl = 40;
    c.setSpeed(1);
    c.stepDay();
    await frames(tester);
    for (var i = 0; i < 3 && find.byKey(const Key('info_window_discovery')).evaluate().isEmpty; i++) {
      final id = c.pendingInfo?.id;
      if (id == null) break;
      await tester.tap(find.byKey(Key('info_ok_$id')));
      await frames(tester);
    }
    expect(find.byKey(const Key('info_window_discovery')), findsOneWidget);
    final l = AppLocalizations.of(tester.element(find.byType(MatchScreen)));
    expect(find.text(l.windowDiscoveryRescuer), findsOneWidget);
    await tester.tap(find.byKey(const Key('info_ok_discovery')));
    await frames(tester);
    c.setSpeed(0);
    await tester.pumpWidget(const SizedBox());
  });

  for (final scenario in ['free_rogue', 'free_rescuer']) {
    testWidgets('4. $scenario: a decision window opens with its effects shown under every choice', (tester) async {
      final c = free(scenario);
      // days pass until the engine offers a decision (D81: not before day 10)
      for (var i = 0; i < 200 && c.pendingEvent == null; i++) {
        c.stepDay();
      }
      final ev = c.pendingEvent;
      expect(ev, isNotNull, reason: 'a free match offers decisions now');
      expect((ev!['id'] as String).startsWith('free_d_'), isTrue);
      expect(c.state.day, greaterThanOrEqualTo(10));
      await openMatch(tester, c);
      expect(find.byType(EventDialog), findsOneWidget);
      for (var i = 0; i < (ev['choices'] as List).length; i++) {
        final fx = tester.widget<Text>(find.byKey(Key('event_choice_effects_$i'))).data!;
        expect(fx, isNot(contains('None')), reason: 'a numeric effect under choice $i: $fx');
        expect(fx, matches(RegExp(r'[+−×=]')));
      }
      c.chooseEventChoice(ev['id'] as String, 0);
      await frames(tester);
      c.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('5. the end window (the result) opens in a free match', (tester) async {
    final c = free('free_rogue');
    await openMatch(tester, c);
    c.state.globalVars.autonomyProgress = 100;
    for (var i = 0; i < 4 && !c.isFinished; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
    await frames(tester);
    expect(find.byType(MatchResultScreen), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
