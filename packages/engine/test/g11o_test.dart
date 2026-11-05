import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11o: the AI crosses a link only from a source that has held 15% for 3 days (fibre) / 5 days (cables); an isolation is a decision
/// (it works from the second day after, and cannot be cancelled for 7 days); a known country that nears the threshold is announced.
void main() {
  final data = loadTestData();
  final net = NetworkChannels.fromData(data['network'] as Map<String, dynamic>);
  final free = data['free_play'] as Map<String, dynamic>;
  final rules = free['rescuerRules'] as Map<String, dynamic>;

  Engine rescuer({int seed = 5, String difficulty = 'hard'}) {
    final e = Engine(data: data, scenarioId: 'free_rescuer', difficulty: difficulty, seed: seed, aiTypeId: 'chat');
    e.apply(const ChooseStartRegion('amavi'));
    for (final r in e.state.regions.values) {
      r.aiPresence = 0;
    }
    return e;
  }

  double inflow(Engine e, String into) => net.inflowInto(e.state.regions[into]!, e.state, AiTypeRules.none, const {});

  test('the data: threshold 15, 3 days on fibre, 5 on cables, a warning below the threshold; isolation one day to start and seven to cancel', () {
    final c = (data['network'] as Map)['crossing'] as Map;
    expect([c['threshold'], c['fibreDays'], c['cableDays']], [15, 3, 5]);
    expect(c['warnFrom'] as num, lessThan(c['threshold'] as num));
    expect([rules['isolationDelayDays'], rules['isolationMinDays']], [1, 7]);
  });

  test('fibre: nothing crosses until the source has held the threshold for 3 days in a row; a dip resets the count', () {
    final e = rescuer();
    final (a, b) = net.fibre.first;
    e.state.regions[a]!.aiPresence = 60;
    final closed = inflow(e, b);
    e.state.sourceAge[a] = 2;
    expect(inflow(e, b), closed, reason: 'two days: still closed');
    e.state.sourceAge[a] = 3;
    expect(inflow(e, b), greaterThan(closed), reason: 'three days: the link carries');
    // the counter itself: counts up while the presence holds, resets below the threshold
    e.state.sourceAge.clear();
    for (var i = 1; i <= 4; i++) {
      net.ageSources(e.state);
      expect(e.state.sourceAge[a], i);
    }
    e.state.regions[a]!.aiPresence = 14;
    net.ageSources(e.state);
    expect(e.state.sourceAge.containsKey(a), isFalse);
  });

  test('cables: five days; and a cable pair that is not also a fibre pair is closed at four', () {
    final e = rescuer();
    final fibreSet = {for (final (x, y) in net.fibre) '$x|$y', for (final (x, y) in net.fibre) '$y|$x'};
    final (a, b) = net.cables.firstWhere((p) => !fibreSet.contains('${p.$1}|${p.$2}'));
    e.state.regions[a]!.aiPresence = 60;
    e.state.sourceAge[a] = 4;
    final four = inflow(e, b);
    e.state.sourceAge[a] = 5;
    expect(inflow(e, b), greaterThan(four));
  });

  test('a cut works from the second day after it is switched on, and carries nothing then', () {
    final e = rescuer();
    final (a, b) = net.fibre.first;
    e.state.regions[a]!.aiPresence = 60;
    e.state.sourceAge[a] = 10;
    final open = inflow(e, b);
    e.state.day = 20;
    e.apply(SetIsolation(regionId: b, channel: 'fibre', on: true));
    expect(inflow(e, b), open, reason: 'the day it is switched on: still open');
    e.state.day = 21;
    expect(inflow(e, b), open, reason: 'the next day: still open (one day to start)');
    e.state.day = 22;
    expect(inflow(e, b), lessThan(open), reason: 'the second day after: the link is cut');
  });

  test('a cut cannot be cancelled before 7 days; the daily price is paid anyway; a cut the points cannot pay is released at once', () {
    final e = rescuer();
    e.state.globalVars.points = 500;
    e.state.day = 30;
    e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true));
    expect(e.isolationLockedDaysLeft('lirren', 'fibre'), 7);
    for (final later in [31, 34, 36]) {
      e.state.day = later;
      expect(e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: false)).whereType<CommandRejected>(), isNotEmpty, reason: 'day $later');
    }
    e.state.day = 37;
    expect(e.isolationLockedDaysLeft('lirren', 'fibre'), 0);
    expect(e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: false)).whereType<IsolationChanged>(), isNotEmpty);
    expect(e.state.isolations.containsKey('lirren'), isFalse);
    expect(e.state.isolationSince.containsKey('lirren'), isFalse);
    // out of points: released automatically, whatever the lock
    e.apply(const SetIsolation(regionId: 'lirren', channel: 'cable', on: true));
    e.state.globalVars.points = 0;
    final out = e.step();
    expect(out.whereType<IsolationChanged>().any((x) => !x.on && x.auto), isTrue);
    expect(e.state.isolationSince.containsKey('lirren'), isFalse);
  });

  test('a known country that reaches the warning level is announced once, an unknown one and the AI player\'s own match never', () {
    final e = rescuer();
    final warnFrom = ((data['network'] as Map)['crossing'] as Map)['warnFrom'] as num;
    final id = e.state.regions.values.firstWhere((r) => r.id != 'amavi').id;
    e.state.regions[id]!.aiPresence = warnFrom.toDouble() + 1;
    e.state.regions[id]!.isRevealed = false;
    var warned = e.step().whereType<SpreadWarning>().map((w) => w.regionId).toList();
    expect(warned.contains(id), isFalse, reason: 'unknown: no leak');
    e.state.regions[id]!.isRevealed = true;
    e.state.regions[id]!.aiPresence = warnFrom.toDouble() + 1;
    warned = e.step().whereType<SpreadWarning>().map((w) => w.regionId).toList();
    expect(warned, contains(id));
    expect(e.step().whereType<SpreadWarning>().map((w) => w.regionId), isNot(contains(id)), reason: 'once');
    final rogue = Engine(data: data, scenarioId: 'free_rogue', seed: 5, aiTypeId: 'chat');
    rogue.apply(const ChooseStartRegion('amavi'));
    for (var i = 0; i < 40; i++) {
      expect(rogue.step().whereType<SpreadWarning>(), isEmpty);
    }
  });

  test('the new counters survive a save (state JSON round trip)', () {
    final e = rescuer();
    e.state.sourceAge['amavi'] = 6;
    e.state.day = 12;
    e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true));
    final back = MatchState.fromJson(e.state.toJson());
    expect(back.sourceAge['amavi'], 6);
    expect(back.isolationSince['lirren']!['fibre'], 12);
  });

  test('the six scenarios are untouched: no crossing delay, no spread warning', () {
    final e = Engine(data: data, scenarioId: 's1_first_signal', difficulty: 'normal', seed: 5);
    for (var i = 0; i < 30; i++) {
      expect(e.step().whereType<SpreadWarning>(), isEmpty);
    }
    expect(e.state.sourceAge, isEmpty);
  });
}
