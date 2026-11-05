import 'dart:convert';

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
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11d (docs/G11_SPEC.md 3.2): save every 10 days, on leaving and on going to the background; resume from the menu;
/// automatic pause in the background; the pause menu on the back button.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MatchSaveStore.hasSave.value = false;
  });

  MatchController fresh({String type = 'research', int seed = 21}) {
    final c = MatchController(
      scenarioId: 'free_rogue',
      difficulty: 'normal',
      seed: seed,
      config: NewGameConfig(aiTypeId: type, aiName: 'Zevex-42', labPicks: {'launch': 'lab_l1', 'economy': 'lab_e1'}),
    )..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    return c;
  }

  void advance(MatchController c, int days) {
    for (var i = 0; i < days; i++) {
      c.stepDay();
      final p = c.pendingEvent;
      if (p != null) c.chooseEventChoice(p['id'] as String, 0);
    }
  }

  group('the save', () {
    test('round trip: the resumed match is the saved one and goes on exactly as the original would', () {
      final a = fresh();
      addTearDown(a.dispose);
      a.state.globalVars.points = 300;
      a.buyAbility('g_rep_1');
      advance(a, 23);
      final json = jsonDecode(jsonEncode(a.snapshot().toJson())) as Map<String, dynamic>; // through real JSON text
      final save = MatchSave.fromJson(json);
      expect(save.day, 23);
      expect(save.config!.aiName, 'Zevex-42');
      expect(save.config!.labPicks, {'launch': 'lab_l1', 'economy': 'lab_e1'});

      final b = MatchController(scenarioId: save.scenarioId, difficulty: save.difficulty, seed: save.seed, config: save.config, resumeFrom: save)..init();
      addTearDown(b.dispose);
      expect(b.speed, 0, reason: 'a resumed match waits for the player');
      expect(b.state.day, 23);
      expect(b.state.ownedAbilityIds, a.state.ownedAbilityIds);
      expect(b.state.aiTypeId, 'research');
      expect(b.aiName, 'Zevex-42');
      expect(b.newsHistory.length, a.newsHistory.length.clamp(0, 30));
      expect(jsonEncode(b.state.toJson()), jsonEncode(a.state.toJson()));

      advance(a, 8);
      advance(b, 8);
      expect(jsonEncode(b.state.toJson()), jsonEncode(a.state.toJson()), reason: 'the random stream was saved too: both matches stay identical');
    });

    test('the store keeps one save, tells the menu, drops a broken save and clears', () async {
      expect(await MatchSaveStore.load(), isNull);
      expect(MatchSaveStore.hasSave.value, isFalse);
      final c = fresh();
      addTearDown(c.dispose);
      await MatchSaveStore.save(c.snapshot());
      expect(MatchSaveStore.hasSave.value, isTrue);
      final back = await MatchSaveStore.load();
      expect(back!.scenarioId, 'free_rogue');
      await MatchSaveStore.clear();
      expect(MatchSaveStore.hasSave.value, isFalse);
      expect(await MatchSaveStore.load(), isNull);

      SharedPreferences.setMockInitialValues({'zero_oversight_match_v1': '{not json'});
      expect(await MatchSaveStore.load(), isNull, reason: 'a broken save is dropped, never fatal');
      expect((await SharedPreferences.getInstance()).containsKey('zero_oversight_match_v1'), isFalse);
      SharedPreferences.setMockInitialValues({'zero_oversight_match_v1': jsonEncode({'version': 99})});
      expect(await MatchSaveStore.load(), isNull, reason: 'an unknown version is dropped too');
    });

    test('autosave: every 10 days; saveNow removes the save once the match is over', () async {
      final c = fresh();
      addTearDown(c.dispose);
      advance(c, 9);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(await MatchSaveStore.load(), isNull, reason: 'nothing yet before day 10');
      advance(c, 1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect((await MatchSaveStore.load())!.day, 10);
      advance(c, 10);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect((await MatchSaveStore.load())!.day, 20);
      c.state.ended = true; // the match is over
      await c.saveNow();
      expect(MatchSaveStore.hasSave.value, isFalse);
      expect(await MatchSaveStore.load(), isNull);
    });

    test('a scenario match can be saved and resumed too', () {
      final c = MatchController(scenarioId: 's2_open_weights', difficulty: 'normal', seed: 5)..init();
      addTearDown(c.dispose);
      c.setSpeed(0);
      advance(c, 12);
      final save = MatchSave.fromJson(jsonDecode(jsonEncode(c.snapshot().toJson())) as Map<String, dynamic>);
      expect(save.config, isNull);
      final r = MatchController(scenarioId: save.scenarioId, difficulty: save.difficulty, seed: save.seed, resumeFrom: save)..init();
      addTearDown(r.dispose);
      expect(r.state.day, 12);
      expect(jsonEncode(r.state.toJson()), jsonEncode(c.state.toJson()));
    });
  });

  Widget app(Widget home) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('menu: "continue match" appears only when a save exists and opens the saved match', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(const HomeScreen()));
    await tester.pump();
    expect(find.byKey(const Key('menu_continue')), findsNothing);

    final c = fresh();
    advance(c, 14);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50))); // let the day-10 autosave finish first
    await tester.runAsync(() => MatchSaveStore.save(c.snapshot()));
    c.dispose();
    await tester.pump();
    expect(find.byKey(const Key('menu_continue')), findsOneWidget);

    await tester.tap(find.byKey(const Key('menu_continue')));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await settle(tester);
    expect(find.byType(MatchScreen), findsOneWidget);
    final screen = tester.widget<MatchScreen>(find.byType(MatchScreen));
    expect(screen.resume!.day, 14);
    expect(find.byKey(const Key('welcome_card')), findsNothing, reason: 'no start sequence on a resumed match');
    expect(find.byKey(const Key('start_choice_card')), findsNothing);
    expect(find.byKey(const Key('btn_ai')), findsOneWidget);
    // leave the match without ending it, so no ticker is left running
    tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
    await settle(tester);
  });

  testWidgets('the back button opens the pause menu (continue / restart / home), the clock stands still meanwhile', (tester) async {
    phone(tester);
    final c = fresh();
    addTearDown(c.dispose);
    advance(c, 3);
    c.state.unlockedSpeeds.add(2);
    c.setSpeed(2);
    await tester.pumpWidget(app(MatchScreen(scenarioId: 'free_rogue', difficulty: 'normal', controller: c, startSequence: false, introZoom: false)));
    await tester.pump();
    expect(find.byKey(const Key('pause_card')), findsNothing);

    await tester.state<NavigatorState>(find.byType(Navigator).first).maybePop();
    await settle(tester);
    expect(find.byKey(const Key('pause_card')), findsOneWidget);
    expect(c.speed, 0);
    expect(find.byKey(const Key('pause_restart')), findsOneWidget);
    expect(find.byKey(const Key('pause_home')), findsOneWidget);

    await tester.tap(find.byKey(const Key('pause_continue')));
    await settle(tester);
    expect(find.byKey(const Key('pause_card')), findsNothing);
    expect(c.speed, 2, reason: 'the speed before the pause comes back');
    c.setSpeed(0);
    await tester.pump();
  });

  testWidgets('going to the background pauses the match and saves it', (tester) async {
    phone(tester);
    final c = fresh();
    addTearDown(c.dispose);
    advance(c, 4);
    c.setSpeed(1);
    await tester.pumpWidget(app(MatchScreen(scenarioId: 'free_rogue', difficulty: 'normal', controller: c, startSequence: false, introZoom: false)));
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    expect(c.speed, 0);
    expect(MatchSaveStore.hasSave.value, isTrue);
    final saved = await tester.runAsync(() => MatchSaveStore.load());
    expect(saved!.day, 4);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(c.speed, 0, reason: 'coming back does not restart the clock by itself');
  });
}
