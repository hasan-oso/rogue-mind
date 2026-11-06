import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// g9e: the end-of-match "second chance" hook (ads_config.endOfMatch.secondChance) reopens a lost match once.
void main() {
  final data = loadTestData();

  /// Steps the engine until it ends (resolving any event choice on the way), at most a few days.
  void stepUntilEnded(Engine engine) {
    for (var i = 0; i < 4 && !engine.state.ended; i++) {
      final pending = engine.state.pendingEvent;
      if (pending != null) engine.apply(ChooseEvent(pending['id'] as String, 0));
      engine.step();
    }
  }

  Engine lostByLoss(String scenario, {required double loc}) {
    final engine = Engine(data: data, scenarioId: scenario, seed: 3);
    engine.state.day = 40;
    engine.state.globalVars.lossOfControl = loc;
    stepUntilEnded(engine);
    return engine;
  }

  test('rescuer: a loss of control reopens the match once, with loss of control reset to 70', () {
    final engine = lostByLoss('s1_first_signal', loc: 95);
    expect(engine.state.ended, isTrue);
    expect(engine.state.endResult, anyOf('lose', 'narrowLose'));

    final res = engine.apply(const ApplyAdReward('second_chance'));
    expect(res.whereType<CommandRejected>(), isEmpty);
    expect(engine.state.ended, isFalse);
    expect(engine.state.endResult, isNull);
    expect(engine.state.globalVars.lossOfControl, 70.0);
    expect(engine.state.secondChanceUsed, isTrue);

    // lose again: the second chance cannot be used twice
    engine.state.globalVars.lossOfControl = 95;
    stepUntilEnded(engine);
    expect(engine.state.ended, isTrue);
    final again = engine.apply(const ApplyAdReward('second_chance'));
    expect(again.whereType<CommandRejected>(), isNotEmpty);
  });

  test('rogue AI: complete countermeasures are cut by 15 on a second chance (G12b)', () {
    final engine = Engine(data: data, scenarioId: 's2_open_weights', seed: 3);
    engine.state.day = 40;
    engine.state.globalVars.countermeasureProgress = 100;
    stepUntilEnded(engine);
    expect(engine.state.ended, isTrue);
    final res = engine.apply(const ApplyAdReward('second_chance'));
    expect(res.whereType<CommandRejected>(), isEmpty);
    expect(engine.state.ended, isFalse);
    expect(engine.state.globalVars.countermeasureProgress, lessThanOrEqualTo(85.0));
  });

  test('not before the minimum day, not while playing, never after a time-out', () {
    final early = Engine(data: data, scenarioId: 's1_first_signal', seed: 3);
    early.state.day = 10;
    early.state.globalVars.lossOfControl = 95;
    stepUntilEnded(early);
    expect(early.state.ended, isTrue);
    expect(early.apply(const ApplyAdReward('second_chance')).whereType<CommandRejected>(), isNotEmpty);

    final playing = Engine(data: data, scenarioId: 's1_first_signal', seed: 3);
    expect(playing.apply(const ApplyAdReward('second_chance')).whereType<CommandRejected>(), isNotEmpty);

    final timeout = Engine(data: data, scenarioId: 's1_first_signal', seed: 3);
    timeout.state.day = 239;
    timeout.state.globalVars.containmentProgress = 10;
    stepUntilEnded(timeout);
    expect(timeout.state.ended, isTrue);
    expect(timeout.state.endReason, 'time_expired');
    expect(timeout.apply(const ApplyAdReward('second_chance')).whereType<CommandRejected>(), isNotEmpty);
  });

  test('the flag survives serialization', () {
    final engine = lostByLoss('s1_first_signal', loc: 95);
    engine.apply(const ApplyAdReward('second_chance'));
    final copy = MatchState.fromJson(engine.state.toJson());
    expect(copy.secondChanceUsed, isTrue);
  });
}
