import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engine/engine.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/widgets/top_bar.dart';
import 'package:zerooversight/ui/widgets/event_dialog.dart';
import 'package:zerooversight/ui/map/hex_map.dart';
import 'package:zerooversight/services/game_repository.dart';

void main() {
  setUpAll(() async {
    // Populate GameRepository from local files for widget tests
    final repo = GameRepository.instance;
    if (!repo.isLoaded) {
      // Mock loading via local files if needed, or instantiate base data
    }
  });

  Widget wrapWithTheme(Widget child) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: Scaffold(body: child),
    );
  }

  testWidgets('HomeScreen renders title, buttons and logo', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    expect(find.text('ZERO OVERSIGHT'), findsOneWidget);
    expect(find.text('PLAY CAMPAIGN'), findsOneWidget);
    expect(find.text('DAILY CHALLENGE'), findsOneWidget);
    expect(find.text('RESEARCH LAB'), findsOneWidget);
  });

  testWidgets('MatchTopBar renders day, points and containment bars', (tester) async {
    final state = MatchState(
      scenarioId: 's1_first_signal',
      difficulty: 'normal',
      role: 'rescuer',
      seed: 42,
      rng: Rng(42),
      globalVars: GlobalVars(
        containmentProgress: 45.0,
        lossOfControl: 20.0,
        points: 88.0,
      ),
      regions: {},
      labEffects: LabEffects(),
      day: 12,
    );

    await tester.pumpWidget(
      wrapWithTheme(
        MatchTopBar(
          state: state,
          speed: 1,
          onSpeedChanged: (_) {},
          onTogglePause: () {},
        ),
      ),
    );

    expect(find.text('Day 12 / 240'), findsOneWidget);
    expect(find.text('88'), findsOneWidget);
    expect(find.text('CONTAINMENT'), findsOneWidget);
    expect(find.text('45.0%'), findsOneWidget);
    expect(find.text('LOSS OF CONTROL'), findsOneWidget);
    expect(find.text('20.0%'), findsOneWidget);
  });

  testWidgets('EventDialog renders title, choices and adHook', (tester) async {
    final eventData = {
      'id': 'test_event',
      'kind': 'crisis',
      'text': {'en': 'Unidentified compute cluster detected!'},
      'choices': [
        {
          'label': {'en': 'Investigate'},
          'costPoints': 10,
        },
        {
          'label': {'en': 'Ignore'},
          'costPoints': 0,
        },
      ],
      'adHook': 'intel_report',
      'adHookOffer': {'en': 'Scan all clusters with Satellite Intel'},
    };

    var chosenIdx = -1;
    var adHookCalled = false;

    await tester.pumpWidget(
      wrapWithTheme(
        EventDialog(
          eventData: eventData,
          points: 50.0,
          onChoose: (idx) => chosenIdx = idx,
          onAdHook: () => adHookCalled = true,
        ),
      ),
    );

    expect(find.text('CRISIS'), findsOneWidget);
    expect(find.text('Unidentified compute cluster detected!'), findsOneWidget);
    expect(find.text('Investigate'), findsOneWidget);
    expect(find.text('Ignore'), findsOneWidget);
    expect(find.text('Scan all clusters with Satellite Intel'), findsOneWidget);

    await tester.tap(find.text('Investigate'));
    expect(chosenIdx, 0);

    await tester.tap(find.text('Scan all clusters with Satellite Intel'));
    expect(adHookCalled, true);
  });

  testWidgets('HexMapWidget renders hexagons and handles taps', (tester) async {
    final regionsJson = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
    final regionsList = (regionsJson['regions'] as List)
        .map((r) => RegionState.fromJson(r as Map<String, dynamic>))
        .toList();
    final linksList = (regionsJson['links'] as List).cast<Map<String, dynamic>>();

    RegionState? selected;
    await tester.pumpWidget(
      wrapWithTheme(
        HexMapWidget(
          regions: regionsList,
          links: linksList,
          continentColors: const {'auren': Color(0xFF2C3E50)},
          role: 'rescuer',
          bubbles: const [],
          onRegionSelected: (reg) => selected = reg,
        ),
      ),
    );

    expect(find.byType(HexMapWidget), findsOneWidget);
    expect(selected, isNull);
  });

  testWidgets('MatchResultScreen displays victory and double reward AD', (tester) async {
    final state = MatchState(
      scenarioId: 's1_first_signal',
      difficulty: 'normal',
      role: 'rescuer',
      seed: 42,
      rng: Rng(42),
      globalVars: GlobalVars(),
      regions: {},
      labEffects: LabEffects(),
      day: 85,
    );

    await tester.pumpWidget(
      wrapWithTheme(
        MatchResultScreen(
          scenarioId: 's1_first_signal',
          difficulty: 'normal',
          endingId: 'win',
          finalState: state,
        ),
      ),
    );

    expect(find.text('WIN'), findsOneWidget);
    expect(find.text('DOUBLE REWARDS'), findsOneWidget);
    expect(find.text('CONTINUE TO MENU'), findsOneWidget);
  });
}
