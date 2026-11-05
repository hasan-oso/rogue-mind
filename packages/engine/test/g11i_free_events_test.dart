import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11i: free play has decision windows (data/free_events.json, 14 events, 7 per role) under the rule of D81: each once, never
/// before day 10, never closer than 12 days.
void main() {
  final data = loadTestData();
  final events = ((data['free_events'] as Map)['events'] as List).cast<Map<String, dynamic>>();
  final rules = (data['actions'] as Map)['rules'] as Map;
  final minDay = (rules['decisionMinDay'] as num).toInt();
  final gap = (rules['decisionGapDays'] as num).toInt();

  test('14 events, 7 per role, three languages, a numeric effect under every choice', () {
    expect(events.length, 14);
    for (final role in ['rogue_ai', 'rescuer']) {
      expect(events.where((e) => e['role'] == role).length, 7, reason: role);
    }
    for (final e in events) {
      for (final lang in ['ar', 'tr', 'en']) {
        expect((e['text'] as Map)[lang], isA<String>(), reason: '${e['id']} $lang');
        for (final c in (e['choices'] as List)) {
          expect(((c as Map)['label'] as Map)[lang], isA<String>());
        }
      }
      for (final c in (e['choices'] as List)) {
        final fx = (c as Map)['effects'] as List;
        expect(fx, isNotEmpty, reason: '${e['id']}: something to show under each choice');
        expect((fx.first as Map)['value'], isA<num>());
      }
      expect((e['trigger'] as Map)['minDay'] as num, greaterThanOrEqualTo(minDay));
    }
  });

  test('the validator accepts the shipped file and refuses a decision before day 10 or a missing role count', () {
    expect(DataValidator(data).validateAll().errors.where((e) => e.contains('free_events')), isEmpty);
    final bad = loadTestData();
    (((bad['free_events'] as Map)['events'] as List)[0]['trigger'] as Map)['minDay'] = 3;
    expect(DataValidator(bad).validateAll().errors.any((e) => e.contains('minDay')), isTrue);
    final bad2 = loadTestData();
    ((bad2['free_events'] as Map)['events'] as List).removeLast();
    expect(DataValidator(bad2).validateAll().errors.any((e) => e.contains('7 events per role')), isTrue);
  });

  /// Plays a whole match answering the first choice; returns (day, id) of every decision window that opened.
  List<(int, String)> play(String scenario, int seed) {
    final e = Engine(data: data, scenarioId: scenario, difficulty: 'normal', seed: seed, aiTypeId: scenario == 'free_rogue' ? 'chat' : null);
    e.apply(const ChooseStartRegion('amavi'));
    final out = <(int, String)>[];
    for (var i = 0; i < 260 && !e.state.ended; i++) {
      e.step();
      final pe = e.state.pendingEvent;
      if (pe != null) {
        out.add((e.state.day, pe['id'] as String));
        e.apply(ChooseEvent(pe['id'] as String, 0));
      }
    }
    return out;
  }

  for (final scenario in ['free_rogue', 'free_rescuer']) {
    test('$scenario: decisions keep the D81 rule over 30 seeds and the windows are the new ones', () {
      var total = 0;
      var matchesWith = 0;
      for (var seed = 1; seed <= 30; seed++) {
        final list = play(scenario, seed * 101);
        total += list.length;
        if (list.isNotEmpty) matchesWith++;
        final seen = <String>{};
        for (var i = 0; i < list.length; i++) {
          final (day, id) = list[i];
          expect(id.startsWith('free_d_'), isTrue, reason: 'only the new decision events open a window here ($id)');
          expect(seen.add(id), isTrue, reason: '$scenario seed $seed: $id twice');
          expect(day, greaterThanOrEqualTo(minDay), reason: '$scenario seed $seed: $id on day $day');
          if (i > 0) expect(day - list[i - 1].$1, greaterThanOrEqualTo(gap), reason: '$scenario seed $seed: windows $gap days apart');
        }
      }
      expect(matchesWith, greaterThanOrEqualTo(27), reason: 'almost every match sees a decision window');
      expect(total / 30, inInclusiveRange(2.5, 8.0), reason: 'a few windows per match, not a flood (got ${total / 30})');
    });
  }

  test('the six scenarios keep their own events untouched by the free ones', () {
    final e = Engine(data: data, scenarioId: 's1_first_signal', difficulty: 'normal', seed: 1);
    final ids = (e.scenarioJson['events'] as List).map((x) => (x as Map)['id'] as String);
    expect(ids.any((id) => id.startsWith('free_d_')), isFalse);
  });
}
