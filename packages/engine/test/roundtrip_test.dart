import 'dart:convert';
import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

void main() {
  group('State JSON Serialization Round-trip', () {
    late Map<String, dynamic> data;

    setUp(() {
      data = loadTestData();
    });

    test('MatchState round-trips to/from JSON identically', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 12345);

      // Play 25 days with some events and actions
      for (var d = 0; d < 25; d++) {
        engine.step();
      }

      final json1 = engine.state.toJson();
      final str1 = jsonEncode(json1);

      final state2 = MatchState.fromJson(jsonDecode(str1) as Map<String, dynamic>);
      final json2 = state2.toJson();
      final str2 = jsonEncode(json2);

      expect(str2, str1);

      // Continue engine from restored state
      final engine2 = Engine.fromState(data: data, state: state2);
      for (var d = 0; d < 10; d++) {
        engine.step();
        engine2.step();
      }

      final jsonAfter1 = jsonEncode(engine.state.toJson());
      final jsonAfter2 = jsonEncode(engine2.state.toJson());
      expect(jsonAfter2, jsonAfter1);
    });
  });
}

