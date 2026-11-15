import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/points_scale.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/core/plurals.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/widgets/action_tile.dart';
import 'package:zerooversight/ui/widgets/effect_summary.dart';
import 'package:zerooversight/ui/widgets/event_dialog.dart';
import 'package:zerooversight/ui/widgets/top_bar.dart';

/// G11h: the rescuer reads its points on a x10 scale (data/balance.json pointsDisplayScale) so "+10 points" is the same
/// for both roles; the counter, the prices, the rewards and the share card all use it, and the engine's unit never changes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  Widget app(Widget home) => MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: home),
      );

  MatchState state(String role, double points) => MatchState(
        scenarioId: role == 'rescuer' ? 'free_rescuer' : 'free_rogue',
        difficulty: 'normal',
        role: role,
        seed: 1,
        rng: Rng(1),
        globalVars: GlobalVars(points: points),
        regions: {},
        labEffects: LabEffects(),
        day: 30,
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  test('G12: the scale comes from the data: x1 for both roles (the rescuer reads tens, like the AI)', () {
    expect(PointsScale.of('rescuer'), 1);
    expect(PointsScale.of('rogue_ai'), 1);
    expect(PointsScale.shown(4, 'rescuer'), 4);
    expect(PointsScale.shown(4, 'rogue_ai'), 4);
  });

  test('"+points" shows the same amount (+8, G12b) for both roles (one scale)', () {
    for (final id in ['free_rogue', 'free_rescuer']) {
      final c = MatchController(scenarioId: id, difficulty: 'normal', seed: 3, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
      c.setSpeed(0);
      addTearDown(c.dispose);
      expect(c.shownPointsBoost, 8, reason: id);
    }
  });

  testWidgets('the top bar counter reads on the role scale', (tester) async {
    phone(tester);
    await tester.pumpWidget(app(MatchTopBar(state: state('rescuer', 8.8), speed: 1, onSpeedChanged: (_) {}, onTogglePause: () {}, ticker: const SizedBox())));
    expect(find.text('9'), findsOneWidget);
    await tester.pumpWidget(app(MatchTopBar(state: state('rogue_ai', 8.8), speed: 1, onSpeedChanged: (_) {}, onTogglePause: () {}, ticker: const SizedBox())));
    expect(find.text('9'), findsOneWidget);
  });

  testWidgets('a decision shows its price and its points effect on the scale', (tester) async {
    phone(tester);
    final ev = {
      'id': 'x',
      'kind': 'decision',
      'text': {'en': 'Decide'},
      'choices': [
        {
          'label': {'en': 'Pay'},
          'costPoints': 3,
          'effects': [
            {'op': 'add', 'var': 'points', 'value': 2},
            {'op': 'mul', 'var': 'points', 'value': 1.5},
          ],
        },
      ],
    };
    await tester.pumpWidget(app(EventDialog(eventData: ev, points: 9, pointsScale: 10, onChoose: (_) {})));
    final l = AppLocalizations.of(tester.element(find.byType(EventDialog)));
    expect(find.text(l.eventPtsCost(Plurals.points(l, 30))), findsOneWidget);
    final fx = tester.widget<Text>(find.byKey(const Key('event_choice_effects_0'))).data!;
    expect(fx, contains('+20'));
    expect(fx, contains('×1.5'), reason: 'a multiplier is not an amount of points');
  });

  testWidgets('an action price and an effect summary use the scale', (tester) async {
    phone(tester);
    const option = ActionOption(
      id: 'a', name: {'en': 'Act'}, description: {'en': 'Do'}, cost: 4, harsh: false, cooldownDays: 5, cooldownLeft: 0, block: null, isAbility: false, global: false,
    );
    await tester.pumpWidget(app(ActionTile(option: option, pointsScale: 10, onTap: () {})));
    final l = AppLocalizations.of(tester.element(find.byType(ActionTile)));
    expect(find.text(l.actionCost(Plurals.points(l, 40))), findsOneWidget);
    expect(summarizeEffects(l, [{'op': 'add', 'var': 'points', 'value': 3}], pointsScale: 10), contains('+30'));
    expect(summarizeEffects(l, [{'op': 'add', 'var': 'oversight_global', 'value': 3}], pointsScale: 10), contains('+3 '));
  });

  testWidgets('the end screen (and the share card) show the points on the role scale', (tester) async {
    phone(tester);
    for (final (role, shown) in [('rescuer', '12'), ('rogue_ai', '12')]) {
      final st = state(role, 12)
        ..ended = true
        ..endResult = 'win'
        ..endReason = role == 'rescuer' ? 'containment_achieved' : 'autonomy_achieved';
      await tester.pumpWidget(app(MatchResultScreen(scenarioId: st.scenarioId, difficulty: 'normal', endingId: 'win', finalState: st, learn: true)));
      await tester.pump();
      final row = tester.widget<Text>(find.descendant(of: find.byKey(const Key('result_points')), matching: find.byType(Text)).last);
      expect(row.data, shown, reason: role);
    }
  });
}
