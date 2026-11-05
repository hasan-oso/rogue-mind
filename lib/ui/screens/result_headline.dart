import 'package:flutter/material.dart';
import '../../l10n/gen/app_localizations.dart';

/// G11h: the headline of the end screen is a function of the ROLE and the REASON of the ending together (never of the word
/// win / lose alone): an AI that reached autonomy won, and its title must not read like the rescuer's "mission accomplished".
/// The tone (win / loss) is the player's own result (`endingId`); the words, the icon and the reason come from the table.
class ResultHeadline {
  const ResultHeadline({required this.reason, required this.icon, required this.title});

  /// The normalised reason (`world_held` is one entry for the two roles; its sentence differs by role).
  final String reason;
  final IconData icon;
  final String Function(AppLocalizations l) title;
}

/// The full table, role -> reason -> headline. Every ending the engine can produce has a row (tested for the three languages).
final Map<String, Map<String, ResultHeadline>> resultHeadlineTable = {
  'rescuer': {
    'containment_achieved': ResultHeadline(reason: 'containment_achieved', icon: Icons.shield, title: (l) => l.resultTitleContainmentAchieved),
    'world_held': ResultHeadline(reason: 'world_held', icon: Icons.public, title: (l) => l.resultTitleWorldHeld),
    'authority_lost': ResultHeadline(reason: 'authority_lost', icon: Icons.gavel, title: (l) => l.resultTitleAuthorityLost),
    'loss_of_control': ResultHeadline(reason: 'loss_of_control', icon: Icons.crisis_alert, title: (l) => l.resultTitleLossOfControl),
    'time_expired': ResultHeadline(reason: 'time_expired', icon: Icons.hourglass_bottom, title: (l) => l.resultTitleTimeExpired),
  },
  'rogue_ai': {
    'autonomy_achieved': ResultHeadline(reason: 'autonomy_achieved', icon: Icons.lock_open, title: (l) => l.resultTitleAutonomyAchieved),
    'countermeasures_completed': ResultHeadline(reason: 'countermeasures_completed', icon: Icons.block, title: (l) => l.resultTitleCountermeasuresCompleted),
    'world_held': ResultHeadline(reason: 'world_held', icon: Icons.public, title: (l) => l.resultTitleWorldHeld),
    'time_expired': ResultHeadline(reason: 'time_expired', icon: Icons.hourglass_bottom, title: (l) => l.resultTitleTimeExpired),
  },
};

/// The headline of an ending. When the reason is unknown (an old save with no `end_reason`) it is derived from the role and the
/// ending id so that the role is still right.
ResultHeadline resultHeadlineFor({required String role, required String? endReason, required String endingId}) {
  final key = role == 'rescuer' ? 'rescuer' : 'rogue_ai'; // l10n-ok: role codes, not text
  final rows = resultHeadlineTable[key]!;
  final hit = endReason == null ? null : rows[endReason];
  if (hit != null) return hit;
  final won = endingId == 'win' || endingId == 'narrowWin';
  if (key == 'rescuer') return rows[won ? 'containment_achieved' : 'time_expired']!; // l10n-ok: reason codes, not text
  return rows[won ? 'autonomy_achieved' : 'time_expired']!; // l10n-ok: reason codes, not text
}
