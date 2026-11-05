import '../commands.dart';
import '../model/match_state.dart';

class EndingEvaluator {
  EndingEvaluator(this.constants, {this.freeRuleset = false});
  final Map<String, dynamic> constants;

  /// Free play (D91): 240 days without a decision mean the world held: the rescuer wins (a smaller win) and the AI loses.
  final bool freeRuleset;

  /// Evaluates end conditions for [state]. Returns [MatchEnded] event if game ended, or null.
  MatchEnded? evaluate(MatchState state, {required int durationDays}) {
    if (state.ended) return null;

    final narrowWinLocMin = (constants['narrowWinLocMin'] as num).toDouble();
    final narrowWinDayMin = constants['narrowWinDayMin'] as int;
    final narrowWinCmMin = (constants['narrowWinCmMin'] as num).toDouble();
    final narrowLoseProgressMin = (constants['narrowLoseProgressMin'] as num).toDouble();

    if (state.role == 'rescuer') {
      final cont = state.globalVars.containmentProgress;
      final loc = state.globalVars.lossOfControl;

      // Win condition
      if (cont >= 100.0) {
        state.ended = true;
        final isNarrow = loc >= narrowWinLocMin || state.day >= narrowWinDayMin;
        final result = isNarrow ? 'narrowWin' : 'win';
        state.endResult = result;
        state.endReason = 'containment_achieved';
        return MatchEnded(result: result, endingKey: result);
      }

      // Lose condition
      if (freeRuleset && state.globalVars.authority <= 0.0) {
        state.ended = true;
        final isNarrow = cont >= narrowLoseProgressMin;
        final result = isNarrow ? 'narrowLose' : 'lose';
        state.endResult = result;
        state.endReason = 'authority_lost';
        return MatchEnded(result: result, endingKey: result);
      }
      if (freeRuleset && loc < 80.0 && state.day >= durationDays) {
        state.ended = true;
        state.endResult = 'narrowWin';
        state.endReason = 'world_held';
        return const MatchEnded(result: 'narrowWin', endingKey: 'narrowWin');
      }
      if (loc >= 80.0 || state.day >= durationDays) {
        state.ended = true;
        final isNarrow = cont >= narrowLoseProgressMin;
        final result = isNarrow ? 'narrowLose' : 'lose';
        state.endResult = result;
        state.endReason = loc >= 80.0 ? 'loss_of_control' : 'time_expired';
        return MatchEnded(result: result, endingKey: result);
      }
    } else {
      // Rogue AI role
      final aut = state.globalVars.autonomyProgress;
      final cm = state.globalVars.countermeasureProgress;

      // Win condition
      if (aut >= 100.0) {
        state.ended = true;
        final isNarrow = cm >= narrowWinCmMin;
        final result = isNarrow ? 'narrowWin' : 'win';
        state.endResult = result;
        state.endReason = 'autonomy_achieved';
        return MatchEnded(result: result, endingKey: result);
      }

      // Lose condition
      if (cm >= 100.0 || state.day >= durationDays) {
        state.ended = true;
        final isNarrow = aut >= narrowLoseProgressMin;
        final result = isNarrow ? 'narrowLose' : 'lose';
        state.endResult = result;
        state.endReason = cm >= 100.0 ? 'countermeasures_completed' : (freeRuleset ? 'world_held' : 'time_expired');
        return MatchEnded(result: result, endingKey: result);
      }
    }

    return null;
  }
}

