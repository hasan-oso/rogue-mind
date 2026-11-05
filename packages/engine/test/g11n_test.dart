import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11n: the rescuer's ease on Normal only (panic 30% slower for the first 60 days, the first team in 2 days, a small authority safety
/// net), the luck of each strike, and the per-type `hardMult` / `expertMult` of the AI.
void main() {
  final data = loadTestData();

  Engine rescuer(String difficulty, {int seed = 5}) {
    final e = Engine(data: data, scenarioId: 'free_rescuer', difficulty: difficulty, seed: seed, aiTypeId: 'chat');
    e.apply(const ChooseStartRegion('amavi'));
    return e;
  }

  test('Normal: the very first team arrives within two days; Hard and Expert keep the travel time of the map', () {
    final probe = rescuer('normal');
    final unknown = [for (final r in probe.state.regions.values) if (!r.isRevealed && (probe.teamTravelDays(r.id) ?? 0) >= 5) r.id];
    final far = unknown.first;
    final other = unknown[1];
    for (final (diff, easy) in [('normal', true), ('hard', false), ('expert', false)]) {
      final e = rescuer(diff);
      final days = e.teamTravelDays(far)!;
      expect(days, greaterThanOrEqualTo(5), reason: 'the chosen country is far');
      final out = e.apply(SendTeam(e.state.teams.first.id, far));
      final sent = out.whereType<TeamSent>().single;
      if (easy) {
        expect(sent.days, lessThanOrEqualTo(2), reason: 'normal: first team');
        // the second team is not eased
        final second = e.apply(SendTeam(e.state.teams[1].id, other));
        expect(second.whereType<TeamSent>().single.days, greaterThanOrEqualTo(5));
      } else {
        expect(sent.days, days, reason: diff);
      }
    }
  });

  test('Normal: panic costs 30% less authority in the first 60 days and an agency in trouble wins a little back; Hard gets neither', () {
    double after(String diff, {required double authority, int day = 20}) {
      final e = rescuer(diff);
      e.state.day = day;
      for (final s in e.strikePlan) {
        e.state.firedEventIds.add('strike_hit_${s.id}'); // no strike of the plan lands in this probe
      }
      e.state.globalVars.authority = authority;
      e.state.globalVars.attention = 90; // a lot of panic
      e.step();
      return e.state.globalVars.authority;
    }

    final lostNormal = 140 - after('normal', authority: 140);
    final lostHard = 140 - after('hard', authority: 140);
    expect(lostHard, greaterThan(0));
    expect(lostNormal / lostHard, closeTo(0.7, 0.05), reason: 'panic x 0.7');
    // after day 60 the panic is the same again
    final lateNormal = 140 - after('normal', authority: 140, day: 230);
    final lateHard = 140 - after('hard', authority: 140, day: 230);
    expect(lateNormal / lateHard, closeTo(1.0, 0.05));
    // the safety net: below the line authority comes back by the daily amount (before the panic of the day)
    final rules = (data['free_play'] as Map)['rescuerRules']['normalEase'] as Map;
    final below = (rules['regenBelow'] as num).toDouble() - 10;
    expect(after('normal', authority: below), greaterThan(after('hard', authority: below)));
  });

  test('each strike carries its own luck from the seed (within luckSpread), the same for the same seed, different between seeds', () {
    final spread = (((data['free_strikes'] as Map)['schedule'] as Map)['luckSpread'] as num).toDouble();
    expect(spread, greaterThan(0));
    final lucks = <double>{};
    for (final seed in [1, 2, 3, 4, 5, 6]) {
      final plan = Engine(data: data, scenarioId: 'free_rogue', difficulty: 'expert', seed: seed, aiTypeId: 'chat').strikePlan;
      for (final p in plan) {
        expect(p.luck, inInclusiveRange(1 - spread, 1 + spread));
        lucks.add(p.luck);
      }
      expect(Engine(data: data, scenarioId: 'free_rogue', difficulty: 'expert', seed: seed, aiTypeId: 'chat').strikePlan.map((p) => p.luck).toList(), plan.map((p) => p.luck).toList());
    }
    expect(lucks.length, greaterThan(10), reason: 'not the same luck every time');
  });

  test('hardMult / expertMult of a type change the AI\'s pace on that difficulty only', () {
    double autonomy(String difficulty, double hard, double expert) {
      final d = loadTestData();
      final chat = ((d['ai_types'] as Map)['types'] as List).cast<Map<String, dynamic>>().firstWhere((t) => t['id'] == 'chat');
      (chat['params'] as Map)['hardMult'] = hard;
      (chat['params'] as Map)['expertMult'] = expert;
      final e = Engine(data: d, scenarioId: 'free_rogue', difficulty: difficulty, seed: 3, aiTypeId: 'chat');
      e.apply(const ChooseStartRegion('amavi'));
      for (var i = 0; i < 40; i++) {
        if (e.state.pendingEvent != null) e.apply(ChooseEvent(e.state.pendingEvent!['id'] as String, 0));
        e.step();
      }
      return e.state.globalVars.autonomyProgress;
    }

    expect(autonomy('expert', 1.0, 1.6), greaterThan(autonomy('expert', 1.0, 0.6)));
    expect(autonomy('hard', 1.6, 1.0), greaterThan(autonomy('hard', 0.6, 1.0)));
    expect(autonomy('expert', 0.6, 1.0), autonomy('expert', 1.6, 1.0), reason: 'hardMult does not touch Expert');
    expect(autonomy('normal', 0.6, 0.6), autonomy('normal', 1.6, 1.6), reason: 'Normal has neither knob');
  });
}
