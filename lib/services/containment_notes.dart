import 'package:engine/engine.dart' show RegionState;

/// G11m: the two short lines of the "Containment" (AI role) and "AI" (rescuer) tabs - what speeds the containment up and what
/// slows it down - chosen by simple rules over the real state. Every threshold comes from data/free_play.json `worldTabs`.
enum SpeedUp { attentionHigh, manyBreaches, oversightHigh, measuresActive, nothing }

enum SlowDown { delayActive, stealthHigh, worldCalm, manyUnknown, oversightLow, nothing }

class ContainmentNotes {
  const ContainmentNotes(this.up, this.down, {this.delayDays = 0});
  final SpeedUp up;
  final SlowDown down;

  /// Days left of an active "delay the opponent" (only for [SlowDown.delayActive]).
  final int delayDays;
}

/// The AI's role: what drives the humans' countermeasures (engine rules/roles.dart `_stepRogue`: attention, global oversight
/// and the AI's stealth) and what holds them back (a delay ad, the AI's stealth, a calm world). The first matching rule wins.
ContainmentNotes rogueNotes({
  required double attention,
  required int breached,
  required double oversightGlobal,
  required double stealth,
  required int delayDays,
  required Map<String, dynamic> th,
}) {
  double n(String k) => (th[k] as num).toDouble();
  final up = attention >= n('attentionHigh')
      ? SpeedUp.attentionHigh
      : breached >= n('manyBreaches')
          ? SpeedUp.manyBreaches
          : oversightGlobal >= n('oversightHigh')
              ? SpeedUp.oversightHigh
              : SpeedUp.nothing;
  final down = delayDays > 0
      ? SlowDown.delayActive
      : stealth >= n('stealthHigh')
          ? SlowDown.stealthHigh
          : attention <= n('attentionLow')
              ? SlowDown.worldCalm
              : SlowDown.nothing;
  return ContainmentNotes(up, down, delayDays: delayDays);
}

/// The rescuer: containment progress grows with the response measures and global oversight and is cut by the AI's stealth
/// (engine rules/roles.dart); the unknown countries hide the AI. The first matching rule wins.
ContainmentNotes rescuerNotes({
  required double oversightGlobal,
  required double stealth,
  required double knownShare,
  required double measureRate,
  required int delayDays,
  required Map<String, dynamic> th,
}) {
  double n(String k) => (th[k] as num).toDouble();
  final up = oversightGlobal >= n('oversightHigh')
      ? SpeedUp.oversightHigh
      : measureRate > 0
          ? SpeedUp.measuresActive
          : SpeedUp.nothing;
  final down = delayDays > 0
      ? SlowDown.delayActive
      : stealth >= n('stealthHigh')
          ? SlowDown.stealthHigh
          : knownShare < n('knownShareLow')
              ? SlowDown.manyUnknown
              : oversightGlobal < n('oversightLow')
                  ? SlowDown.oversightLow
                  : SlowDown.nothing;
  return ContainmentNotes(up, down, delayDays: delayDays);
}

/// How a country takes part in the humans' containment of the AI.
enum Contribution { none, oversight, campaign }

/// Which countries work against the AI. The engine has no per-country "containment" number: the countermeasure progress is
/// global (attention x global oversight x the AI's stealth), and it is the countries that carry it out:
///  - [Contribution.campaign]: the human campaigns (rules/opponent.dart `_stepRogueOpponent`) cut the presence of the countries
///    whose presence the AI cannot hide, i.e. presence x (1 - stealth/100) >= `exposedPresenceThreshold` (data/balance.json);
///  - [Contribution.oversight]: a country whose own oversight is at or over `statusAlertOversight` (data/actions.json, the level
///    at which the game itself calls the country "alert" and starts closing links) feeds the global oversight.
/// A campaign target wins over a high-oversight country.
Contribution contributionOf(RegionState r, {required double stealth, required double exposedThreshold, required double alertOversight}) {
  if (r.aiPresence * (1.0 - stealth / 100.0) >= exposedThreshold) return Contribution.campaign;
  if (r.oversight >= alertOversight) return Contribution.oversight;
  return Contribution.none;
}
