// ignore_for_file: non_constant_identifier_names, constant_identifier_names
import 'package:test/test.dart';

import 'test_helper.dart';

void main() {
  group('Manual formula verifications (GAME_DESIGN §3-§6)', () {
    late Map<String, dynamic> data;

    setUp(() {
      data = loadTestData();
    });

    test('Spread inflow, growth and decay calculations match manual numbers', () {
      final constants = data['balance']['constants'] as Map<String, dynamic>;
      final spreadBase = (constants['spreadBase'] as num).toDouble(); // 1.6
      final growthBase = (constants['growthBase'] as num).toDouble(); // 2.2
      final decayBase = (constants['decayBase'] as num).toDouble(); // 0.35

      const c_i = 80;
      const c_j = 60;
      const L_ji = 1.0 * ((c_i + c_j) / 200.0); // 0.7
      const P_j = 50.0;
      const P_i = 20.0;
      const o_i = 20.0;
      const t_i = 50.0;
      const k_i = 80;
      const C = 25.0;
      const S = 30.0;

      final expectedInflow = spreadBase * 1.0 * (L_ji * (P_j / 100.0)) * (1.0 - 0.6 * o_i / 100.0) * (1.0 - 0.3 * t_i / 100.0);
      final expectedGrowth = growthBase * 1.0 * (P_i / 100.0) * (1.0 - P_i / 100.0) * (0.5 + k_i / 200.0) * (0.6 + C / 250.0) * (1.0 - 0.5 * o_i / 100.0);
      final expectedDecay = decayBase * (o_i / 100.0) * (1.0 - S / 150.0);
      final expectedDeltaP = expectedInflow + expectedGrowth - expectedDecay;

      expect(expectedInflow, closeTo(0.41888, 0.0001));
      expect(expectedGrowth, closeTo(0.19952, 0.0001));
      expect(expectedDecay, closeTo(0.05600, 0.0001));
      expect(expectedDeltaP, closeTo(0.56240, 0.0001));
    });

    test('Rescuer LoC, containment, capability and stealth formulas match exact numbers', () {
      final constants = data['balance']['constants'] as Map<String, dynamic>;
      final locBase = (constants['locBase'] as num).toDouble(); // 1.1
      final locRecover = (constants['locRecover'] as num).toDouble(); // 0.45
      final contBase = (constants['contBase'] as num).toDouble(); // 1.0
      final capBase = (constants['capBase'] as num).toDouble(); // 0.9

      const P_w = 0.25;
      const P_c = 0.30;
      const Og = 40.0;
      const T = 60.0;
      const C = 30.0;
      const S = 40.0;
      const aiGrowthRate = 1.0;
      const R_cont = 0.5;

      final deltaLoC = locBase * aiGrowthRate * P_w * (1.0 - 0.5 * Og / 100.0) * (0.5 + C / 200.0) -
          locRecover * (Og / 100.0) * (T / 100.0);
      // 1.1 * 1.0 * 0.25 * 0.8 * 0.65 - 0.45 * 0.4 * 0.6 = 0.143 - 0.108 = 0.035
      expect(deltaLoC, closeTo(0.035, 0.0001));

      final deltaCont = contBase * R_cont * (0.5 + Og / 200.0) * (1.0 - S / 200.0);
      // 1.0 * 0.5 * 0.7 * 0.8 = 0.28
      expect(deltaCont, closeTo(0.28, 0.0001));

      final deltaC = capBase * aiGrowthRate * P_c * (1.0 - C / 100.0);
      // 0.9 * 1.0 * 0.3 * 0.7 = 0.189
      expect(deltaC, closeTo(0.189, 0.0001));
    });

    test('Rogue AI autonomy and countermeasures formulas match exact numbers', () {
      final constants = data['balance']['constants'] as Map<String, dynamic>;
      final autBase = (constants['autBase'] as num).toDouble(); // 0.9
      final cmBase = (constants['cmBase'] as num).toDouble(); // 1.0
      final cmReg = (constants['cmReg'] as num).toDouble(); // 0.25

      const C = 20.0;
      const P_c = 0.4;
      const R_aut = 0.2;
      const HRR = 1.2;
      const A = 30.0;
      const Og = 50.0;
      const S = 30.0;
      const RS = 1.1;
      const T = 40.0;

      final deltaAut = autBase * (0.3 + C / 100.0) * (0.3 + P_c) * (1.0 + R_aut);
      // 0.9 * 0.5 * 0.7 * 1.2 = 0.378
      expect(deltaAut, closeTo(0.378, 0.0001));

      final deltaCm = cmBase * HRR * (0.2 + A / 100.0) * (0.3 + Og / 100.0) * (1.0 - S / 150.0) +
          cmReg * RS * (1.0 - T / 100.0);
      // 1.0 * 1.2 * 0.5 * 0.8 * 0.8 + 0.25 * 1.1 * 0.6 = 0.384 + 0.165 = 0.549
      expect(deltaCm, closeTo(0.549, 0.0001));
    });
  });
}

