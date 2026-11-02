import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

void main() {
  group('Event and milestone system', () {
    late Map<String, dynamic> data;

    setUp(() {
      data = loadTestData();
    });

    test('Scripted event fires on designated day and milestone fires when condition met', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 100);

      // s1 scripted event s1_e_audit_report is at day 3
      while (engine.state.day < 2) {
        engine.step();
      }

      final eventsDay3 = engine.step();
      final hasAudit = eventsDay3.whereType<EventFired>().any((e) => e.eventId == 's1_e_audit_report');
      expect(hasAudit, isTrue);

      // Trigger milestone by setting condition
      engine.state.globalVars.lossOfControl = 45.0; // s1_ms_loc40 when LoC >= 40
      final eventsNext = engine.step();
      final hasMilestone = eventsNext.whereType<MilestoneReached>().any((e) => e.id == 's1_ms_loc40');
      expect(hasMilestone, isTrue);
    });

    test('Pending event choice pauses day advancement until resolved', () {
      final engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 100);

      // Set pending event manually
      final decisionEvent = {
        'id': 'test_decision',
        'kind': 'decision',
        'trigger': {'type': 'scripted', 'day': 1},
        'text': {'ar': 'q', 'tr': 'q', 'en': 'q'},
        'choices': [
          {
            'label': {'ar': 'a', 'tr': 'a', 'en': 'a'},
            'costPoints': 2,
            'effects': [
              {'target': 'global', 'var': 'attention', 'op': 'add', 'value': 5}
            ]
          }
        ]
      };
      engine.state.pendingEvent = decisionEvent;

      // Attempting to advance day without resolving choice is rejected
      final stepResult = engine.step();
      expect(stepResult.any((e) => e is CommandRejected), isTrue);

      // Choosing choice resolves the pending event and applies effects
      engine.state.globalVars.points = 10;
      final curAtt = engine.state.globalVars.attention;
      final chooseResult = engine.apply(const ChooseEvent('test_decision', 0));
      expect(chooseResult.any((e) => e is CommandRejected), isFalse);
      expect(engine.state.pendingEvent, isNull);
      expect(engine.state.globalVars.points, 8);
      expect(engine.state.globalVars.attention, curAtt + 5);
    });
  });
}

