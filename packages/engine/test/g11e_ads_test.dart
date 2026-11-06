import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11e (docs/G11_SPEC.md 3.1 and 6): the new rewarded placements that change the match - speed unlocks, reveal a country,
/// an extra team, undo at half price - and the 5-second day.
void main() {
  final data = loadTestData();

  Engine rescuer({int seed = 4}) => Engine(data: data, scenarioId: 'free_rescuer', seed: seed, aiTypeId: 'chat')..apply(const ChooseStartRegion('amavi'));
  Engine rogue() => Engine(data: data, scenarioId: 'free_rogue', seed: 3, aiTypeId: 'chat')..apply(const ChooseStartRegion('amavi'));

  test('a day lasts 5 seconds at x1', () {
    expect((data['balance']['constants'] as Map)['dayDurationSec'], 5.0);
  });

  group('speeds', () {
    test('x1 is free; x4 needs x2 first; each unlock uses one ad of the match and survives a save', () {
      final e = rogue();
      expect(e.state.unlockedSpeeds, {1});
      final r4 = e.apply(const ApplyAdReward('speed_x4'));
      expect(r4.whereType<CommandRejected>(), isNotEmpty);
      expect(e.state.adsUsedThisMatch, 0, reason: 'a refused request uses no ad');
      expect(e.apply(const ApplyAdReward('speed_x2')).whereType<CommandRejected>(), isEmpty);
      expect(e.state.unlockedSpeeds, {1, 2});
      expect(e.state.adsUsedThisMatch, 1);
      expect(e.apply(const ApplyAdReward('speed_x2')).whereType<CommandRejected>(), isNotEmpty, reason: 'already unlocked');
      expect(e.apply(const ApplyAdReward('speed_x4')).whereType<CommandRejected>(), isEmpty);
      expect(e.state.unlockedSpeeds, {1, 2, 4});
      expect(e.state.adsUsedThisMatch, 2);
      final back = Engine.fromState(data: data, state: MatchState.fromJson(e.state.toJson()));
      expect(back.state.unlockedSpeeds, {1, 2, 4});
    });

    test('a new match starts with x2 and x4 locked again', () {
      expect(rogue().state.unlockedSpeeds, {1});
      expect(rescuer().state.unlockedSpeeds, {1});
    });
  });

  group('reveal a country at once (placement 6)', () {
    test('an unknown country becomes known; a known or unnamed one is refused without using an ad', () {
      final e = rescuer();
      final hidden = e.state.regions.values.firstWhere((r) => !r.isRevealed).id;
      expect(e.apply(ApplyAdReward('reveal_region', {'regionId': hidden})).whereType<CommandRejected>(), isEmpty);
      expect(e.state.regions[hidden]!.isRevealed, isTrue);
      expect(e.state.adsUsedThisMatch, 1);
      expect(e.apply(ApplyAdReward('reveal_region', {'regionId': hidden})).whereType<CommandRejected>(), isNotEmpty);
      expect(e.apply(const ApplyAdReward('reveal_region')).whereType<CommandRejected>(), isNotEmpty);
      expect(e.apply(const ApplyAdReward('reveal_region', {'regionId': 'atlantis'})).whereType<CommandRejected>(), isNotEmpty);
      expect(e.state.adsUsedThisMatch, 1);
    });
  });

  group('an extra team (placement 8)', () {
    test('only when every team is busy, up to the maximum of the data', () {
      final e = rescuer();
      expect(e.apply(const ApplyAdReward('extra_team')).whereType<CommandRejected>(), isNotEmpty, reason: 'a team is free');
      final hidden = e.state.regions.values.where((r) => !r.isRevealed).map((r) => r.id).toList();
      e.apply(SendTeam(0, hidden[0]));
      e.apply(SendTeam(1, hidden[1]));
      expect(e.apply(const ApplyAdReward('extra_team')).whereType<CommandRejected>(), isEmpty);
      expect(e.state.teams.length, 3);
      expect(e.state.teams.last.isIdle, isTrue);
      expect(e.state.adsUsedThisMatch, 1);
      e.apply(SendTeam(2, hidden[2]));
      expect(e.apply(const ApplyAdReward('extra_team')).whereType<CommandRejected>(), isEmpty);
      expect(e.state.teams.length, 4);
      e.apply(SendTeam(3, hidden[3]));
      expect(e.apply(const ApplyAdReward('extra_team')).whereType<CommandRejected>(), isNotEmpty, reason: 'the maximum is reached');
    });

    test('the AI role has no teams', () {
      expect(rogue().apply(const ApplyAdReward('extra_team')).whereType<CommandRejected>(), isNotEmpty);
    });
  });

  group('undo at half price (placement 10)', () {
    test('the ability goes back, its rates leave, half its price returns; not owned is refused', () {
      final e = rogue();
      e.state.globalVars.points = 500;
      expect(e.apply(const ApplyAdReward('undo_half', {'abilityId': 'g_rep_1'})).whereType<CommandRejected>(), isNotEmpty);
      final cost = e.abilityCostOf('g_rep_1')!;
      e.apply(const BuyAbility('g_rep_1'));
      expect(e.state.ownedAbilityIds, contains('g_rep_1'));
      expect(e.state.rates['growth_pct'], 10);
      final before = e.state.globalVars.points;
      expect(e.apply(const ApplyAdReward('undo_half', {'abilityId': 'g_rep_1'})).whereType<CommandRejected>(), isEmpty);
      expect(e.state.ownedAbilityIds, isNot(contains('g_rep_1')));
      expect(e.state.rates['growth_pct'], 0);
      expect(e.state.globalVars.points - before, (cost * 0.5).round());
      // it can be bought again, and the abilities that needed it are locked again
      expect(e.apply(const BuyAbility('g_rep_1')).whereType<CommandRejected>(), isEmpty);
    });
  });

  test('the removed hooks (advisor, event reroll, old quick response) are disabled', () {
    final rw = (data['ads_config']['rewarded'] as Map).cast<String, dynamic>();
    for (final k in ['advisor', 'event_reroll', 'quick_response']) {
      expect((rw[k] as Map)['enabled'], isFalse, reason: k);
    }
    for (final k in ['speed_x2', 'speed_x4', 'reveal_region', 'extra_team', 'undo_half', 'research_boost', 'delay_opponent', 'intel_report']) {
      expect((rw[k] as Map)['enabled'], isTrue, reason: k);
    }
    // G12b: speed and undo are open from the start; the hooks that touch the balance wait (30 days; the points button 120)
    for (final k in ['speed_x2', 'speed_x4', 'undo_half']) {
      expect((rw[k] as Map)['minDay'], 0, reason: '$k is not held back');
    }
    for (final k in ['reveal_region', 'extra_team', 'delay_opponent', 'intel_report']) {
      expect((rw[k] as Map)['minDay'], 30, reason: k);
    }
    expect((rw['research_boost'] as Map)['minDay'], 120);
    expect((rw['research_boost'] as Map)['maxPerMatch'], 1);
    expect((rw['delay_opponent'] as Map)['maxPerMatch'], 1);
  });

  test('G11g: the points button gives both roles 8 (G12b; one scale for both; data-driven)', () {
    final rg = rogue();
    final before = rg.state.globalVars.points;
    expect(rg.apply(const ApplyAdReward('research_boost')).whereType<CommandRejected>(), isEmpty);
    expect(rg.state.globalVars.points - before, 8);

    final rs = Engine(data: data, scenarioId: 'free_rescuer', difficulty: 'normal', seed: 5, aiTypeId: 'chat');
    final b2 = rs.state.globalVars.points;
    expect(rs.apply(const ApplyAdReward('research_boost')).whereType<CommandRejected>(), isEmpty);
    final eff = (((data['ads_config']['rewarded'] as Map)['research_boost'] as Map)['effect'] as Map);
    expect(rs.state.globalVars.points - b2, (eff['rescuerValue'] as num).toDouble());
    expect(eff['rescuerValue'], 8, reason: 'G12b: +8 points for both roles (the rescuer reads points on the same scale)');
    expect(eff['value'], 8);
  });
}
