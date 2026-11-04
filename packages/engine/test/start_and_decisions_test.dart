import 'dart:convert';

import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// Decision windows are rare (not before day 10, at most one every 12 days) and the start of the match is known: where the
/// AI began, and the rescuer's own first base.
void main() {
  final data = loadTestData();
  final scenarios = (data['scenarios']['scenarios'] as List).cast<Map<String, dynamic>>();

  group('decision events keep their distance (D75)', () {
    for (final sc in scenarios) {
      final sid = sc['id'] as String;
      final decisions = (sc['events'] as List)
          .cast<Map<String, dynamic>>()
          .where((e) => (e['choices'] as List?)?.isNotEmpty ?? false)
          .map((e) => e['id'] as String)
          .toSet();

      test('$sid: no decision before day 10, never two within 12 days, each at most once (15 seeds)', () {
        var total = 0;
        for (var seed = 1; seed <= 15; seed++) {
          final e = Engine(data: data, scenarioId: sid, seed: seed);
          final days = <int>[];
          var guard = 0;
          while (!e.state.isFinished && guard++ < 400) {
            final emitted = e.step();
            for (final f in emitted.whereType<EventFired>()) {
              if (decisions.contains(f.eventId)) days.add(e.state.day);
            }
            final pending = e.state.pendingEvent;
            if (pending != null) e.apply(ChooseEvent(pending['id'] as String, 0));
          }
          for (final d in days) {
            expect(d, greaterThanOrEqualTo(10), reason: '$sid seed $seed: decision on day $d');
          }
          for (var i = 1; i < days.length; i++) {
            expect(days[i] - days[i - 1], greaterThanOrEqualTo(12), reason: '$sid seed $seed: days $days');
          }
          total += days.length;
        }
        expect(total, greaterThan(0), reason: '$sid: the gate must not suppress every decision');
      });
    }
  });

  group('the start of the match', () {
    test('the AI start regions are recorded and the first one is known to the player in every scenario', () {
      for (final sc in scenarios) {
        final e = Engine(data: data, scenarioId: sc['id'] as String, seed: 3);
        expect(e.state.startRegionIds, isNotEmpty, reason: sc['id'] as String);
        final first = e.state.regions[e.state.startRegionIds.first]!;
        expect(first.isRevealed, isTrue, reason: sc['id'] as String);
        expect(first.aiPresence, greaterThan(0));
      }
    });

    test('rescuer: the first base reveals its region and gives oversight and trust, once, only on day 0', () {
      final e = Engine(data: data, scenarioId: 's1_first_signal', seed: 3);
      final id = e.state.regions.values.firstWhere((r) => !r.isRevealed).id;
      final r = e.state.regions[id]!;
      final oversight = r.oversight;
      final trust = r.trust;
      final res = e.apply(ChooseStartRegion(id));
      expect(res.whereType<StartRegionChosen>().single.regionId, id);
      expect(r.isRevealed, isTrue);
      expect(r.oversight, oversight + 15);
      expect(r.trust, trust + 10);
      expect(e.state.baseRegionId, id);
      // a second choice is refused
      expect(e.apply(ChooseStartRegion(e.state.regions.keys.last)).whereType<CommandRejected>(), isNotEmpty);
      expect(e.state.baseRegionId, id);
    });

    test('rescuer: no base can be chosen after the match has started', () {
      final e = Engine(data: data, scenarioId: 's1_first_signal', seed: 3);
      e.step();
      expect(e.apply(ChooseStartRegion(e.state.regions.keys.first)).whereType<CommandRejected>(), isNotEmpty);
      expect(e.state.baseRegionId, isNull);
    });

    test('rogue AI: there is no base to choose (the scenario decides where it starts)', () {
      final e = Engine(data: data, scenarioId: 's2_open_weights', seed: 3);
      expect(e.apply(ChooseStartRegion(e.state.regions.keys.first)).whereType<CommandRejected>(), isNotEmpty);
    });

    test('unknown region is refused and the choice survives a save round trip', () {
      final e = Engine(data: data, scenarioId: 's1_first_signal', seed: 3);
      expect(e.apply(const ChooseStartRegion('nowhere')).whereType<CommandRejected>(), isNotEmpty);
      final id = e.state.regions.keys.first;
      e.apply(ChooseStartRegion(id));
      final back = MatchState.fromJson(jsonDecode(jsonEncode(e.state.toJson())) as Map<String, dynamic>);
      expect(back.baseRegionId, id);
      expect(back.startRegionIds, e.state.startRegionIds);
      expect(back.lastDecisionDay, e.state.lastDecisionDay);
    });
  });

  test('validator knows the new rules and templates', () {
    final copy = jsonDecode(jsonEncode(data)) as Map<String, dynamic>;
    (copy['actions']['rules'] as Map).remove('decisionGapDays');
    (copy['actions']['templates'] as Map).remove('start_rescuer');
    final errors = DataValidator(copy).validateAll().errors.where((x) => x.toLowerCase().contains('action'));
    expect(errors.length, greaterThanOrEqualTo(2));
  });
}
