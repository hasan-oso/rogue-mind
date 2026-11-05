// ignore_for_file: non_constant_identifier_names
import 'dart:math' as math;

import '../model/bubble.dart';
import '../model/match_state.dart';
import 'effects.dart';

class RoleStepSimulator {
  RoleStepSimulator(this.constants, {this.locMult = 1.0, this.cmMult = 1.0, this.autonomyMult = 1.0, this.incomeMult = 1.0, this.bubbleChance, required this.rules});

  /// G11i (free play): a multiplier of the daily points income (replaces what the bubbles of every day used to give) and the
  /// scenario's own chance of a bubble per day (null = the global constant).
  final double incomeMult;
  final double? bubbleChance;

  /// Research type: the AI gains autonomy faster (data/ai_types.json).
  final double autonomyMult;
  final Map<String, dynamic> constants;

  /// data/actions.json `rules` (economyPointsWeight).
  final Map<String, dynamic> rules;

  /// g9f scenario overrides (balance.json scenarioOverrides): locMult scales how fast the AI gains ground (rescuer:
  /// loss of control, rogue: autonomy); cmMult scales how fast humans gain ground (rescuer: containment, rogue:
  /// countermeasures).
  final double locMult;
  final double cmMult;

  void step(
    MatchState state, {
    required double opponentParam1, // ai_growth_rate (rescuer) / HRR (rogue)
    required double opponentParam2, // ai_stealth_base (rescuer) / DS (rogue)
    required double opponentParam3, // ai_adaptation (rescuer) / RS (rogue)
  }) {
    final totalPop = state.regions.values.fold<int>(0, (sum, r) => sum + r.pop);
    final totalCompute = state.regions.values.fold<int>(0, (sum, r) => sum + r.compute);

    var P_w = 0.0;
    var P_c = 0.0;
    for (final r in state.regions.values) {
      P_w += (r.pop / totalPop) * (r.aiPresence / 100.0);
      P_c += (r.compute / totalCompute) * (r.aiPresence / 100.0);
    }

    if (state.role == 'rescuer') {
      _stepRescuer(
        state,
        P_w: P_w,
        P_c: P_c,
        aiGrowthRate: opponentParam1,
        aiStealthBase: opponentParam2,
        aiAdaptation: opponentParam3,
      );
    } else {
      _stepRogue(
        state,
        P_w: P_w,
        P_c: P_c,
        humanResponseRate: opponentParam1,
        detectionSensitivity: opponentParam2,
        regulationSpeed: opponentParam3,
      );
    }

    // Apply floors from labEffects
    if (state.labEffects.stealthFloor > 0 &&
        state.globalVars.aiStealth < state.labEffects.stealthFloor) {
      state.globalVars.aiStealth = state.labEffects.stealthFloor;
    }
    if (state.labEffects.trustFloor > 0 &&
        state.globalVars.publicTrust < state.labEffects.trustFloor) {
      state.globalVars.publicTrust = state.labEffects.trustFloor;
    }

    // Bubble lifecycle & spawn
    _stepBubbles(state);
  }

  void _stepRescuer(
    MatchState state, {
    required double P_w,
    required double P_c,
    required double aiGrowthRate,
    required double aiStealthBase,
    required double aiAdaptation,
  }) {
    var locBase = (constants['locBase'] as num).toDouble() * locMult;
    if (state.rates.containsKey('loc_reduce_pct')) {
      locBase *= (1.0 - state.rates['loc_reduce_pct']! / 100.0);
    }

    final locRecover = (constants['locRecover'] as num).toDouble();
    final contBase = (constants['contBase'] as num).toDouble();
    final capBase = (constants['capBase'] as num).toDouble();
    final stealthCut = (constants['stealthCut'] as num).toDouble();
    final ptsBase = (constants['ptsBase'] as num).toDouble();

    final Og = state.globalVars.oversightGlobal;
    final T = state.globalVars.publicTrust;
    final C = state.globalVars.aiCapability;
    final S = state.globalVars.aiStealth;

    final R_cont = state.rates['containment_progress'] ?? 0.0;
    final R_reveal = state.rates['reveal'] ?? 0.0;
    final R_pts = 1.0 +
        (state.rates['points_pct'] ?? 0.0) / 100.0 +
        (state.labEffects.pointsPct / 100.0);

    // LoC update
    final deltaLoC = locBase *
            aiGrowthRate *
            P_w *
            (1.0 - 0.5 * Og / 100.0) *
            (0.5 + C / 200.0) -
        locRecover * (Og / 100.0) * (T / 100.0);
    state.globalVars.lossOfControl += deltaLoC;

    // Containment progress update
    var progressMult = 1.0;
    if (state.labEffects.progressRatePct > 0) {
      progressMult += state.labEffects.progressRatePct / 100.0;
    }
    final deltaCont =
        contBase * R_cont * (0.5 + Og / 200.0) * (1.0 - S / 200.0) * progressMult * cmMult;
    state.globalVars.containmentProgress += deltaCont;

    // AI Capability update
    final deltaC = capBase * aiGrowthRate * P_c * (1.0 - C / 100.0) * EffectApplier.getMulMultiplier(state, 'ai_capability');
    state.globalVars.aiCapability += deltaC;

    // AI Stealth update
    final M_S = EffectApplier.getMulMultiplier(state, 'ai_stealth');
    final stealthBaseEff = 0.5 * aiStealthBase * M_S;
    final deltaS =
        stealthBaseEff * aiAdaptation * (1.0 - S / 100.0) - stealthCut * R_reveal;
    state.globalVars.aiStealth += deltaS;

    // Daily Points update
    final deltaPts = ptsBase * (0.6 + T / 250.0) * R_pts * _incomeFactor(state) * incomeMult;
    state.globalVars.points += deltaPts;

    // Regen rates
    if (state.rates.containsKey('trust_regen')) {
      state.globalVars.publicTrust += state.rates['trust_regen']!;
    }
    if (state.rates.containsKey('oversight_regen')) {
      state.globalVars.oversightGlobal += state.rates['oversight_regen']!;
    }
  }

  void _stepRogue(
    MatchState state, {
    required double P_w,
    required double P_c,
    required double humanResponseRate,
    required double detectionSensitivity,
    required double regulationSpeed,
  }) {
    final autBase = (constants['autBase'] as num).toDouble();
    var cmBase = (constants['cmBase'] as num).toDouble();
    if (state.rates.containsKey('cm_reduce_pct')) {
      cmBase *= (1.0 - state.rates['cm_reduce_pct']! / 100.0);
    }
    final cmReg = (constants['cmReg'] as num).toDouble();
    final capBaseR = (constants['capBaseR'] as num).toDouble();
    final stealthRegen = (constants['stealthRegen'] as num).toDouble();
    final stealthLoss = (constants['stealthLoss'] as num).toDouble();
    final trustDrift = (constants['trustDrift'] as num).toDouble();
    final trustHit = (constants['trustHit'] as num).toDouble();
    final locRogue = (constants['locRogue'] as num).toDouble();
    final ptsBaseR = (constants['ptsBaseR'] as num).toDouble();

    final C = state.globalVars.aiCapability;
    final S = state.globalVars.aiStealth;
    final A = state.globalVars.attention;
    final Og = state.globalVars.oversightGlobal;
    final T = state.globalVars.publicTrust;
    final LoC = state.globalVars.lossOfControl;

    final R_aut = state.rates['autonomy'] ?? 0.0;
    final R_cap = (state.rates['capability_pct'] ?? 0.0) / 100.0;
    final R_ste = (state.rates['stealth_pct'] ?? 0.0) / 100.0;
    final R_pts = (state.rates['points_pct'] ?? 0.0) / 100.0 +
        (state.labEffects.pointsPct / 100.0);

    // Autonomy update
    var progressMult = 1.0;
    if (state.labEffects.progressRatePct > 0) {
      progressMult += state.labEffects.progressRatePct / 100.0;
    }
    final deltaAut = autBase *
        locMult *
        autonomyMult *
        (0.3 + C / 100.0) *
        (0.3 + P_c) *
        (1.0 + R_aut) *
        progressMult;
    state.globalVars.autonomyProgress += deltaAut;

    // Countermeasure update
    final deltaCm = cmBase *
            humanResponseRate *
            (0.2 + A / 100.0) *
            (0.3 + Og / 100.0) *
            (1.0 - S / 150.0) +
        cmReg * regulationSpeed * (1.0 - T / 100.0);
    state.globalVars.countermeasureProgress += deltaCm * cmMult;

    // Capability update
    final deltaC = capBaseR * P_c * (1.0 - C / 100.0) * (1.0 + R_cap) * EffectApplier.getMulMultiplier(state, 'ai_capability');
    state.globalVars.aiCapability += deltaC;

    // Stealth update
    final deltaS = stealthRegen * (1.0 - S / 100.0) * (1.0 + R_ste) -
        stealthLoss * detectionSensitivity * (A / 100.0);
    state.globalVars.aiStealth += deltaS;

    // Trust drift & hit
    final deltaT = trustDrift * (1.0 - T / 100.0) - trustHit * (LoC / 100.0);
    state.globalVars.publicTrust += deltaT;

    // LoC
    final deltaLoC = locRogue * P_w * (0.5 + C / 200.0);
    state.globalVars.lossOfControl += deltaLoC;

    // Points
    final deltaPts = ptsBaseR * (0.4 + P_c) * (1.0 + R_pts) * _incomeFactor(state) * incomeMult;
    state.globalVars.points += deltaPts;
  }

  /// Income factor: temporary points_income multipliers (actions) and, for the rescuer, the world economy: harsh
  /// actions make the world poorer and slow the research income (D75).
  double _incomeFactor(MatchState state) {
    var f = EffectApplier.getMulMultiplier(state, 'points_income');
    if (state.role == 'rescuer') {
      // relative to the start value: an untouched world pays full income, a poorer one less
      final avg = state.regions.values.fold<double>(0.0, (a, r) => a + r.economy) / state.regions.length;
      final start = (rules['economyStart'] as num).toDouble();
      f *= 1.0 - (rules['economyPointsWeight'] as num).toDouble() * (1.0 - math.min(1.0, avg / start));
    }
    return f;
  }

  void _stepBubbles(MatchState state) {
    // 1. Tick existing bubbles
    for (var i = state.bubbles.length - 1; i >= 0; i--) {
      state.bubbles[i].remainingDays--;
      if (state.bubbles[i].remainingDays <= 0) {
        state.bubbles.removeAt(i);
      }
    }

    // 2. Spawn chance
    final bubbleMax = constants['bubbleMax'] as int;
    if (state.bubbles.length >= bubbleMax) return;

    var bubbleChance = this.bubbleChance ?? (constants['bubbleChance'] as num).toDouble();
    if (state.labEffects.bubbleChancePct > 0) {
      bubbleChance *= (1.0 + state.labEffects.bubbleChancePct / 100.0);
    }

    if (state.rng.nextDouble() < bubbleChance) {
      // G11b (D91): bubbles are pinned on the centres of breached regions only
      final candidates = state.regions.values.where((r) => r.isRevealed && state.breachedRegionIds.contains(r.id)).toList();
      if (candidates.isEmpty) return;

      final targetRegion = candidates[state.rng.nextInt(candidates.length)];
      final alertShare = (constants['alertBubbleShare'] as num).toDouble();
      final isAlert = state.rng.nextDouble() < alertShare;

      int val;
      if (isAlert) {
        val = constants['alertBubbleValue'] as int;
      } else {
        final bMin = constants['bubbleValueMin'] as int;
        final bMax = constants['bubbleValueMax'] as int;
        val = state.rng.nextIntRange(bMin, bMax) + state.labEffects.bubbleValueAdd;
      }

      final life = constants['bubbleLifeDays'] as int;
      final b = Bubble(
        id: 'bubble_${state.day}_${state.bubbles.length}',
        regionId: targetRegion.id,
        isAlert: isAlert,
        value: val,
        remainingDays: life,
      );
      state.bubbles.add(b);
    }
  }
}

