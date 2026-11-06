import 'dart:convert';
import 'dart:io';

import 'package:engine/engine.dart';
import 'package:test/test.dart';

/// G11g: the calibration knobs are data (balance.json, ai_types.json, ads_config.json) and the engine only reads them.
void main() {
  Map<String, dynamic> load() {
    final names = [
      'scenarios', 'balance', 'regions', 'abilities_rescuer', 'abilities_rogue', 'ads_config', 'lab_features', 'economy',
      'actions', 'ai_types', 'free_play', 'free_events', 'free_strikes', 'lab_slots', 'network', 'ui_strings',
    ];
    final root = Directory('../../data').existsSync() ? '../../data' : 'data';
    return {for (final n in names) n: jsonDecode(File('$root/$n.json').readAsStringSync()) as Map<String, dynamic>};
  }

  late Map<String, dynamic> data;
  setUp(() => data = load());

  Map<String, dynamic> params(String type) =>
      (((data['ai_types'] as Map)['types'] as List).firstWhere((t) => t['id'] == type) as Map)['params'] as Map<String, dynamic>;

  group('type pace knobs', () {
    test('autonomyMult of any type comes from the data; neutral when absent', () {
      for (final t in ['chat', 'finance', 'swarm', 'military', 'research', 'network']) {
        final r = AiTypeRules.fromData(data['ai_types'] as Map<String, dynamic>, t, role: 'rogue_ai');
        expect(r.autonomyMult, (params(t)['autonomyMult'] as num).toDouble(), reason: t);
      }
      // G11i: every type has its pace now; a type with none stays neutral
      (((data['ai_types'] as Map)['types'] as List).firstWhere((t) => t['id'] == 'chat')['params'] as Map).remove('autonomyMult');
      expect(AiTypeRules.fromData(data['ai_types'] as Map<String, dynamic>, 'chat', role: 'rogue_ai').autonomyMult, 1.0);
    });

    test('rescuerSpreadMult scales the spread of the AI only when the player is the rescuer', () {
      final ai = data['ai_types'] as Map<String, dynamic>;
      for (final t in ['chat', 'finance', 'swarm', 'military', 'research', 'network']) {
        // G12: the Normal level also carries the optional per-type `rescuerNormalMult` (set on the beginner)
        final side = (params(t)['rescuerSpreadMult'] as num).toDouble() * ((params(t)['rescuerNormalMult'] as num?)?.toDouble() ?? 1.0);
        final rogue = AiTypeRules.fromData(ai, t, role: 'rogue_ai');
        final rescuer = AiTypeRules.fromData(ai, t, role: 'rescuer', difficulty: 'normal');
        expect(rescuer.linkMult(sea: false), closeTo(rogue.linkMult(sea: false) * side, 1e-9), reason: t);
        expect(rescuer.linkMult(sea: true), closeTo(rogue.linkMult(sea: true) * side, 1e-9), reason: t);
      }
      (((ai['types'] as List).firstWhere((t) => t['id'] == 'chat')['params']) as Map)
        ..remove('rescuerSpreadMult')
        ..remove('rescuerNormalMult');
      expect(AiTypeRules.fromData(ai, 'chat', role: 'rescuer').linkMult(sea: false), 1.0);
    });

    test('the validator accepts the shipped pace knobs and refuses a wild one', () {
      expect(DataValidator(load()).validateAll().isValid, isTrue);
      final bad = load();
      (((bad['ai_types'] as Map)['types'] as List)[2]['params'] as Map)['autonomyMult'] = 9.0;
      final r = DataValidator(bad).validateAll();
      expect(r.errors.any((e) => e.contains('autonomyMult')), isTrue);
      final bad2 = load();
      (((bad2['ai_types'] as Map)['types'] as List)[3]['params'] as Map)['rescuerSpreadMult'] = 0.01;
      expect(DataValidator(bad2).validateAll().errors.any((e) => e.contains('rescuerSpreadMult')), isTrue);
    });
  });

  group('free-play difficulty', () {
    test('a free scenario may carry its own Hard / Expert multipliers and its own scope; the validator checks them', () {
      final ov = ((data['balance'] as Map)['scenarioOverrides'] as Map);
      for (final id in ['free_rogue', 'free_rescuer']) {
        final o = ov[id] as Map;
        expect(o['difficultyHardMult'], isA<num>(), reason: id);
        expect(o['difficultyExpertMult'] as num, greaterThanOrEqualTo(o['difficultyHardMult'] as num), reason: id);
      }
      final bad = load();
      (((bad['balance'] as Map)['scenarioOverrides'] as Map)['free_rogue'] as Map)['difficultyHardMult'] = 3.0;
      expect(DataValidator(bad).validateAll().errors.any((e) => e.contains('difficultyHardMult')), isTrue);
    });

    test('Hard and Expert make the free rogue game harder (G11m): more strikes (3 / 4 / 5) and dearer abilities after every purchase', () {
      Engine make(String difficulty) {
        final e = Engine(data: data, scenarioId: 'free_rogue', difficulty: difficulty, seed: 3, aiTypeId: 'chat');
        e.apply(const ChooseStartRegion('amavi'));
        return e;
      }

      expect([for (final d in ['normal', 'hard', 'expert']) make(d).strikePlan.length], [3, 4, 5]);
      final abilities = (data['abilities_rogue']['abilities'] as List).cast<Map<String, dynamic>>();
      int priceAfterBuying(String difficulty) {
        final e = make(difficulty);
        e.state.globalVars.points = 900;
        var bought = 0;
        for (final a in abilities) {
          if (bought == 4) break;
          if (e.apply(BuyAbility(a['id'] as String)).every((x) => x is! CommandRejected)) bought++;
        }
        final next = abilities.firstWhere((a) => !e.state.ownedAbilityIds.contains(a['id']));
        return e.abilityCostOf(next['id'] as String)!;
      }

      expect(priceAfterBuying('expert'), greaterThan(priceAfterBuying('normal')));
    });

    test('the rescuer of the free mode is harder on Expert than on Normal through its own scope', () {
      double loss(String difficulty) {
        // G11o: the strikes (3 / 4 / 5, each with its own luck) are left out so that only the AI's own multiplier of the level is
        // measured, and three matches are summed (the crossing delay makes one match noisy)
        var total = 0.0;
        for (final seed in [4, 5, 6]) {
          final d = load();
          for (final k in ['normal', 'hard', 'expert']) {
            (((d['free_strikes'] as Map)['schedule'] as Map)['count'] as Map)[k] = 0;
          }
          final e = Engine(data: d, scenarioId: 'free_rescuer', difficulty: difficulty, seed: seed, aiTypeId: 'chat');
          e.apply(const ChooseStartRegion('amavi'));
          for (var i = 0; i < 120 && !e.state.ended; i++) {
            if (e.state.pendingEvent != null) e.apply(ChooseEvent(e.state.pendingEvent!['id'] as String, 0));
            e.step();
            total += e.state.regions.values.fold(0.0, (a, r) => a + r.aiPresence);
          }
        }
        return total;
      }

      expect(loss('expert'), greaterThan(loss('normal')));
    });
  });

  group('G11h points reading scale', () {
    test('G12: the data carries x1 for both roles (one scale), and the validator requires both', () {
      final scale = ((data['balance'] as Map)['constants'] as Map)['pointsDisplayScale'] as Map;
      expect(scale['rescuer'], 1);
      expect(scale['rogue_ai'], 1);
      final bad = load();
      (((bad['balance'] as Map)['constants'] as Map)).remove('pointsDisplayScale');
      expect(DataValidator(bad).validateAll().errors.any((e) => e.contains('pointsDisplayScale')), isTrue);
      final bad2 = load();
      ((((bad2['balance'] as Map)['constants'] as Map)['pointsDisplayScale']) as Map)['rescuer'] = 0;
      expect(DataValidator(bad2).validateAll().errors.any((e) => e.contains('pointsDisplayScale.rescuer')), isTrue);
    });
  });

  group('the scenarios are untouched by the free-play calibration', () {
    test('scenarios.json hash and the six scenario overrides of G10d', () {
      final ov = ((data['balance'] as Map)['scenarioOverrides'] as Map);
      expect((ov['s1_first_signal'] as Map)['cmMult'], 0.535);
      expect((ov['s4_silent_partner'] as Map)['cmMult'], 1.83);
      expect((ov['s6_the_leap'] as Map)['opponentPowerMult'], 0.515);
      for (final id in ['s1_first_signal', 's2_open_weights', 's3_brownout', 's4_silent_partner', 's5_broken_trust', 's6_the_leap']) {
        expect((ov[id] as Map).containsKey('difficultyHardMult'), isFalse, reason: '$id keeps the global Hard multiplier');
        expect((ov[id] as Map).containsKey('difficultyScope'), isFalse, reason: '$id keeps the global scope');
      }
    });
  });
}
