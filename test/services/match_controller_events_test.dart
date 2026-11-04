import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';

/// A15 / D67 / G10f: a decision answered once never returns; one decision window per day; news never opens a window.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  Future<void> playOut(String scenarioId, int seed) async {
    final c = MatchController(
      scenarioId: scenarioId,
      difficulty: 'normal',
      seed: seed,
    )..init();
    addTearDown(c.dispose);
    c.setSpeed(0); // we drive days by hand

    final windowsByDay = <int, int>{};
    final decisionsShown = <String>[];
    var guard = 0;

    while (!c.isFinished && guard++ < 500) {
      c.stepDay();

      final decision = c.pendingEvent;
      if (decision != null) {
        windowsByDay.update(c.state.day, (n) => n + 1, ifAbsent: () => 1);
      }
      if (decision != null) {
        final id = decision['id'] as String;
        decisionsShown.add(id);
        final choices = (decision['choices'] as List).cast<Map<String, dynamic>>();
        final free = choices.indexWhere((ch) => (ch['costPoints'] as int? ?? 0) <= c.state.globalVars.points);
        c.chooseEventChoice(id, free < 0 ? 0 : free);
        expect(c.pendingEvent, isNull, reason: '$scenarioId seed $seed: $id still pending after answer');
      }
    }

    expect(decisionsShown.toSet().length, decisionsShown.length,
        reason: '$scenarioId seed $seed: a decision was shown twice: $decisionsShown');
    expect(windowsByDay.values.every((n) => n == 1), isTrue,
        reason: '$scenarioId seed $seed: two windows on one day: $windowsByDay');
    expect(decisionsShown, isNotEmpty, reason: '$scenarioId seed $seed produced no decision at all');
  }

  for (final sid in ['s1_first_signal', 's2_open_weights', 's3_brownout']) {
    for (final seed in [3, 11]) {
      test('$sid seed $seed: decisions never repeat, one window per day', () async {
        await playOut(sid, seed);
      });
    }
  }

  test('news never opens a window or stops the clock: it lands in the news log only (G10f)', () async {
    final c = MatchController(
      scenarioId: 's1_first_signal',
      difficulty: 'normal',
      seed: 3,
    )..init();
    addTearDown(c.dispose);
    c.setSpeed(0);

    var guard = 0;
    while (c.state.day < 6 && guard++ < 50) {
      c.stepDay();
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
    }
    // s1 scripted audit report is on day 3 (news): logged in the news bar, no window
    expect(c.newsHistory.any((n) => n.eventId == 's1_e_audit_report' && !n.isDecision), isTrue);
    expect(c.pendingEvent, isNull);
  });
}
