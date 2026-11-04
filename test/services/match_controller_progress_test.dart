import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';

/// A13 items 3/6/7: own vs adversary progress (the old cureProgress fraction bug is gone), history, drivers, neighbours.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  MatchController make(String scenario) {
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 5)..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    return c;
  }

  test('rescuer: own progress is containment, adversary is AI autonomy, both 0..100', () {
    final c = make('s1_first_signal');
    expect(c.isRescuer, isTrue);
    c.state.globalVars.containmentProgress = 42.0;
    c.state.globalVars.autonomyProgress = 17.0;
    expect(c.ownProgress, 42.0);
    expect(c.opponentProgress, 17.0);
    expect(c.opponentLimit, 80.0); // loss_of_control_max from the scenario
  });

  test('rogue AI: own progress is autonomy, adversary is the human countermeasures', () {
    final c = make('s2_open_weights');
    expect(c.isRescuer, isFalse);
    c.state.globalVars.autonomyProgress = 33.0;
    c.state.globalVars.countermeasureProgress = 61.0;
    expect(c.ownProgress, 33.0);
    expect(c.opponentProgress, 61.0);
    expect(c.opponentLimit, 100.0);
  });

  test('progress history gains one point per simulated day', () {
    final c = make('s1_first_signal');
    final before = c.progressHistory.length;
    var guard = 0;
    while (c.state.day < before + 5 && guard++ < 50) {
      c.stepDay();
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      if (c.infoEvent != null) c.dismissInfoEvent();
    }
    expect(c.progressHistory.length, greaterThan(before));
    expect(c.progressHistory.last.day, c.state.day);
    expect(c.progressHistory.every((p) => p.own >= 0 && p.own <= 100 && p.opponent >= 0 && p.opponent <= 100), isTrue);
  });

  test('adversary drivers are the top 3 stats, strongest first', () {
    final c = make('s1_first_signal');
    c.state.globalVars.aiCapability = 70.0;
    c.state.globalVars.lossOfControl = 20.0;
    c.state.globalVars.aiStealth = 45.0;
    final d = c.opponentDrivers;
    expect(d.length, 3);
    expect(d.map((x) => x.statKey).toList(), ['ai_capability', 'ai_stealth', 'loss_of_control']);
  });

  test('neighbours are symmetric and include the data links', () {
    final c = make('s1_first_signal');
    final links = GameRepository.instance.linksData;
    for (final l in links.take(5)) {
      expect(c.neighborsOf(l['a'] as String), contains(l['b']));
      expect(c.neighborsOf(l['b'] as String), contains(l['a']));
    }
    for (final id in c.state.regions.keys) {
      for (final n in c.neighborsOf(id)) {
        expect(c.neighborsOf(n), contains(id), reason: '$id <-> $n');
      }
    }
  });
}
