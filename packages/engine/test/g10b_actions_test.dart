import 'dart:convert';

import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G10b (D75): strategic and local actions, real closures, economy, first-breach bubble, adversary moves.
void main() {
  late Map<String, dynamic> data;

  setUp(() {
    data = loadTestData();
  });

  Engine make(String scenario, {int seed = 7}) => Engine(data: data, scenarioId: scenario, seed: seed);

  String firstRegionWith(Engine e, {bool presence = false}) =>
      e.state.regions.values.firstWhere((r) => presence ? r.aiPresence > 0 : true).id;

  group('performing actions', () {
    test('a local harsh action costs points, starts its cooldown and applies its effects', () {
      final e = make('s1_first_signal');
      e.state.globalVars.points = 50;
      final id = firstRegionWith(e, presence: true);
      final r = e.state.regions[id]!;
      final trust = r.trust;
      final economy = r.economy;
      final globalTrust = e.state.globalVars.publicTrust;

      final res = e.apply(PerformAction('cut_internet', id));

      expect(res.whereType<ActionPerformed>().single.regionId, id);
      expect(e.state.globalVars.points, 44);
      expect(r.trust, trust - 8);
      expect(r.economy, economy - 12);
      expect(e.state.globalVars.publicTrust, globalTrust - 2);
      expect(e.state.activeEffects.any((x) => x.variable == 'link_weight' && x.regionId == id && x.value == 0), isTrue);
      expect(e.state.cooldowns['action_a_cut_internet@$id'], 25);
    });

    test('the same action in the same region waits for its cooldown, in another region it does not', () {
      final e = make('s1_first_signal');
      e.state.globalVars.points = 99;
      final ids = e.state.regions.keys.toList();
      expect(e.apply(PerformAction('freeze_cloud', ids[0])).whereType<ActionPerformed>(), isNotEmpty);
      expect(e.apply(PerformAction('freeze_cloud', ids[0])).whereType<CommandRejected>(), isNotEmpty);
      expect(e.apply(PerformAction('freeze_cloud', ids[1])).whereType<ActionPerformed>(), isNotEmpty);
      for (var i = 0; i < 20; i++) {
        e.step();
        if (e.state.pendingEvent != null) e.apply(ChooseEvent(e.state.pendingEvent!['id'] as String, 0));
      }
      e.state.globalVars.points = 99;
      expect(e.apply(PerformAction('freeze_cloud', ids[0])).whereType<ActionPerformed>(), isNotEmpty);
    });

    test('rejected: not enough points, wrong role, unknown action, local action without a region', () {
      final e = make('s1_first_signal');
      final id = e.state.regions.keys.first;
      e.state.globalVars.points = 1;
      expect(e.actionBlock('cut_internet', id), 'points');
      e.state.globalVars.points = 99;
      expect(e.actionBlock('hack_datacenter', id), 'role'); // a rogue action in a rescuer match
      expect(e.actionBlock('no_such_action', id), 'unknown');
      expect(e.actionBlock('cut_internet'), 'region');
      expect(e.apply(PerformAction('cut_internet', id)).whereType<ActionPerformed>(), isNotEmpty);
    });

    test('a harsh local action is refused where the population trusts us less than the gate (25)', () {
      final e = make('s1_first_signal');
      e.state.globalVars.points = 99;
      final id = e.state.regions.keys.first;
      e.state.regions[id]!.trust = 24;
      expect(e.actionBlock('cut_internet', id), 'trust');
      expect(e.actionBlock('awareness_campaign', id), isNull); // a gentle action is still allowed
      e.state.regions[id]!.trust = 25;
      expect(e.actionBlock('cut_internet', id), isNull);
    });

    test('kill switch: needs strong oversight and a still visible AI, works once per match', () {
      final e = make('s1_first_signal');
      e.state.globalVars.points = 99;
      e.state.globalVars.oversightGlobal = 30;
      expect(e.actionBlock('kill_switch'), 'requires');
      e.state.globalVars.oversightGlobal = 70;
      e.state.globalVars.aiStealth = 60;
      expect(e.actionBlock('kill_switch'), 'requires');
      e.state.globalVars.aiStealth = 20;
      final before = {for (final r in e.state.regions.values) r.id: r.aiPresence};
      expect(e.apply(const PerformAction('kill_switch')).whereType<ActionPerformed>(), isNotEmpty);
      for (final r in e.state.regions.values) {
        expect(r.aiPresence, closeTo(before[r.id]! * 0.4, 1e-9), reason: r.id);
      }
      e.state.globalVars.points = 99;
      expect(e.actionBlock('kill_switch'), 'cooldown');
    });

    test('a global action with a duration is reverted when it ends', () {
      final e = make('s2_open_weights');
      e.state.globalVars.points = 99;
      final trust = e.state.globalVars.publicTrust;
      e.apply(const PerformAction('earn_trust'));
      expect(e.state.globalVars.publicTrust, closeTo(trust + 6, 1e-9));
      // days with a decision event stop before the effects tick, so allow some spare days
      for (var i = 0; i < 40 && e.state.activeEffects.any((x) => x.id.startsWith('act_earn_trust')); i++) {
        e.state.pendingEvent = null;
        e.step();
      }
      expect(e.state.activeEffects.where((x) => x.id.startsWith('act_earn_trust')), isEmpty);
    });

    test('the international deal lengthens the cooldowns of later actions', () {
      final e = make('s1_first_signal');
      e.state.globalVars.points = 99;
      final id = e.state.regions.keys.first;
      e.apply(const PerformAction('international_deal'));
      e.apply(PerformAction('freeze_cloud', id));
      expect(e.state.cooldowns['action_a_freeze_cloud@$id'], 26); // 20 x 1.3
    });
  });

  group('world rules', () {
    test('links cut by an action carry less AI: global link cut vs none, same seed', () {
      Engine run(bool cut) {
        final e = make('s1_first_signal', seed: 11);
        if (cut) {
          EffectApplier.applyAll(
            e.state,
            [
              {'target': 'all', 'var': 'link_weight', 'op': 'mul', 'value': 0.0, 'durationDays': 100},
            ],
            source: 'test',
          );
        }
        for (var i = 0; i < 40; i++) {
          e.state.pendingEvent = null;
          e.step();
        }
        return e;
      }

      double total(Engine e) => e.state.regions.values.fold(0.0, (a, r) => a + r.aiPresence);
      expect(total(run(true)), lessThan(total(run(false))));
    });

    test('closures are real: with attention high the sea/air links close', () {
      final e = make('s1_first_signal');
      final r = e.state.regions.values.first;
      e.state.globalVars.attention = 10;
      e.state.globalVars.containmentProgress = 0;
      r.oversight = 10;
      expect(e.isAirportClosed(r), isFalse);
      expect(e.regionStatus(r), 'calm');
      e.state.globalVars.attention = 90; // airports (>60) and seaports (>75) close
      expect(e.isAirportClosed(r), isTrue);
      expect(e.isSeaportClosed(r), isTrue);
      expect(e.regionStatus(r), 'closed');
      e.state.globalVars.attention = 10;
      r.oversight = 45;
      expect(e.regionStatus(r), 'alert');
    });

    test('economy falls with a harsh action and recovers by economyRecover per day', () {
      final e = make('s1_first_signal');
      e.state.globalVars.points = 99;
      final id = e.state.regions.keys.first;
      e.apply(PerformAction('cut_internet', id));
      final low = e.state.regions[id]!.economy;
      expect(low, 58);
      e.state.pendingEvent = null;
      e.step();
      expect(e.state.regions[id]!.economy, closeTo(low + 0.3, 1e-9));
    });

    test('first breach: one bubble per region, once, and the start regions do not count', () {
      final e = make('s1_first_signal');
      expect(e.state.bubbles.where((b) => b.isBreach), isEmpty);
      final fresh = e.state.regions.values.firstWhere((r) => r.aiPresence == 0 && !e.state.breachedRegionIds.contains(r.id));
      fresh.aiPresence = 12;
      e.state.pendingEvent = null;
      final ev = e.step();
      expect(ev.whereType<RegionBreached>().map((x) => x.regionId), contains(fresh.id));
      final bubble = e.state.bubbles.singleWhere((b) => b.id == 'breach_${fresh.id}');
      expect(bubble.value, 1);
      expect(bubble.isBreach, isTrue);
      // not again, even after collecting
      e.apply(CollectBubble(bubble.id));
      e.state.pendingEvent = null;
      final ev2 = e.step();
      expect(ev2.whereType<RegionBreached>().where((x) => x.regionId == fresh.id), isEmpty);
      expect(e.state.bubbles.where((b) => b.id == 'breach_${fresh.id}'), isEmpty);
    });
  });

  group('the adversary shows its moves', () {
    test('rogue AI: a human campaign is reported with its region, and a shielded region is spared', () {
      Engine setup() {
        final e = make('s2_open_weights', seed: 3);
        final r = e.state.regions.values.first;
        r.aiPresence = 90;
        e.state.globalVars.aiStealth = 0;
        e.state.opponentTimer = 11; // the campaign period is 12 days
        return e;
      }

      final e = setup();
      final id = e.state.regions.values.first.id;
      for (final r in e.state.regions.values) {
        if (r.id != id) r.aiPresence = 0;
      }
      e.state.pendingEvent = null;
      final moves = e.step().whereType<OpponentMoved>().toList();
      expect(moves.single.kind, 'campaign');
      expect(moves.single.regionId, id);

      final shielded = setup();
      final sid = shielded.state.regions.values.first.id;
      for (final r in shielded.state.regions.values) {
        if (r.id != sid) r.aiPresence = 0;
      }
      shielded.state.globalVars.points = 99;
      shielded.apply(PerformAction('wipe_traces', sid));
      shielded.state.pendingEvent = null;
      expect(shielded.step().whereType<OpponentMoved>(), isEmpty);
    });

    test('rescuer: the AI adversary reports spread / stealth / capability moves', () {
      final e = make('s3_brownout', seed: 5);
      final kinds = <String>{};
      for (var i = 0; i < 80 && !e.state.ended; i++) {
        e.state.pendingEvent = null;
        kinds.addAll(e.step().whereType<OpponentMoved>().map((m) => m.kind));
      }
      expect(kinds, isNotEmpty);
      expect(kinds.difference({'spread', 'stealth', 'capability'}), isEmpty);
    });
  });

  test('state round trip keeps the economy and the breached regions', () {
    final e = make('s1_first_signal');
    e.state.globalVars.points = 99;
    final id = e.state.regions.keys.first;
    e.apply(PerformAction('cut_internet', id));
    e.state.breachedRegionIds.add('zz');
    final json = jsonDecode(jsonEncode(e.state.toJson())) as Map<String, dynamic>;
    final back = MatchState.fromJson(json);
    expect(back.regions[id]!.economy, e.state.regions[id]!.economy);
    expect(back.breachedRegionIds, e.state.breachedRegionIds);
    expect(jsonEncode(back.toJson()), jsonEncode(e.state.toJson()));
  });

  group('validator', () {
    test('real actions.json is valid', () {
      final v = DataValidator(Map<String, dynamic>.from(jsonDecode(jsonEncode(data)) as Map));
      final res = v.validateAll();
      expect(res.errors.where((e) => e.toLowerCase().contains('action')), isEmpty);
    });

    List<String> actionErrors(void Function(Map<String, dynamic>) mutate) {
      final copy = jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
      mutate(copy['actions'] as Map<String, dynamic>);
      return DataValidator(copy).validateAll().errors.where((e) => e.toLowerCase().contains('action')).toList();
    }

    test('fails on an unknown variable, a duplicate id, a missing rule, a long name and a missing {region}', () {
      expect(actionErrors((a) => ((a['actions'] as List).first['effects'] as List).first['var'] = 'nonsense'), isNotEmpty);
      expect(actionErrors((a) => (a['actions'] as List).add(Map.of((a['actions'] as List).first as Map<String, dynamic>))), isNotEmpty);
      expect(actionErrors((a) => (a['rules'] as Map).remove('harshTrustGate')), isNotEmpty);
      expect(actionErrors((a) => ((a['actions'] as List).first['name'] as Map)['en'] = 'x' * 40), isNotEmpty);
      expect(actionErrors((a) {
        final local = (a['actions'] as List).firstWhere((x) => x['scope'] == 'local');
        (local['news'] as Map)['en'] = 'No placeholder here';
      }), isNotEmpty);
    });

    test('fails when a mul effect has no duration (except instant ai_presence)', () {
      expect(actionErrors((a) {
        final act = (a['actions'] as List).firstWhere((x) => x['id'] == 'cut_internet');
        ((act['effects'] as List).first as Map).remove('durationDays');
      }), isNotEmpty);
    });
  });
}
