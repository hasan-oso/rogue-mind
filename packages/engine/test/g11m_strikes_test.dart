import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11m: the adversary's big strikes in free play - 3 / 4 / 5 a match by difficulty, rising in tier, announced five days ahead,
/// scaled by the difficulty, and never in the six scenarios.
void main() {
  final data = loadTestData();
  final cfg = data['free_strikes'] as Map<String, dynamic>;
  final warn = ((cfg['schedule'] as Map)['warnDays'] as num).toInt();

  String scenarioOf(String role) => role == 'rescuer' ? 'free_rescuer' : 'free_rogue';

  Engine engine(String role, String difficulty, int seed) {
    final e = Engine(data: data, scenarioId: scenarioOf(role), difficulty: difficulty, seed: seed, aiTypeId: role == 'rogue_ai' ? 'chat' : null);
    e.apply(const ChooseStartRegion('amavi'));
    return e;
  }

  test('the plan: 3 / 4 / 5 strikes by difficulty, distinct, inside the days, tiers never fall, the same for the same seed', () {
    final sched = cfg['schedule'] as Map;
    final first = (sched['firstDay'] as num).toInt() - (sched['jitterDays'] as num).toInt();
    final last = (sched['lastDay'] as num).toInt() + (sched['jitterDays'] as num).toInt();
    for (final role in ['rogue_ai', 'rescuer']) {
      for (final (diff, n) in [('normal', 3), ('hard', 4), ('expert', 5)]) {
        for (final seed in [1, 7, 99, 2026]) {
          final plan = engine(role, diff, seed).strikePlan;
          expect(plan.length, n, reason: '$role $diff $seed');
          expect(plan.map((p) => p.id).toSet().length, n, reason: 'no strike twice');
          for (final p in plan) {
            expect(p.day, inInclusiveRange(first, last), reason: p.id);
            expect(p.def['role'], role);
          }
          final days = plan.map((p) => p.day).toList();
          expect([...days]..sort(), days, reason: 'in order of day');
          final tiers = plan.map((p) => (p.def['tier'] as num).toInt()).toList();
          expect([...tiers]..sort(), tiers, reason: 'tiers rise: $tiers');
          expect(engine(role, diff, seed).strikePlan.map((p) => '${p.id}@${p.day}').toList(), plan.map((p) => '${p.id}@${p.day}').toList(), reason: 'deterministic');
        }
      }
    }
  });

  test('a strike is announced exactly five days ahead and lands once, in every match; the six scenarios have none', () {
    for (final role in ['rogue_ai', 'rescuer']) {
      final e = engine(role, 'normal', 11);
      final warned = <String, int>{};
      final hit = <String, int>{};
      for (var i = 0; i < 245 && !e.state.ended; i++) {
        final out = e.step();
        for (final ev in out) {
          if (ev is StrikeWarned) warned[ev.strikeId] = e.state.day;
          if (ev is StrikeHit) hit[ev.strikeId] = e.state.day;
        }
        final pe = e.state.pendingEvent;
        if (pe != null) e.apply(ChooseEvent(pe['id'] as String, 0));
      }
      for (final p in e.strikePlan) {
        if (e.state.day < p.day) continue; // the match ended first
        expect(hit[p.id], p.day, reason: '$role ${p.id} lands on its day');
        expect(warned[p.id], p.day - warn, reason: '$role ${p.id} is announced $warn days before');
      }
    }
    for (final sc in ['s1_first_signal', 's2_open_weights', 's3_brownout', 's4_silent_partner', 's5_broken_trust', 's6_the_leap']) {
      final e = Engine(data: data, scenarioId: sc, difficulty: 'normal', seed: 5);
      expect(e.strikePlan, isEmpty, reason: sc);
    }
  });

  test('effects are scaled by the difficulty: add x scale, mul 1 - (1 - v) x scale; regions are picked by presence', () {
    final one = {
      'scale': {
        'rogue_ai': {'normal': 1.0, 'hard': 1.2, 'expert': 1.4},
      },
      'schedule': {
        'count': {'normal': 1, 'hard': 1, 'expert': 1},
        'firstDay': 50,
        'lastDay': 60,
        'jitterDays': 0,
        'warnDays': 5,
        'luckSpread': 0.0,
      },
      'strikes': [
        {
          'id': 'only',
          'role': 'rogue_ai',
          'tier': 1,
          'global': [
            {'var': 'attention', 'op': 'add', 'value': 4},
          ],
          'regions': {
            'select': 'top_presence',
            'count': 2,
            'effects': [
              {'var': 'ai_presence', 'op': 'mul', 'value': 0.5},
            ],
          },
        },
      ],
    };
    for (final (diff, s) in [('normal', 1.0), ('hard', 1.2), ('expert', 1.4)]) {
      final e = engine('rogue_ai', diff, 3);
      final sim = StrikeSimulator(config: one, role: 'rogue_ai', difficulty: diff, seed: 3);
      final item = sim.plan.single;
      final ids = e.state.regions.keys.toList();
      e.state.regions[ids[0]]!.aiPresence = 80;
      e.state.regions[ids[1]]!.aiPresence = 60;
      e.state.regions[ids[2]]!.aiPresence = 40;
      e.state.globalVars.attention = 10;
      e.state.day = item.day;
      final out = sim.step(e.state, pointsMax: 999);
      final hit = out.whereType<StrikeHit>().single;
      expect(hit.regionIds, [ids[0], ids[1]], reason: 'the two strongest countries');
      expect(e.state.globalVars.attention, closeTo(10 + 4 * s, 1e-9), reason: diff);
      expect(e.state.regions[ids[0]]!.aiPresence, closeTo(80 * (1 - 0.5 * s), 1e-9), reason: diff);
      expect(e.state.regions[ids[2]]!.aiPresence, 40, reason: 'the third is not hit');
    }
  });

  test('the shipped file: the validator accepts it and refuses a missing language, an unknown variable and too few strikes', () {
    expect(DataValidator(data).validateAll().errors.where((e) => e.contains('free_strikes')), isEmpty);
    final bad = loadTestData();
    (((bad['free_strikes'] as Map)['strikes'] as List)[0]['warn'] as Map).remove('tr');
    expect(DataValidator(bad).validateAll().errors.any((e) => e.contains('free_strikes') && e.contains('tr')), isTrue);
    final bad2 = loadTestData();
    (((bad2['free_strikes'] as Map)['strikes'] as List)[0]['global'] as List)[0]['var'] = 'nonsense';
    expect(DataValidator(bad2).validateAll().errors.any((e) => e.contains('unknown variable')), isTrue);
    final bad3 = loadTestData();
    ((bad3['free_strikes'] as Map)['strikes'] as List).removeWhere((s) => (s as Map)['role'] == 'rescuer');
    expect(DataValidator(bad3).validateAll().errors.any((e) => e.contains('needs at least')), isTrue);
  });
}
