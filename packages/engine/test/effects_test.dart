import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

void main() {
  group('Effects and D03 rules', () {
    late Map<String, dynamic> data;
    late Engine engine;

    setUp(() {
      data = loadTestData();
      engine = Engine(data: data, scenarioId: 's1_first_signal', seed: 42);
    });

    test('Permanent add without duration on global variable', () {
      final initialLoC = engine.state.globalVars.lossOfControl;
      EffectApplier.applySingle(
        engine.state,
        {'target': 'global', 'var': 'loss_of_control', 'op': 'add', 'value': 10},
        source: 'event',
        effectId: 'test_add',
      );
      expect(engine.state.globalVars.lossOfControl, initialLoC + 10);
      expect(engine.state.activeEffects.any((e) => e.id == 'test_add'), isFalse);
    });

    test('Temporary add with duration is reversed after expiration', () {
      final initialLoC = engine.state.globalVars.lossOfControl;
      EffectApplier.applySingle(
        engine.state,
        {'target': 'global', 'var': 'loss_of_control', 'op': 'add', 'value': 15, 'durationDays': 2},
        source: 'event',
        effectId: 'temp_add',
      );
      expect(engine.state.globalVars.lossOfControl, initialLoC + 15);
      expect(engine.state.activeEffects.any((e) => e.id == 'temp_add'), isTrue);

      // Day 1 tick
      EffectApplier.tickActiveEffects(engine.state);
      expect(engine.state.globalVars.lossOfControl, initialLoC + 15);
      expect(engine.state.activeEffects.firstWhere((e) => e.id == 'temp_add').remainingDays, 1);

      // Day 2 tick (expires and reverses)
      EffectApplier.tickActiveEffects(engine.state);
      expect(engine.state.globalVars.lossOfControl, closeTo(initialLoC, 0.001));
      expect(engine.state.activeEffects.any((e) => e.id == 'temp_add'), isFalse);
    });

    test('Permanent mul from modifier is stored as permanent activeEffect', () {
      EffectApplier.applySingle(
        engine.state,
        {'target': 'global', 'var': 'ai_presence', 'op': 'mul', 'value': 1.25},
        source: 'modifier',
        effectId: 'mod_mul',
      );
      expect(engine.state.activeEffects.any((e) => e.id == 'mod_mul' && e.remainingDays == -1), isTrue);
      final mult = EffectApplier.getMulMultiplier(engine.state, 'ai_presence');
      expect(mult, 1.25);

      // Ticking days does not decrease remainingDays for permanent modifiers
      EffectApplier.tickActiveEffects(engine.state);
      expect(engine.state.activeEffects.firstWhere((e) => e.id == 'mod_mul').remainingDays, -1);
    });

    test('Instant mul from event without duration multiplies immediately', () {
      engine.state.globalVars.attention = 40.0;
      EffectApplier.applySingle(
        engine.state,
        {'target': 'global', 'var': 'attention', 'op': 'mul', 'value': 0.5},
        source: 'event',
        effectId: 'event_mul',
      );
      expect(engine.state.globalVars.attention, 20.0);
      expect(engine.state.activeEffects.any((e) => e.id == 'event_mul'), isFalse);
    });

    test('Set effect assigns target directly', () {
      EffectApplier.applySingle(
        engine.state,
        {'target': 'global', 'var': 'public_trust', 'op': 'set', 'value': 85},
        source: 'event',
        effectId: 'set_trust',
      );
      expect(engine.state.globalVars.publicTrust, 85.0);
    });

    test('Targeting by tag applies to all matching regions', () {
      final hubs = engine.state.regions.values.where((r) => r.tags.contains('compute_hub')).toList();
      expect(hubs.isNotEmpty, isTrue);

      for (final h in hubs) {
        h.aiPresence = 20.0;
      }

      EffectApplier.applySingle(
        engine.state,
        {
          'target': {'tag': 'compute_hub'},
          'var': 'ai_presence',
          'op': 'add',
          'value': 5
        },
        source: 'event',
        effectId: 'tag_boost',
      );

      for (final h in hubs) {
        expect(h.aiPresence, 25.0);
      }
    });
  });
}

