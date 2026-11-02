import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

void main() {
  group('Directed Action rules (D27)', () {
    late Map<String, dynamic> data;

    setUp(() {
      data = loadTestData();
    });

    test('Action from ability modifies region presence and enforces cooldown', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 42);

      // Buy ability with an action, e.g. r_rsp_1 in rescuer
      final ab = (data['abilities_rescuer']['abilities'] as List)
          .firstWhere((a) => a['action'] != null) as Map<String, dynamic>;
      final abId = ab['id'] as String;

      // Ensure points and prerequisites
      engine.state.globalVars.points = 100;
      final requires = ab['requires'] as List? ?? const [];
      for (final req in requires) {
        engine.state.ownedAbilityIds.add(req as String);
      }

      final buyResult = engine.apply(BuyAbility(abId));
      expect(buyResult.any((e) => e is AbilityBought), isTrue);

      final act = ab['action'] as Map<String, dynamic>;
      final cost = act['costPoints'] as int;
      final cdDays = act['cooldownDays'] as int;
      final val = (act['value'] as num).toDouble();

      final targetRegion = engine.state.regions.values.first;
      final curPres = targetRegion.aiPresence;
      final curPts = engine.state.globalVars.points;

      // Use action
      final useResult = engine.apply(UseAction(abilityId: abId, regionId: targetRegion.id));
      expect(useResult.any((e) => e is ActionUsedEvent), isTrue);
      expect(targetRegion.aiPresence, curPres + val);
      expect(engine.state.globalVars.points, curPts - cost);
      expect(engine.state.cooldowns['action_$abId'], cdDays);

      // Immediate second use should be rejected due to cooldown
      final useAgain = engine.apply(UseAction(abilityId: abId, regionId: targetRegion.id));
      expect(useAgain.any((e) => e is CommandRejected), isTrue);

      // Advancing days counts down cooldown
      for (var i = 0; i < cdDays; i++) {
        engine.step();
      }
      expect(engine.state.cooldowns['action_$abId'], 0);
    });
  });
}

