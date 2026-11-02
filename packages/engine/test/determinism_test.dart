import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

void main() {
  group('Determinism 20 seeds x 6 scenarios', () {
    late Map<String, dynamic> data;

    setUp(() {
      data = loadTestData();
    });

    test('Identical seed and scenario produce byte-identical states', () {
      final scenarios = [
        's1_first_signal',
        's2_open_weights',
        's3_brownout',
        's4_silent_partner',
        's5_broken_trust',
        's6_the_leap',
      ];

      for (final scId in scenarios) {
        for (var s = 1; s <= 20; s++) {
          final seed = s * 10007;

          final engine1 = Engine(data: data, scenarioId: scId, seed: seed);
          final engine2 = Engine(data: data, scenarioId: scId, seed: seed);

          // Run 40 days
          for (var d = 0; d < 40; d++) {
            // If pending event choice, choose first choice deterministically
            if (engine1.state.pendingEvent != null) {
              engine1.apply(ChooseEvent(engine1.state.pendingEvent!['id'] as String, 0));
            }
            if (engine2.state.pendingEvent != null) {
              engine2.apply(ChooseEvent(engine2.state.pendingEvent!['id'] as String, 0));
            }

            engine1.step();
            engine2.step();
          }

          final str1 = jsonEncode(engine1.state.toJson());
          final str2 = jsonEncode(engine2.state.toJson());

          final hash1 = sha256.convert(utf8.encode(str1)).toString();
          final hash2 = sha256.convert(utf8.encode(str2)).toString();

          expect(hash2, hash1, reason: 'Failed determinism for $scId with seed $seed');
        }
      }
    });
  });
}

