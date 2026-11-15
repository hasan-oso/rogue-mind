import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G17 (tester report): in a quiet free match of the AI the world must not "discover" it on day 4 (the baseline drift of the countermeasures
/// crosses the 2% line then). Normal: not before day 20; hard: 15; expert: 10 - unless the player did something visible (the attention of
/// the world reached `discoveryVisibleAttention`).
void main() {
  final data = loadTestData();

  Engine rogue(String difficulty) {
    final e = Engine(data: data, scenarioId: 'free_rogue', difficulty: difficulty, seed: 7, aiTypeId: 'chat');
    e.apply(ChooseStartRegion(e.state.regions.keys.first));
    return e;
  }

  /// The first day on which the adversary counts as discovered in a quiet match (no ability bought, nothing visible).
  int discoveryDay(Engine e) {
    for (var d = 0; d < 60 && !e.state.ended; d++) {
      final p = e.state.pendingEvent;
      if (p != null) e.apply(ChooseEvent(p['id'] as String, 0));
      e.step();
      if (!e.adversaryUndetected) return e.state.day;
    }
    return -1;
  }

  test('the countermeasures cross 2% on day 4 of a quiet match: that alone is not a discovery', () {
    final e = rogue('normal');
    for (var d = 0; d < 6; d++) {
      e.step();
    }
    expect(e.state.globalVars.countermeasureProgress, greaterThanOrEqualTo(2.0), reason: 'the old rule would have fired by now');
    expect(e.adversaryUndetected, isTrue);
    expect(e.state.discoveryDone, isFalse);
  });

  for (final (level, day) in [('normal', 20), ('hard', 15), ('expert', 10)]) {
    test('$level: no discovery before day $day in a quiet match, discovery on day $day', () {
      final e = rogue(level);
      final found = discoveryDay(e);
      expect(found, day);
      expect(e.state.discoveryDone, isTrue);
    });
  }

  test('something visible (the world\'s attention high) allows the discovery earlier', () {
    final e = rogue('normal');
    for (var d = 0; d < 6; d++) {
      e.step();
    }
    expect(e.adversaryUndetected, isTrue);
    e.state.globalVars.attention = 60;
    e.step();
    expect(e.adversaryUndetected, isFalse);
    expect(e.state.discoveryDone, isTrue);
  });

  test('G18 item 22: a discovery before day 20 on Normal happens only when the attention really is at 35 or more', () {
    final e = rogue('normal');
    for (var d = 0; d < 9; d++) {
      e.step();
      expect(e.adversaryUndetected, isTrue, reason: 'day ${e.state.day}: attention ${e.state.globalVars.attention}');
    }
    // the player does something visible on day 10: the attention climbs 5 points a day
    var seenAt = -1.0;
    for (var d = 0; d < 8; d++) {
      e.state.globalVars.attention = (e.state.globalVars.attention + 5).clamp(0, 100).toDouble();
      e.step();
      if (!e.adversaryUndetected) {
        seenAt = e.state.globalVars.attention;
        break;
      }
    }
    expect(e.state.day, lessThan(20));
    expect(seenAt, greaterThanOrEqualTo(35.0));
  });

  test('the rescuer is unaffected: the AI is discovered as soon as its progress crosses the line', () {
    final e = Engine(data: data, scenarioId: 'free_rescuer', seed: 3, aiTypeId: 'chat');
    e.apply(ChooseStartRegion(e.state.regions.keys.first));
    e.state.globalVars.lossOfControl = 0;
    expect(e.adversaryUndetected, isTrue);
    e.state.globalVars.lossOfControl = 5;
    expect(e.adversaryUndetected, isFalse, reason: 'on day 0 already: the day gate is for the AI player only');
  });

  test('the validator knows the new keys', () {
    final rules = (data['actions'] as Map)['rules'] as Map;
    for (final k in ['discoveryMinDayNormal', 'discoveryMinDayHard', 'discoveryMinDayExpert', 'discoveryVisibleAttention']) {
      expect(rules[k], isA<num>(), reason: k);
    }
    expect(rules['discoveryMinDayNormal'], 20);
    expect(rules['discoveryMinDayExpert'], 10);
  });
}
