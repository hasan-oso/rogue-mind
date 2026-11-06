import 'dart:math' as math;

import '../model/match_state.dart';
import '../model/team_state.dart';

/// G12a: the tutorial hook. A lesson ("Learn") is a short real match whose important moments must fall on the days the lesson
/// talks about, whatever the balance numbers are: instead of hoping the simulation lands there, a [TutorialScript] FORCES the facts
/// the lesson needs. It is additive and inert: an [Engine] without a script behaves exactly as before, and a script never changes a
/// balance rule or a data file; every number it uses comes from the data the engine already holds (bubble value, breach threshold,
/// ability and isolation prices).
///
/// What a script can do:
///  * [TutorialScript.startFacts] and [TutorialScript.beats]: facts applied at the start / at the end of a given day;
///  * [TutorialScript.strikeHitDay]: the only big strike of the match lands that day (announced `warnDays` earlier by the
///    ordinary strike simulator), or no strike at all when it is null;
///  * the ease: random decision events are off, a team mission is at most a few days, the adversary's progress stays under a cap, the
///    rescuer's authority over a floor, and the player's own progress rises to 100 on [TutorialScript.finalDay] - a real, eased win;
///  * [Engine.inject]: the same facts, applied at once when the lesson reaches a step.
sealed class TutorialFact {
  const TutorialFact();
}

/// Raises the points to at least [minimum] (internal points).
class TutorialPoints extends TutorialFact {
  const TutorialPoints(this.minimum);
  final double minimum;
}

/// Raises the points to at least the price of [abilityId] now (the engine's own price: category, difficulty, lab, escalation).
class TutorialAffordAbility extends TutorialFact {
  const TutorialAffordAbility(this.abilityId);
  final String abilityId;
}

/// Raises the points to at least the payment of switching on [channel] for the whole [continent] now.
class TutorialAffordIsolation extends TutorialFact {
  const TutorialAffordIsolation(this.continent, this.channel);
  final String continent;
  final String channel;
}

/// Spawns a bubble over [regionId] (null: the AI's base). [value] null: the first-breach bubble value of data/actions.json.
class TutorialBubble extends TutorialFact {
  const TutorialBubble({this.id = 'tutorial_bubble', this.regionId, this.value});
  final String id;
  final String? regionId;
  final int? value;
}

/// Raises the AI's presence in [regionId] (null: its base) to at least [minimum]; null: the level of a clearly infected country
/// (twice the larger of the breach threshold and the isolation "justified" presence). A country made infected this way is counted
/// as breached silently: no first-breach news or bubble follows.
class TutorialPresence extends TutorialFact {
  const TutorialPresence({this.regionId, this.minimum});
  final String? regionId;
  final double? minimum;
}

/// Makes [regionId] known to the rescuer (as if a team had investigated it).
class TutorialReveal extends TutorialFact {
  const TutorialReveal(this.regionId);
  final String regionId;
}

/// Facts applied at the end of simulated day [day] (after the day's own rules, before the ending is judged).
class TutorialBeat {
  const TutorialBeat(this.day, this.facts);
  final int day;
  final List<TutorialFact> facts;
}

class TutorialScript {
  const TutorialScript({
    required this.finalDay,
    this.dayDurationSec = 0.3,
    this.startFacts = const [],
    this.beats = const [],
    this.strikeHitDay,
    this.strikeId,
    this.maxTeamTravelDays,
    this.maxInvestigateDays,
    this.suppressEvents = true,
    this.opponentCap = 15.0,
    this.authorityFloor = 60.0,
  });

  /// The day the eased win lands (the match is "N days" long for the player).
  final int finalDay;

  /// Seconds one day lasts at speed x1 in the lesson: a controlled pace (the balance value is for real matches).
  final double dayDurationSec;

  final List<TutorialFact> startFacts;
  final List<TutorialBeat> beats;

  /// The day of the one strike (null: no strike), and which one (null: the gentlest of the role's strikes in data/free_strikes.json).
  final int? strikeHitDay;
  final String? strikeId;

  /// A team mission never takes more than this many days of travel / of investigation (null: the rules' own days).
  final int? maxTeamTravelDays;
  final int? maxInvestigateDays;

  /// No random or scripted decision event fires (a decision window would stop the lesson).
  final bool suppressEvents;

  /// The adversary's progress (loss of control / countermeasures) never exceeds this.
  final double opponentCap;

  /// The rescuer's authority never falls under this.
  final double authorityFloor;
}

/// What the engine does with a [TutorialScript]; kept apart so engine.dart only calls three small methods.
class TutorialRunner {
  TutorialRunner(this.script);
  final TutorialScript script;

  /// Applies the facts of [day] and the ease of the day to [state]. [apply] applies one fact.
  void day(MatchState state, void Function(TutorialFact) apply) {
    for (final b in script.beats) {
      if (b.day == state.day) b.facts.forEach(apply);
    }
    clampTeams(state);
    final g = state.globalVars;
    if (state.role == 'rescuer') {
      g.containmentProgress = math.max(g.containmentProgress, _ramp(state.day));
      g.lossOfControl = math.min(g.lossOfControl, script.opponentCap);
      g.authority = math.max(g.authority, script.authorityFloor);
    } else {
      g.autonomyProgress = math.max(g.autonomyProgress, _ramp(state.day));
      g.countermeasureProgress = math.min(g.countermeasureProgress, script.opponentCap);
    }
  }

  double _ramp(int day) => day >= script.finalDay ? 100.0 : 100.0 * day / script.finalDay;

  /// A mission of a team is at most the script's days (after a command and at the end of every day).
  void clampTeams(MatchState state) {
    for (final t in state.teams) {
      if (t.isIdle) continue;
      final cap = t.phase == TeamState.travel ? script.maxTeamTravelDays : script.maxInvestigateDays;
      if (cap != null && t.daysLeft > cap) t.daysLeft = cap;
    }
  }
}
