import 'dart:math' as math;

import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11c: the six AI types, one special rule each, and the free-play pseudo scenarios.
void main() {
  final data = loadTestData();
  final centroids = {
    for (final r in (data['regions']['regions'] as List).cast<Map<String, dynamic>>())
      r['id'] as String: (r['centroid'] as List).cast<num>().map((e) => e.toDouble()).toList(),
  };
  double deg(String a, String b) {
    var dx = (centroids[a]![0] - centroids[b]![0]).abs();
    if (dx > 180) dx = 360 - dx;
    return math.sqrt(dx * dx + math.pow(centroids[a]![1] - centroids[b]![1], 2));
  }

  Engine rogue(String type, {int seed = 1}) {
    final e = Engine(data: data, scenarioId: 'free_rogue', seed: seed, aiTypeId: type);
    return e;
  }

  Engine started(String type, {int seed = 1, String at = 'amavi'}) {
    final e = rogue(type, seed: seed);
    expect(e.apply(ChooseStartRegion(at)).whereType<StartRegionChosen>(), isNotEmpty);
    return e;
  }

  double totalPresence(Engine e) => e.state.regions.values.fold(0.0, (a, r) => a + r.aiPresence);

  group('free-play pseudo scenarios', () {
    test('the AI cannot advance before it has chosen its start country, and then starts there with presence', () {
      final e = rogue('chat');
      expect(e.apply(const AdvanceDay()).whereType<CommandRejected>(), isNotEmpty);
      expect(e.state.day, 0);
      final rules = (data['actions']['rules'] as Map)['freeStartPresence'] as num;
      e.apply(const ChooseStartRegion('amavi'));
      expect(e.state.regions['amavi']!.aiPresence, rules.toDouble());
      expect(e.state.startRegionIds, ['amavi']);
      expect(e.state.breachedRegionIds, contains('amavi'));
      expect(e.apply(const ChooseStartRegion('haldis')).whereType<CommandRejected>(), isNotEmpty, reason: 'only once');
      for (var i = 0; i < 30; i++) {
        e.step();
        final p = e.state.pendingEvent; // G11i: free play has decision windows now
        if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
      }
      expect(e.state.day, 30);
      expect(totalPresence(e), greaterThan(rules.toDouble()));
    });

    test('240 days without a decision: the world held (rescuer narrow win, AI loses), not a time-out loss', () {
      final r = Engine(data: data, scenarioId: 'free_rescuer', seed: 4);
      var guard = 0;
      while (!r.state.ended && guard++ < 300) {
        r.state.globalVars.lossOfControl = 0;
        r.state.globalVars.authority = 150; // an idle rescuer would otherwise lose its authority first (G11d)
        r.step();
        final p = r.state.pendingEvent;
        if (p != null) r.apply(ChooseEvent(p['id'] as String, 0));
      }
      expect(r.state.day, 240);
      expect(r.state.endResult, 'narrowWin');
      expect(r.state.endReason, 'world_held');

      final a = started('chat');
      guard = 0;
      while (!a.state.ended && guard++ < 300) {
        a.state.globalVars.countermeasureProgress = 0;
        a.step();
        final p = a.state.pendingEvent;
        if (p != null) a.apply(ChooseEvent(p['id'] as String, 0));
      }
      expect(a.state.day, 240);
      expect(a.state.endReason, 'world_held');
      expect(['lose', 'narrowLose'], contains(a.state.endResult));
    });

    test('the six scenarios keep their old time-out rule', () {
      final e = Engine(data: data, scenarioId: 's1_first_signal', seed: 2);
      expect(e.isFree, isFalse);
      expect(e.state.aiTypeId, isNull);
      expect(e.type.isNone, isTrue);
    });

    test('the rescuer enemy type comes from the seed: stable per seed, varied across seeds, all six reachable', () {
      final seen = <String>{};
      for (var seed = 1; seed <= 60; seed++) {
        final a = Engine(data: data, scenarioId: 'free_rescuer', seed: seed).state.aiTypeId;
        final b = Engine(data: data, scenarioId: 'free_rescuer', seed: seed).state.aiTypeId;
        expect(a, b);
        expect(a, isNotNull);
        seen.add(a!);
      }
      expect(seen.length, 6);
    });

    test('the AI type survives a save round trip', () {
      final e = started('military');
      for (var i = 0; i < 5; i++) {
        e.step();
      }
      final back = Engine.fromState(data: data, state: MatchState.fromJson(e.state.toJson()));
      expect(back.state.aiTypeId, 'military');
      expect(back.type.campaignMult, 0.5);
      expect(back.aiTypeId, 'military');
    });

    test('an unknown AI type is refused', () {
      expect(() => Engine(data: data, scenarioId: 'free_rogue', aiTypeId: 'quantum'), throwsStateError);
    });
  });

  group('chat: persuasion', () {
    test('growth is +25% where trust >= 50, -25% where trust < 25, neutral in between', () {
      final e = started('chat');
      final r = e.state.regions['amavi']!;
      r.trust = 70;
      expect(e.type.growthMult(r), 1.25);
      r.trust = 10;
      expect(e.type.growthMult(r), 0.75);
      r.trust = 40;
      expect(e.type.growthMult(r), 1.0);
    });

    test('in a trusting world a chat AI outgrows a neutral type, in a distrustful one it falls behind (same world)', () {
      double run(String type, double trust) {
        final e = started(type);
        for (final r in e.state.regions.values) {
          r.trust = trust;
        }
        e.state.globalVars.publicTrust = trust;
        e.state.regions['amavi']!.aiPresence = 40; // growth, not the first foothold, decides
        for (var i = 0; i < 12; i++) {
          e.step();
          final p = e.state.pendingEvent;
          if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
        }
        return totalPresence(e);
      }
      expect(run('chat', 75), greaterThan(run('finance', 75)));
      expect(run('chat', 10), lessThan(run('finance', 10)));
    });
  });

  group('finance: liquidity', () {
    test('once per period one ability costs half; a second use is refused until the period has passed', () {
      final e = started('finance');
      final ab = (data['abilities_rogue']['abilities'] as List)
          .cast<Map<String, dynamic>>()
          .where((a) => (a['requires'] as List? ?? const []).isEmpty)
          .toList();
      final cat = (data['free_play']['scenarios'] as List).first['categoryCostMultipliers'] as Map;
      int price(Map<String, dynamic> a) => ((a['baseCost'] as num) * (cat[a['category']] as num)).round();
      final a1 = ab[0], a2 = ab[1];
      e.state.globalVars.points = 500;
      expect(e.liquidityDaysLeft, 0);
      final events = e.apply(UseLiquidity(a1['id'] as String));
      expect(events.whereType<AbilityBought>(), isNotEmpty);
      expect(500 - e.state.globalVars.points, (price(a1) * 0.5).round());
      expect(e.liquidityDaysLeft, 30);
      expect(e.apply(UseLiquidity(a2['id'] as String)).whereType<CommandRejected>(), isNotEmpty);
      // a normal purchase still costs full price meanwhile
      final before = e.state.globalVars.points;
      expect(e.apply(BuyAbility(a2['id'] as String)).whereType<AbilityBought>(), isNotEmpty);
      expect(before - e.state.globalVars.points, price(a2));
      for (var i = 0; i < 30; i++) {
        e.step();
        final p = e.state.pendingEvent;
        if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
      }
      expect(e.liquidityDaysLeft, 0);
    });

    test('other types have no liquidity, and the finance AI is twice as visible in financial centres', () {
      expect(started('chat').apply(UseLiquidity('x')).whereType<CommandRejected>(), isNotEmpty);
      expect(started('chat').liquidityDaysLeft, isNull);
      final f = started('finance');
      final fc = f.state.regions.values.firstWhere((r) => r.tags.contains('financial_center'));
      final other = f.state.regions.values.firstWhere((r) => !r.tags.contains('financial_center'));
      expect(f.type.detectionRegionMult(fc), 2.0);
      expect(f.type.detectionRegionMult(other), 1.0);
    });
  });

  group('swarm: distribution', () {
    test('two distant start regions are added (named by the event), 60 degrees apart from each other and the start', () {
      for (var seed = 1; seed <= 12; seed++) {
        final e = rogue('swarm', seed: seed);
        final events = e.apply(const ChooseStartRegion('amavi'));
        final ext = events.whereType<StartRegionsExtended>().single.regionIds;
        expect(ext.length, 2, reason: 'seed $seed');
        expect(e.state.startRegionIds, ['amavi', ...ext]);
        for (final id in ext) {
          expect(deg(id, 'amavi'), greaterThanOrEqualTo(60), reason: 'seed $seed');
          expect(e.state.regions[id]!.aiPresence, greaterThan(0));
        }
        expect(deg(ext[0], ext[1]), greaterThanOrEqualTo(60));
      }
    });

    test('other types start in one country only', () {
      expect(rogue('chat').apply(const ChooseStartRegion('amavi')).whereType<StartRegionsExtended>(), isEmpty);
    });

    test('presence never exceeds 60% in any region', () {
      final e = started('swarm');
      e.state.regions['amavi']!.aiPresence = 59.9;
      for (var i = 0; i < 60; i++) {
        e.step();
        final p = e.state.pendingEvent;
        if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
        for (final r in e.state.regions.values) {
          expect(r.aiPresence, lessThanOrEqualTo(60.0 + 1e-9));
        }
      }
    });

    test('a swarm enemy of the rescuer also starts in distant regions', () {
      for (var seed = 1; seed <= 80; seed++) {
        final e = Engine(data: data, scenarioId: 'free_rescuer', seed: seed);
        if (e.state.aiTypeId != 'swarm') continue;
        expect(e.state.startRegionIds.length, 3);
        return;
      }
      fail('no seed in 1..80 drew the swarm enemy');
    });
  });

  group('military: shield', () {
    test('human campaigns are halved, detection is 30% sooner, spread 20% slower', () {
      final m = started('military').type;
      expect(m.campaignMult, 0.5);
      expect(m.detectionMult, 1.3);
      expect(m.linkMult(sea: false), 0.8);
      expect(m.linkMult(sea: true), 0.8);
    });

    test('a campaign cuts half as much from a military AI', () {
      double cutOf(String type) {
        final e = started(type);
        e.state.globalVars.aiStealth = 0;
        final r = e.state.regions['amavi']!;
        r.aiPresence = 80;
        for (var i = 0; i < 40; i++) {
          final before = r.aiPresence;
          final ev = e.step();
          if (ev.whereType<OpponentMoved>().any((m) => m.kind == 'campaign' && m.regionId == 'amavi')) {
            // the campaign cut happens before the day's spread/growth: compare against the no-campaign evolution is noisy,
            // so use the raw difference of the same day for both types
            return before - r.aiPresence;
          }
          final p = e.state.pendingEvent;
          if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
        }
        return double.nan;
      }
      final none = cutOf('chat');
      final mil = cutOf('military');
      expect(none.isNaN || mil.isNaN, isFalse, reason: 'a campaign must have happened in 40 days for both');
      expect(mil, lessThan(none));
    });
  });

  group('research: learning', () {
    test('every N days (data/ai_types.json) the cheapest available ability is granted free; the type pace comes from the data', () {
      final e = started('research');
      final params = ((data['ai_types']['types'] as List).firstWhere((t) => t['id'] == 'research') as Map)['params'] as Map;
      final period = (params['freeUpgradePeriodDays'] as num).toInt();
      expect(e.type.autonomyMult, (params['autonomyMult'] as num).toDouble());
      expect(e.type.linkMult(sea: false), (params['spreadMult'] as num).toDouble());
      var granted = <String>[];
      for (var i = 0; i < 2 * period + 1; i++) {
        final ev = e.step();
        granted += ev.whereType<FreeUpgradeGranted>().map((g) => g.abilityId).toList();
        final p = e.state.pendingEvent;
        if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
        if (e.state.day == period - 1) expect(e.state.ownedAbilityIds, isEmpty);
        if (e.state.day == period) {
          expect(granted.length, 1);
          expect(e.state.ownedAbilityIds, {granted.first});
        }
      }
      expect(granted.length, 2, reason: 'days $period and ${2 * period}');
      expect(granted.toSet().length, 2);
      // the free upgrade is the cheapest available one: nothing cheaper (with prerequisites met) was left out
      final cat = (data['free_play']['scenarios'] as List).first['categoryCostMultipliers'] as Map;
      double c(Map<String, dynamic> a) => ((a['baseCost'] as num) * (cat[a['category']] as num)).toDouble();
      final all = (data['abilities_rogue']['abilities'] as List).cast<Map<String, dynamic>>();
      final first = all.firstWhere((a) => a['id'] == granted.first);
      for (final a in all.where((a) => (a['requires'] as List? ?? const []).isEmpty && a['id'] != first['id'])) {
        expect(c(a), greaterThanOrEqualTo(c(first)), reason: '${a['id']} is cheaper than the free one');
      }
    });

    test('other types get no free upgrades', () {
      final e = started('chat');
      for (var i = 0; i < 25; i++) {
        expect(e.step().whereType<FreeUpgradeGranted>(), isEmpty);
        final p = e.state.pendingEvent;
        if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
      }
      expect(e.state.ownedAbilityIds, isEmpty);
    });
  });

  group('network: channels', () {
    test('satellite jamming bites at half strength, cables +50% faster and harder to see, land fibre -30%', () {
      final n = started('network').type;
      expect(n.satelliteJamFactor, 0.5);
      expect(n.linkMult(sea: true), 1.5);
      expect(n.linkMult(sea: false), 0.7);
      expect(n.detectionMult, 0.7);
      expect(started('chat').type.satelliteJamFactor, 1.0);
    });
  });
}
