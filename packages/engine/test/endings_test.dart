import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

void main() {
  group('Ending rules (D06)', () {
    late Map<String, dynamic> data;

    setUp(() {
      data = loadTestData();
    });

    test('Rescuer regular win', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 1);
      engine.state.globalVars.containmentProgress = 100.0;
      engine.state.globalVars.lossOfControl = 40.0;
      engine.state.day = 150;

      final events = engine.step();
      final matchEnd = events.whereType<MatchEnded>().firstOrNull;
      expect(matchEnd, isNotNull);
      expect(matchEnd!.result, 'win');
      expect(engine.state.ended, isTrue);
    });

    test('Rescuer narrow win due to high loss of control (>= 65)', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 1);
      engine.state.globalVars.containmentProgress = 100.0;
      engine.state.globalVars.lossOfControl = 68.0;
      engine.state.day = 150;

      final events = engine.step();
      final matchEnd = events.whereType<MatchEnded>().firstOrNull;
      expect(matchEnd, isNotNull);
      expect(matchEnd!.result, 'narrowWin');
    });

    test('Rescuer narrow win due to late day (>= 220)', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 1);
      engine.state.globalVars.containmentProgress = 100.0;
      engine.state.globalVars.lossOfControl = 50.0;
      engine.state.day = 225;

      final events = engine.step();
      final matchEnd = events.whereType<MatchEnded>().firstOrNull;
      expect(matchEnd, isNotNull);
      expect(matchEnd!.result, 'narrowWin');
    });

    test('Rescuer regular lose', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 1);
      engine.state.globalVars.containmentProgress = 40.0;
      engine.state.globalVars.lossOfControl = 82.0;

      final events = engine.step();
      final matchEnd = events.whereType<MatchEnded>().firstOrNull;
      expect(matchEnd, isNotNull);
      expect(matchEnd!.result, 'lose');
    });

    test('Rescuer narrow lose with containment >= 70', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 1);
      engine.state.globalVars.containmentProgress = 75.0;
      engine.state.globalVars.lossOfControl = 81.0;

      final events = engine.step();
      final matchEnd = events.whereType<MatchEnded>().firstOrNull;
      expect(matchEnd, isNotNull);
      expect(matchEnd!.result, 'narrowLose');
    });

    test('Rogue AI regular win vs narrow win', () {
      final engine = Engine(data: data, scenarioId: 's2_open_weights', seed: 1);
      engine.state.globalVars.autonomyProgress = 100.0;
      engine.state.globalVars.countermeasureProgress = 50.0;

      var events = engine.step();
      expect(events.whereType<MatchEnded>().first.result, 'win');

      final engine2 = Engine(data: data, scenarioId: 's2_open_weights', seed: 1);
      engine2.state.globalVars.autonomyProgress = 100.0;
      engine2.state.globalVars.countermeasureProgress = 85.0;

      events = engine2.step();
      expect(events.whereType<MatchEnded>().first.result, 'narrowWin');
    });

    test('Rogue AI regular lose vs narrow lose', () {
      final engine = Engine(data: data, scenarioId: 's2_open_weights', seed: 1);
      engine.state.globalVars.autonomyProgress = 50.0;
      engine.state.globalVars.countermeasureProgress = 100.0;

      var events = engine.step();
      expect(events.whereType<MatchEnded>().first.result, 'lose');

      final engine2 = Engine(data: data, scenarioId: 's2_open_weights', seed: 1);
      engine2.state.globalVars.autonomyProgress = 72.0;
      engine2.state.globalVars.countermeasureProgress = 100.0;

      events = engine2.step();
      expect(events.whereType<MatchEnded>().first.result, 'narrowLose');
    });
  });
}

