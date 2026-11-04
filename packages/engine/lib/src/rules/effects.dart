import '../model/active_effect.dart';
import '../model/match_state.dart';

class EffectApplier {
  /// Applies a list of raw effects (from JSON) to [state].
  /// [source] indicates origin: 'modifier', 'event', 'choice', 'milestone', 'ability'.
  static void applyAll(
    MatchState state,
    List<dynamic> effectsJson, {
    required String source,
    String? sourceId,
  }) {
    for (var i = 0; i < effectsJson.length; i++) {
      final eff = effectsJson[i] as Map<String, dynamic>;
      applySingle(
        state,
        eff,
        source: source,
        effectId: sourceId != null ? '${sourceId}_$i' : 'eff_${state.day}_$i',
      );
    }
  }

  static void applySingle(
    MatchState state,
    Map<String, dynamic> eff, {
    required String source,
    required String effectId,
  }) {
    final rawTarget = eff['target'];
    final varName = eff['var'] as String;
    final op = eff['op'] as String;
    final val = (eff['value'] as num).toDouble();
    final duration = eff['durationDays'] as int?;

    String targetType;
    String? tag;
    String? regionId;

    if (rawTarget == 'global') {
      targetType = 'global';
    } else if (rawTarget == 'all') {
      targetType = 'all'; // every region (D75)
    } else if (rawTarget is Map<String, dynamic>) {
      if (rawTarget.containsKey('tag')) {
        targetType = 'tag';
        tag = rawTarget['tag'] as String;
      } else if (rawTarget.containsKey('region')) {
        targetType = 'region';
        regionId = rawTarget['region'] as String;
      } else {
        throw ArgumentError('Invalid target map: $rawTarget');
      }
    } else {
      throw ArgumentError('Unknown target: $rawTarget');
    }

    // D03 semantics:
    if (duration != null && duration >= 1) {
      // Temporary effect
      state.activeEffects.add(
        ActiveEffect(
          id: effectId,
          target: targetType,
          variable: varName,
          op: op,
          value: val,
          remainingDays: duration,
          tag: tag,
          regionId: regionId,
        ),
      );
      if (op == 'add') {
        _applyAdd(state, targetType, varName, val, tag: tag, regionId: regionId);
      }
      // Temporary mul is applied dynamically in calculations via activeEffects.
    } else {
      // Permanent effect without duration
      if (op == 'set') {
        _applySet(state, targetType, varName, val, tag: tag, regionId: regionId);
      } else if (op == 'add') {
        _applyAdd(state, targetType, varName, val, tag: tag, regionId: regionId);
      } else if (op == 'mul') {
        if (source == 'modifier') {
          // Permanent rate multiplier for the match
          state.activeEffects.add(
            ActiveEffect(
              id: effectId,
              target: targetType,
              variable: varName,
              op: 'mul',
              value: val,
              remainingDays: -1, // Permanent
              tag: tag,
              regionId: regionId,
            ),
          );
        } else {
          // Instant one-off multiply
          _applyMulInstant(state, targetType, varName, val, tag: tag, regionId: regionId);
        }
      }
    }
  }

  static void _applyAdd(
    MatchState state,
    String target,
    String varName,
    double value, {
    String? tag,
    String? regionId,
  }) {
    if (target == 'global') {
      final cur = state.globalVars.getByName(varName);
      state.globalVars.setByName(varName, cur + value);
    } else {
      for (final r in state.regions.values) {
        if (target == 'tag' && !r.tags.contains(tag)) continue;
        if (target == 'region' && r.id != regionId) continue;
        final cur = r.getByName(varName);
        r.setByName(varName, cur + value);
      }
    }
  }

  static void _applySet(
    MatchState state,
    String target,
    String varName,
    double value, {
    String? tag,
    String? regionId,
  }) {
    if (target == 'global') {
      state.globalVars.setByName(varName, value);
    } else {
      for (final r in state.regions.values) {
        if (target == 'tag' && !r.tags.contains(tag)) continue;
        if (target == 'region' && r.id != regionId) continue;
        r.setByName(varName, value);
      }
    }
  }

  static void _applyMulInstant(
    MatchState state,
    String target,
    String varName,
    double value, {
    String? tag,
    String? regionId,
  }) {
    if (target == 'global') {
      final cur = state.globalVars.getByName(varName);
      state.globalVars.setByName(varName, cur * value);
    } else {
      for (final r in state.regions.values) {
        if (target == 'tag' && !r.tags.contains(tag)) continue;
        if (target == 'region' && r.id != regionId) continue;
        final cur = r.getByName(varName);
        r.setByName(varName, cur * value);
      }
    }
  }

  /// Ticks active effects at the end of the day. Reverses expired add effects and removes expired mul.
  static void tickActiveEffects(MatchState state) {
    for (var i = state.activeEffects.length - 1; i >= 0; i--) {
      final eff = state.activeEffects[i];
      if (eff.remainingDays < 0) continue; // Permanent modifier

      eff.remainingDays--;
      if (eff.remainingDays <= 0) {
        state.activeEffects.removeAt(i);
        if (eff.op == 'add') {
          // Reverse temporary add
          _applyAdd(
            state,
            eff.target,
            eff.variable,
            -eff.value,
            tag: eff.tag,
            regionId: eff.regionId,
          );
        }
      }
    }
  }

  /// Calculates composite mul multiplier for a given variable on a specific region or global.
  static double getMulMultiplier(
    MatchState state,
    String varName, {
    String? regionId,
    List<String>? tags,
  }) {
    var mult = 1.0;
    for (final eff in state.activeEffects) {
      if (eff.op != 'mul' || eff.variable != varName) continue;
      if (eff.target == 'global') {
        mult *= eff.value;
      } else if (eff.target == 'all') {
        mult *= eff.value;
      } else if (eff.target == 'tag' && tags != null && eff.tag != null && tags.contains(eff.tag)) {
        mult *= eff.value;
      } else if (eff.target == 'region' && eff.regionId == regionId) {
        mult *= eff.value;
      }
    }
    return mult;
  }
}

