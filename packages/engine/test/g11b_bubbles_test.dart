import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11b (D91): bubbles are pinned on the centres of breached regions only - the first-breach bubble and the random ones.
void main() {
  final data = loadTestData();
  final scenarios = (data['scenarios']['scenarios'] as List).cast<Map<String, dynamic>>();

  for (final sc in scenarios) {
    final sid = sc['id'] as String;
    test('$sid: every bubble sits in a region the AI has breached (10 seeds)', () {
      var seen = 0;
      for (var seed = 1; seed <= 10; seed++) {
        final e = Engine(data: data, scenarioId: sid, seed: seed);
        var guard = 0;
        while (!e.state.isFinished && guard++ < 260) {
          e.step();
          final pending = e.state.pendingEvent;
          if (pending != null) e.apply(ChooseEvent(pending['id'] as String, 0));
          for (final b in e.state.bubbles) {
            seen++;
            expect(e.state.breachedRegionIds.contains(b.regionId), isTrue,
                reason: '$sid seed $seed day ${e.state.day}: bubble ${b.id} in unbreached ${b.regionId}');
            // a first-breach bubble (id breach_<region>) may sit in a region the player has not revealed yet; random ones never do
            if (!b.id.startsWith('breach_')) expect(e.state.regions[b.regionId]!.isRevealed, isTrue);
          }
        }
      }
      expect(seen, greaterThan(0), reason: 'the test must have seen bubbles');
    });
  }

  test('the random bubble picks only breached regions, so none appears before the first breach', () {
    final e = Engine(data: data, scenarioId: 's1_first_signal', seed: 3);
    // day 1: nothing breached yet (presence below the threshold) -> no random bubble can exist
    e.step();
    if (e.state.breachedRegionIds.isEmpty) {
      expect(e.state.bubbles, isEmpty);
    }
  });
}
