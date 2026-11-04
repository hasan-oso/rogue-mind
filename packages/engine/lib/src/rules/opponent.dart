// ignore_for_file: non_constant_identifier_names
import '../commands.dart';
import '../model/match_state.dart';
import 'effects.dart';
import 'spread.dart';

class OpponentSimulator {
  OpponentSimulator({
    required this.constants,
    required this.links,
    this.scaleMovePeriod = true,
    this.campaignMult = 1.0,
  });

  /// Military type, "shield": a human campaign cuts only this share of its usual cut.
  final double campaignMult;

  /// g9f: whether Hard/Expert shorten the rescuer-opponent move period (balance.json difficultyScope 'move_period').
  final bool scaleMovePeriod;
  final Map<String, dynamic> constants;
  final Map<String, List<HexLink>> links;

  /// Returns the visible moves of the adversary for today (OpponentMoved), if any.
  List<EngineEvent> step(
    MatchState state, {
    required double aiAdaptation,
    required double humanResponseRate,
  }) {
    if (state.role == 'rescuer') {
      return _stepRescuerOpponent(state, aiAdaptation: aiAdaptation);
    }
    return _stepRogueOpponent(state, humanResponseRate: humanResponseRate);
  }

  List<EngineEvent> _stepRescuerOpponent(MatchState state, {required double aiAdaptation}) {
    // Check pause days from delay_opponent hook
    final pauseDays = state.cooldowns['opponent_paused_days'] ?? 0;
    if (pauseDays > 0) {
      state.cooldowns['opponent_paused_days'] = pauseDays - 1;
      return const [];
    }

    // Determine period based on difficulty
    final periods = constants['opponentMovePeriodDays'] as List;
    int period;
    switch (scaleMovePeriod ? state.difficulty : 'normal') {
      case 'expert':
        period = periods[2] as int;
        break;
      case 'hard':
        period = periods[1] as int;
        break;
      default:
        period = periods[0] as int;
        break;
    }

    state.opponentTimer++;
    if (state.opponentTimer < period) return const [];
    state.opponentTimer = 0;

    final totalCompute = state.regions.values.fold<int>(0, (sum, r) => sum + r.compute);
    var P_c = 0.0;
    for (final r in state.regions.values) {
      P_c += (r.compute / totalCompute) * (r.aiPresence / 100.0);
    }

    final attTrigger = (constants['opponentStealthTriggerAttention'] as num).toDouble();
    final pcTrigger = (constants['opponentSpreadTriggerPc'] as num).toDouble();

    if (state.globalVars.attention >= attTrigger) {
      // Stealth move
      final stealthMove = (constants['opponentStealthMove'] as num).toDouble();
      state.globalVars.aiStealth += stealthMove * aiAdaptation;
      return const [OpponentMoved('stealth')];
    } else if (P_c < pcTrigger) {
      // Spread move: highest compute neighbor adjacent to a region with P > 20 that has lowest oversight
      final highPRegions = state.regions.values.where((r) => r.aiPresence > 20).toList();
      final candidateIds = <String>{};
      for (final hr in highPRegions) {
        final neighbors = links[hr.id] ?? const [];
        for (final n in neighbors) {
          candidateIds.add(n.targetId);
        }
      }

      if (candidateIds.isNotEmpty) {
        final candidates = candidateIds.map((id) => state.regions[id]!).toList();
        candidates.sort((a, b) {
          final cmpCompute = b.compute.compareTo(a.compute);
          if (cmpCompute != 0) return cmpCompute;
          return a.oversight.compareTo(b.oversight);
        });

        final target = candidates.first;
        final spreadMove = (constants['opponentSpreadMove'] as num).toDouble();
        target.aiPresence += spreadMove;
        return [OpponentMoved('spread', target.id)];
      } else {
        // Fallback to highest compute region
        final sorted = state.regions.values.toList()..sort((a, b) => b.compute.compareTo(a.compute));
        final spreadMove = (constants['opponentSpreadMove'] as num).toDouble();
        sorted.first.aiPresence += spreadMove;
        return [OpponentMoved('spread', sorted.first.id)];
      }
    } else {
      // Capability move
      final capMove = (constants['opponentCapabilityMove'] as num).toDouble();
      state.globalVars.aiCapability += capMove;
      return const [OpponentMoved('capability')];
    }
  }

  List<EngineEvent> _stepRogueOpponent(MatchState state, {required double humanResponseRate}) {
    final pauseDays = state.cooldowns['opponent_paused_days'] ?? 0;
    if (pauseDays > 0) {
      state.cooldowns['opponent_paused_days'] = pauseDays - 1;
      return const [];
    }

    final period = constants['humanCampaignPeriodDays'] as int;
    state.opponentTimer++;
    if (state.opponentTimer < period) return const [];
    state.opponentTimer = 0;

    final threshold = (constants['exposedPresenceThreshold'] as num).toDouble();
    final S = state.globalVars.aiStealth;

    final exposed = state.regions.values.where((r) {
      // wipe-traces / backup actions: campaigns do not reach a shielded region (campaign_shield multiplier 0)
      if (EffectApplier.getMulMultiplier(state, 'campaign_shield', regionId: r.id, tags: r.tags) == 0.0) return false;
      final effectiveP = r.aiPresence * (1.0 - S / 100.0);
      return effectiveP >= threshold;
    }).toList();

    if (exposed.isNotEmpty) {
      exposed.sort((a, b) {
        final expA = a.aiPresence * (1.0 - S / 100.0);
        final expB = b.aiPresence * (1.0 - S / 100.0);
        return expB.compareTo(expA);
      });

      final target = exposed.first;
      final cut = (constants['humanCampaignCut'] as num).toDouble();
      target.aiPresence -= cut * humanResponseRate * campaignMult;
      if (target.aiPresence < 0) target.aiPresence = 0;
      return [OpponentMoved('campaign', target.id)];
    }
    return const [];
  }
}

