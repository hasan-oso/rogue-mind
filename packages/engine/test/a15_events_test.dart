import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// A15 / D67: one event per day, decision events (with choices) at most once per match.
void main() {
  final data = loadTestData();
  final scenarios = (data['scenarios']['scenarios'] as List).cast<Map<String, dynamic>>();

  group('A15 event scheduling', () {
    for (final sc in scenarios) {
      final sid = sc['id'] as String;
      final decisionIds = (sc['events'] as List)
          .cast<Map<String, dynamic>>()
          .where((e) => (e['choices'] as List?)?.isNotEmpty ?? false)
          .map((e) => e['id'] as String)
          .toSet();

      test('$sid: <=1 event per day and every decision shown at most once (20 seeds)', () {
        for (var seed = 1; seed <= 20; seed++) {
          final engine = Engine(data: data, scenarioId: sid, seed: seed);
          final seenDecisions = <String>{};
          var guard = 0;

          while (!engine.state.isFinished && guard++ < 400) {
            final emitted = engine.step();
            final fired = emitted.whereType<EventFired>().toList();
            expect(fired.length, lessThanOrEqualTo(1),
                reason: '$sid seed $seed day ${engine.state.day}: ${fired.map((e) => e.eventId)}');

            for (final f in fired) {
              if (decisionIds.contains(f.eventId)) {
                expect(seenDecisions.add(f.eventId), isTrue,
                    reason: '$sid seed $seed: decision ${f.eventId} shown twice');
              }
            }

            final pending = engine.state.pendingEvent;
            if (pending != null) {
              final choices = (pending['choices'] as List).cast<Map<String, dynamic>>();
              var pick = 0;
              for (var i = 0; i < choices.length; i++) {
                if ((choices[i]['costPoints'] as int? ?? 0) <=
                    (choices[pick]['costPoints'] as int? ?? 0)) {
                  pick = i;
                }
              }
              final res = engine.apply(ChooseEvent(pending['id'] as String, pick));
              expect(res.whereType<CommandRejected>(), isEmpty);
              expect(engine.state.pendingEvent, isNull);
            }
          }
        }
      });
    }
  });
}
