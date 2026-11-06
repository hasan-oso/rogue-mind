import 'dart:math' as math;

import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11d: the rescuer of free play - authority, rebellion, isolation of channels, teams that investigate.
void main() {
  final data = loadTestData();
  final slots = (data['lab_slots']['slots'] as List).cast<Map<String, dynamic>>();
  Map<String, dynamic> opt(String id) => [for (final s in slots) ...(s['options'] as List).cast<Map<String, dynamic>>()].firstWhere((o) => o['id'] == id);
  final rules = (data['free_play']['rescuerRules'] as Map).cast<String, dynamic>();

  Engine rescuer({int seed = 4, List<String> lab = const [], String? type}) {
    final fx = LabEffects.fromOptions([for (final i in lab) opt(i)], 'rescuer');
    final e = Engine(data: data, scenarioId: 'free_rescuer', seed: seed, labEffects: fx, aiTypeId: type ?? 'chat');
    e.apply(const ChooseStartRegion('amavi'));
    return e;
  }

  void day(Engine e) {
    e.step();
    final p = e.state.pendingEvent;
    if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
  }

  group('authority', () {
    test('starts at 110 (+10 with the safe-start lab option), two idle teams', () {
      final e = rescuer();
      expect(e.state.globalVars.authority, 110);
      expect(e.state.teams.length, 2);
      expect(e.state.teams.every((t) => t.isIdle), isTrue);
      expect(rescuer(lab: ['lab_s1']).state.globalVars.authority, 120);
    });

    test('an idle rescuer loses authority to panic and loses the match before day 240 (it must act)', () {
      for (final seed in [1, 4, 9]) {
        final e = rescuer(seed: seed);
        e.state.globalVars.lossOfControl = 0;
        var guard = 0;
        while (!e.state.ended && guard++ < 260) {
          e.state.globalVars.lossOfControl = 0;
          day(e);
        }
        expect(e.state.endReason, 'authority_lost', reason: 'seed $seed');
        expect(['lose', 'narrowLose'], contains(e.state.endResult));
        expect(e.state.day, lessThan(240));
        expect(e.state.authorityLossKind, startsWith('panic'));
      }
    });

    test('the floor option keeps authority at 15, so panic alone cannot end the match', () {
      final e = rescuer(lab: ['lab_s2']);
      var minSeen = 999.0;
      for (var i = 0; i < 240; i++) {
        e.state.globalVars.lossOfControl = 0;
        day(e);
        minSeen = math.min(minSeen, e.state.globalVars.authority);
      }
      expect(minSeen, greaterThanOrEqualTo(15));
      expect(e.state.ended, isTrue);
      expect(e.state.endReason, 'world_held');
    });

    test('rebellion: a harsh action in a country with low trust costs authority at once; with high trust it does not', () {
      final low = rescuer();
      low.state.regions['amavi']!.trust = 30; // under the rebellion line (35), above the gate that forbids harsh actions (25)
      low.state.globalVars.points = 100;
      final before = low.state.globalVars.authority;
      final ev = low.apply(const PerformAction('cut_internet', 'amavi'));
      expect(ev.whereType<ActionPerformed>(), isNotEmpty);
      final lost = ev.whereType<AuthorityLost>().single;
      expect(lost.kind, 'rebellion');
      expect(lost.regionId, 'amavi');
      expect(before - low.state.globalVars.authority, closeTo(rules['rebellionLoss'] as num, 1e-9));
      expect(low.state.authorityLossKind, 'rebellion');
      expect(low.state.authorityLossRegion, 'amavi');

      final high = rescuer();
      high.state.regions['amavi']!.trust = 80;
      high.state.globalVars.points = 100;
      final b2 = high.state.globalVars.authority;
      expect(high.apply(const PerformAction('cut_internet', 'amavi')).whereType<AuthorityLost>(), isEmpty);
      expect(high.state.globalVars.authority, b2);
    });

    test('after a loss by lost authority the second chance gives authority back', () {
      final e = rescuer();
      var guard = 0;
      while (!e.state.ended && guard++ < 260) {
        e.state.globalVars.lossOfControl = 0;
        day(e);
      }
      expect(e.state.endReason, 'authority_lost');
      final res = e.apply(const ApplyAdReward('second_chance'));
      expect(res.whereType<CommandRejected>(), isEmpty, reason: res.map((x) => x is CommandRejected ? x.reason : '').join());
      expect(e.state.ended, isFalse);
      expect(e.state.globalVars.authority, greaterThanOrEqualTo(rules['secondChanceAuthority'] as num));
    });
  });

  group('isolation', () {
    test('cutting a channel slows what reaches the country; releasing it brings the link back', () {
      double presenceAfter(void Function(Engine) setup) {
        final e = rescuer(seed: 7);
        e.state.regions['amavi']!.aiPresence = 60;
        e.state.regions['lirren']!.aiPresence = 0; // lirren is a fibre neighbour of amavi
        e.state.sourceAge['amavi'] = 10; // G11o: the AI has held amavi long enough to cross its links
        setup(e);
        for (var i = 0; i < 6; i++) {
          e.state.globalVars.points = 200;
          day(e);
        }
        return e.state.regions['lirren']!.aiPresence;
      }
      final open = presenceAfter((_) {});
      final cut = presenceAfter((e) {
        e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true));
        e.apply(const SetIsolation(regionId: 'lirren', channel: 'cable', on: true));
      });
      final released = presenceAfter((e) {
        e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true));
        e.state.day += 7; // G11o: a cut is committed for a week before it can be released
        e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: false));
        e.state.day -= 7;
      });
      expect(cut, lessThan(open));
      expect(released, closeTo(open, 1e-9));
    });

    test('G11p: jamming cuts the satellite channel completely, the network AI keeps half of it', () {
      final net = NetworkChannels.fromData(data['network'] as Map<String, dynamic>);
      double satShare(String type, bool jammed) {
        final e = Engine(data: data, scenarioId: 'free_rescuer', seed: 3, aiTypeId: type);
        for (final r in e.state.regions.values) {
          r.aiPresence = 0;
        }
        e.state.regions['amavi']!.aiPresence = 80; // only the satellite can reach the far island region
        final far = e.state.regions['ardasca']!;
        if (jammed) e.state.isolations['ardasca'] = {'sat'};
        // fibre and cables are cut everywhere near it so that only the satellite is left
        e.state.isolations['ardasca'] = {...?e.state.isolations['ardasca'], 'fibre', 'cable'};
        return net.inflowInto(far, e.state, e.type, {});
      }
      final chatFree = satShare('chat', false);
      final chatJam = satShare('chat', true);
      final netFree = satShare('network', false);
      final netJam = satShare('network', true);
      expect(chatFree, greaterThan(0));
      expect(chatJam, 0, reason: 'a jammed region receives nothing through the satellite channel');
      expect(netJam / netFree, closeTo(0.5, 1e-9), reason: 'the network AI loses only half of it');
    });

    test('a continent cut covers every country of it and can be released again', () {
      final e = rescuer();
      e.state.globalVars.points = 500;
      final continent = e.state.regions['amavi']!.continent;
      final inContinent = e.state.regions.values.where((r) => r.continent == continent).map((r) => r.id).toSet();
      final on = e.apply(SetIsolation(continent: continent, channel: 'cable', on: true));
      expect(on.whereType<IsolationChanged>().map((x) => x.regionId).toSet(), inContinent);
      expect(e.state.isolations.keys.toSet(), inContinent);
      // G11o: a cut is a decision: it cannot be cancelled before the minimum days have passed
      expect(e.apply(SetIsolation(continent: continent, channel: 'cable', on: false)).whereType<CommandRejected>(), isNotEmpty);
      expect(e.state.isolations.keys.toSet(), inContinent);
      e.state.day += 7;
      e.apply(SetIsolation(continent: continent, channel: 'cable', on: false));
      expect(e.state.isolations, isEmpty);
    });

    test('G12: an isolation is paid once when it is switched on, then costs economy and panic every day, no points', () {
      final e = rescuer();
      e.state.globalVars.points = 100;
      e.apply(const SetIsolation(regionId: 'tessane', channel: 'cable', on: true));
      e.apply(const SetIsolation(regionId: 'tessane', channel: 'fibre', on: true));
      final pay = ((rules['isolationPayment']['cable'] as num) + (rules['isolationPayment']['fibre'] as num)).toDouble();
      expect(e.state.globalVars.points, closeTo(100 - pay, 1e-9), reason: 'the payment is taken at once');
      final twin = rescuer(); // the same match without the cuts
      twin.state.globalVars.points = 100 - pay;
      final eco = e.state.regions['tessane']!.economy;
      day(e);
      day(twin);
      expect(e.state.globalVars.points, closeTo(twin.state.globalVars.points, 0.3), reason: 'no daily points: only the income that the economy drain trims');
      expect(e.state.regions['tessane']!.economy, lessThan(eco));
      expect(e.authorityBreakdown!.isolation, greaterThan(0));
      // too poor to pay: refused, nothing taken, nothing cut
      e.state.globalVars.points = 1;
      final poor = e.apply(const SetIsolation(regionId: 'lirren', channel: 'cable', on: true));
      expect(poor.whereType<CommandRejected>(), isNotEmpty);
      expect(e.state.isolations.containsKey('lirren'), isFalse);
      expect(e.state.globalVars.points, 1);
    });

    test('isolation in a country that does not trust the agency also counts as rebellion', () {
      final e = rescuer();
      e.state.regions['tessane']!.trust = 10;
      final ev = e.apply(const SetIsolation(regionId: 'tessane', channel: 'fibre', on: true));
      expect(ev.whereType<AuthorityLost>(), isNotEmpty);
    });

    test('bad requests are refused: unknown channel, neither/both targets; the AI role has no isolation or teams', () {
      final e = rescuer();
      expect(e.apply(const SetIsolation(regionId: 'amavi', channel: 'laser', on: true)).whereType<CommandRejected>(), isNotEmpty);
      expect(e.apply(const SetIsolation(channel: 'fibre', on: true)).whereType<CommandRejected>(), isNotEmpty);
      expect(e.apply(const SetIsolation(regionId: 'amavi', continent: 'x', channel: 'fibre', on: true)).whereType<CommandRejected>(), isNotEmpty);
      final ai = Engine(data: data, scenarioId: 'free_rogue', seed: 2, aiTypeId: 'chat');
      expect(ai.apply(const SetIsolation(regionId: 'amavi', channel: 'fibre', on: true)).whereType<CommandRejected>(), isNotEmpty);
      expect(ai.apply(const SendTeam(0, 'amavi')).whereType<CommandRejected>(), isNotEmpty);
    });
  });

  group('teams and investigation', () {
    String unknownFar(Engine e) => (e.state.regions.values.where((r) => !r.isRevealed).toList()
          ..sort((a, b) => (e.teamTravelDays(b.id) ?? 0).compareTo(e.teamTravelDays(a.id) ?? 0)))
        .first
        .id;

    test('a team travels 3 to 9 days (farther = longer), investigates 4 days, then the country is known', () {
      final e = rescuer();
      final far = unknownFar(e);
      final near = (e.state.regions.values.where((r) => !r.isRevealed).toList()
            ..sort((a, b) => (e.teamTravelDays(a.id) ?? 0).compareTo(e.teamTravelDays(b.id) ?? 0)))
          .first
          .id;
      final dFar = e.teamTravelDays(far)!, dNear = e.teamTravelDays(near)!;
      expect(dNear, inInclusiveRange(3, 9));
      expect(dFar, inInclusiveRange(3, 9));
      expect(dFar, greaterThan(dNear));

      // G11n: on Normal the very first team of the match arrives within 2 days (the second one has the travel time of the map)
      final first = e.apply(SendTeam(0, near)).whereType<TeamSent>().single;
      expect(first.days, lessThanOrEqualTo(2));
      final sent = e.apply(SendTeam(1, far)).whereType<TeamSent>().single;
      expect(sent.days, dFar);
      expect(e.state.teams[1].phase, TeamState.travel);
      expect(e.state.regions[far]!.isRevealed, isFalse);
      var arrived = 0;
      var investigated = false;
      for (var i = 0; i < dFar + 4 + 1; i++) {
        final ev = e.step();
        arrived += ev.whereType<TeamArrived>().where((x) => x.teamId == 1).length;
        investigated = investigated || ev.whereType<RegionInvestigated>().any((x) => x.regionId == far);
        final p = e.state.pendingEvent;
        if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
        if (i == dFar - 2) expect(e.state.regions[far]!.isRevealed, isFalse, reason: 'still on the way');
      }
      expect(arrived, 1);
      expect(investigated, isTrue);
      expect(e.state.regions[far]!.isRevealed, isTrue);
      expect(e.state.teams.first.isIdle, isTrue);
    });

    test('a busy team, a second team to the same country and an already known country are refused', () {
      final e = rescuer();
      final target = unknownFar(e);
      expect(e.apply(SendTeam(0, target)).whereType<TeamSent>(), isNotEmpty);
      expect(e.apply(SendTeam(0, unknownFar(e))).whereType<CommandRejected>(), isNotEmpty, reason: 'team 0 is busy');
      expect(e.apply(SendTeam(1, target)).whereType<CommandRejected>(), isNotEmpty, reason: 'a team is already going there');
      expect(e.apply(const SendTeam(1, 'amavi')).whereType<CommandRejected>(), isNotEmpty, reason: 'the base is already known');
      expect(e.apply(const SendTeam(9, 'amavi')).whereType<CommandRejected>(), isNotEmpty, reason: 'no such team');
      expect(e.apply(const SendTeam(1, 'atlantis')).whereType<CommandRejected>(), isNotEmpty);
    });
  });

  test('the new state survives a save round trip (isolations, teams, why authority fell)', () {
    final e = rescuer();
    e.state.globalVars.points = 100;
    e.apply(const SetIsolation(regionId: 'tessane', channel: 'sat', on: true));
    e.apply(SendTeam(1, (e.state.regions.values.firstWhere((r) => !r.isRevealed)).id));
    for (var i = 0; i < 5; i++) {
      day(e);
    }
    final back = Engine.fromState(data: data, state: MatchState.fromJson(e.state.toJson()));
    expect(back.state.isolations, e.state.isolations);
    expect(back.state.teams.map((t) => t.toJson()), e.state.teams.map((t) => t.toJson()));
    expect(back.state.authorityLossKind, e.state.authorityLossKind);
    expect(back.state.globalVars.authority, e.state.globalVars.authority);
    // and both go on identically
    for (var i = 0; i < 6; i++) {
      day(e);
      day(back);
    }
    expect(back.state.toJson().toString(), e.state.toJson().toString());
  });
}
