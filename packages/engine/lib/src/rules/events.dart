import '../commands.dart';
import '../model/match_state.dart';
import 'effects.dart';

class EventSimulator {
  EventSimulator({
    required this.eventsJson,
    required this.milestonesJson,
    required this.tutorialStepsJson,
    required this.constants,
    required this.rules,
  });

  /// data/actions.json `rules`: decisionMinDay / decisionGapDays.
  final Map<String, dynamic> rules;

  /// A decision (an event with choices opens a window) is allowed from day `decisionMinDay` on and at most once every
  /// `decisionGapDays` days, never on a day that already had an event.
  bool decisionAllowed(MatchState state) {
    final minDay = (rules['decisionMinDay'] as num).toInt();
    final gap = (rules['decisionGapDays'] as num).toInt();
    return state.day >= minDay && state.day - state.lastDecisionDay >= gap && state.lastEventDay != state.day;
  }

  final List<dynamic> eventsJson;
  final List<dynamic> milestonesJson;
  final List<dynamic> tutorialStepsJson;
  final Map<String, dynamic> constants;

  /// Evaluates a condition like {"var": "loss_of_control", "op": ">=", "value": 50}.
  static bool checkCondition(MatchState state, Map<String, dynamic> cond) {
    final varName = cond['var'] as String;
    final op = cond['op'] as String;
    final targetVal = (cond['value'] as num).toDouble();
    final curVal = state.globalVars.getByName(varName);

    if (op == '>=') {
      return curVal >= targetVal;
    } else if (op == '<=') {
      return curVal <= targetVal;
    }
    return false;
  }

  /// Step: checks scripted events, milestones, tutorial steps, and at most one random event.
  List<EngineEvent> step(MatchState state) {
    final emitted = <EngineEvent>[];

    // 1. Scripted Events
    for (final ev in eventsJson) {
      final evMap = ev as Map<String, dynamic>;
      final id = evMap['id'] as String;
      if (state.firedEventIds.contains(id)) continue;

      final trig = evMap['trigger'] as Map<String, dynamic>;
      if (trig['type'] == 'scripted') {
        final day = trig['day'] as int;
        final hasChoices = (evMap['choices'] as List<dynamic>?)?.isNotEmpty ?? false;
        if (hasChoices) {
          // a scripted decision whose day is closed by the gate waits for the first day it allows (never dropped)
          if (state.day == day || state.deferredEventIds.contains(id)) {
            if (decisionAllowed(state)) {
              state.deferredEventIds.remove(id);
              emitted.addAll(_fireEvent(state, evMap));
            } else {
              state.deferredEventIds.add(id);
            }
          }
        } else if (state.day == day) {
          emitted.addAll(_fireEvent(state, evMap));
        }
      }
    }

    // 2. Milestones
    for (final ms in milestonesJson) {
      final msMap = ms as Map<String, dynamic>;
      final id = msMap['id'] as String;
      if (state.firedEventIds.contains(id)) continue;

      final when = msMap['when'] as Map<String, dynamic>;
      if (checkCondition(state, when)) {
        state.firedEventIds.add(id);
        final effects = msMap['effects'] as List<dynamic>? ?? const [];
        EffectApplier.applyAll(state, effects, source: 'milestone', sourceId: id);
        emitted.add(MilestoneReached(id));
      }
    }

    // 3. Tutorial Steps
    for (final tut in tutorialStepsJson) {
      final tutMap = tut as Map<String, dynamic>;
      final id = tutMap['id'] as String;
      if (state.firedEventIds.contains(id)) continue;

      final when = tutMap['when'] as Map<String, dynamic>;
      var match = false;
      if (when.containsKey('day')) {
        match = state.day == when['day'];
      } else if (when.containsKey('var')) {
        match = checkCondition(state, when);
      }

      if (match) {
        state.firedEventIds.add(id);
        emitted.add(TutorialStepFired(id));
      }
    }

    // 4. Random Event (D14: at most one per day)
    // Cooldown check on random events
    final starvationDays = constants['randomStarveDays'] as int;
    final isStarved = (state.day - state.lastEventDay) >= starvationDays;
    final baseChance = (constants['randomEventChance'] as num).toDouble();
    final starvedChance = (constants['randomEventChanceStarved'] as num).toDouble();
    final p = isStarved ? starvedChance : baseChance;

    // A15: never two events on the same day; a scripted event already used today's slot.
    final slotTaken = state.lastEventDay == state.day;
    if (!slotTaken && state.rng.nextDouble() < p) {
      final eligible = <Map<String, dynamic>>[];
      for (final ev in eventsJson) {
        final evMap = ev as Map<String, dynamic>;
        final id = evMap['id'] as String;
        final trig = evMap['trigger'] as Map<String, dynamic>;
        if (trig['type'] != 'random') continue;

        // A15: decision events (with choices) are shown once per match, whatever `once` says.
        final hasChoices = (evMap['choices'] as List<dynamic>?)?.isNotEmpty ?? false;
        final once = (trig['once'] as bool? ?? false) || hasChoices;
        if (once && state.firedEventIds.contains(id)) continue;
        if (hasChoices && !decisionAllowed(state)) continue;

        final cd = state.cooldowns['event_$id'] ?? 0;
        if (cd > 0) continue;

        final minDay = trig['minDay'] as int? ?? 0;
        final maxDay = trig['maxDay'] as int? ?? 9999;
        if (state.day < minDay || state.day > maxDay) continue;

        final conditions = trig['conditions'] as List<dynamic>? ?? const [];
        var allMet = true;
        for (final c in conditions) {
          if (!checkCondition(state, c as Map<String, dynamic>)) {
            allMet = false;
            break;
          }
        }
        if (!allMet) continue;

        eligible.add(evMap);
      }

      if (eligible.isNotEmpty) {
        final totalWeight = eligible.fold<double>(
          0.0,
          (sum, e) => sum + ((e['trigger']['weight'] as num?)?.toDouble() ?? 1.0),
        );
        var r = state.rng.nextDouble() * totalWeight;
        Map<String, dynamic>? selected;
        for (final ev in eligible) {
          final w = (ev['trigger']['weight'] as num?)?.toDouble() ?? 1.0;
          r -= w;
          if (r <= 0) {
            selected = ev;
            break;
          }
        }
        selected ??= eligible.last;

        emitted.addAll(_fireEvent(state, selected));
      }
    }

    // Tick event cooldowns
    for (final k in state.cooldowns.keys.toList()) {
      if (k.startsWith('event_')) {
        final cur = state.cooldowns[k]!;
        if (cur > 0) state.cooldowns[k] = cur - 1;
      }
    }

    return emitted;
  }

  List<EngineEvent> _fireEvent(MatchState state, Map<String, dynamic> evMap) {
    final emitted = <EngineEvent>[];
    final id = evMap['id'] as String;
    final kind = evMap['kind'] as String;
    final trig = evMap['trigger'] as Map<String, dynamic>;

    state.firedEventIds.add(id);
    state.lastEventDay = state.day;
    if ((evMap['choices'] as List<dynamic>?)?.isNotEmpty ?? false) state.lastDecisionDay = state.day;

    final cdDays = trig['cooldownDays'] as int? ?? 0;
    if (cdDays > 0) {
      state.cooldowns['event_$id'] = cdDays;
    }

    final choices = evMap['choices'] as List<dynamic>?;
    final hasChoices = choices != null && choices.isNotEmpty;

    final bool needsPause;
    if (kind == 'crisis' || kind == 'decision') {
      needsPause = true;
    } else if (kind == 'opportunity') {
      needsPause = hasChoices;
    } else {
      needsPause = false; // news
    }

    if (hasChoices) {
      state.pendingEvent = evMap;
    } else {
      final effects = evMap['effects'] as List<dynamic>? ?? const [];
      EffectApplier.applyAll(state, effects, source: 'event', sourceId: id);
    }

    emitted.add(EventFired(eventId: id, needsPause: needsPause));
    return emitted;
  }
}

