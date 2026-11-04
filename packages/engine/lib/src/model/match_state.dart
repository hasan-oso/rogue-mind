import '../rng.dart';
import 'active_effect.dart';
import 'bubble.dart';
import 'global_vars.dart';
import 'lab_effects.dart';
import 'region_state.dart';

/// Complete, serializable state of an in-progress match.
class MatchState {
  MatchState({
    required this.scenarioId,
    required this.difficulty,
    required this.role,
    required this.seed,
    required this.rng,
    required this.globalVars,
    required this.regions,
    required this.labEffects,
    this.day = 0,
    List<ActiveEffect>? activeEffects,
    List<Bubble>? bubbles,
    Set<String>? ownedAbilityIds,
    Map<String, double>? rates,
    Map<String, int>? cooldowns,
    Set<String>? firedEventIds,
    Set<String>? breachedRegionIds,
    this.pendingEvent,
    this.ended = false,
    this.endResult,
    this.endReason,
    this.lastEventDay = 0,
    this.adsUsedThisMatch = 0,
    this.secondChanceUsed = false,
    this.opponentTimer = 0,
  })  : activeEffects = activeEffects ?? [],
        bubbles = bubbles ?? [],
        ownedAbilityIds = ownedAbilityIds ?? {},
        rates = rates ?? {},
        cooldowns = cooldowns ?? {},
        firedEventIds = firedEventIds ?? {},
        breachedRegionIds = breachedRegionIds ?? {};

  final String scenarioId;
  final String difficulty;
  final String role;
  final int seed;
  final Rng rng;
  final GlobalVars globalVars;
  final Map<String, RegionState> regions;
  final LabEffects labEffects;

  int day;
  final List<ActiveEffect> activeEffects;
  final List<Bubble> bubbles;
  final Set<String> ownedAbilityIds;
  final Map<String, double> rates;
  final Map<String, int> cooldowns;
  final Set<String> firedEventIds;

  /// Regions where the AI has already got a foothold (a first-breach bubble was offered once for each, D75).
  final Set<String> breachedRegionIds;
  Map<String, dynamic>? pendingEvent;
  bool ended;
  String? endResult;
  String? endReason;

  bool get isFinished => ended;
  String? get endingId => endResult;
  Map<String, int> get actionCooldowns => cooldowns;
  int lastEventDay;
  int adsUsedThisMatch;
  bool secondChanceUsed;
  int opponentTimer;

  Map<String, dynamic> toJson() => {
        'scenario_id': scenarioId,
        'difficulty': difficulty,
        'role': role,
        'seed': seed,
        'rng': rng.toJson(),
        'global_vars': globalVars.toJson(),
        'regions': regions.map((k, v) => MapEntry(k, v.toJson())),
        'lab_effects': labEffects.toJson(),
        'day': day,
        'active_effects': activeEffects.map((e) => e.toJson()).toList(),
        'bubbles': bubbles.map((e) => e.toJson()).toList(),
        'owned_ability_ids': ownedAbilityIds.toList(),
        'rates': rates,
        'cooldowns': cooldowns,
        'fired_event_ids': firedEventIds.toList(),
        'breached_region_ids': breachedRegionIds.toList(),
        if (pendingEvent != null) 'pending_event': pendingEvent,
        'ended': ended,
        if (endResult != null) 'end_result': endResult,
        if (endReason != null) 'end_reason': endReason,
        'last_event_day': lastEventDay,
        'ads_used_this_match': adsUsedThisMatch,
        'second_chance_used': secondChanceUsed,
        'opponent_timer': opponentTimer,
      };

  factory MatchState.fromJson(Map<String, dynamic> json) => MatchState(
        scenarioId: json['scenario_id'] as String,
        difficulty: json['difficulty'] as String,
        role: json['role'] as String,
        seed: json['seed'] as int,
        rng: Rng.fromJson(json['rng'] as Map<String, dynamic>),
        globalVars: GlobalVars.fromJson(json['global_vars'] as Map<String, dynamic>),
        regions: (json['regions'] as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, RegionState.fromJson(v as Map<String, dynamic>)),
        ),
        labEffects: LabEffects.fromJson(json['lab_effects'] as Map<String, dynamic>),
        day: json['day'] as int,
        activeEffects: (json['active_effects'] as List)
            .map((e) => ActiveEffect.fromJson(e as Map<String, dynamic>))
            .toList(),
        bubbles: (json['bubbles'] as List)
            .map((e) => Bubble.fromJson(e as Map<String, dynamic>))
            .toList(),
        ownedAbilityIds: (json['owned_ability_ids'] as List).map((e) => e as String).toSet(),
        rates: (json['rates'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, (v as num).toDouble())),
        cooldowns: (json['cooldowns'] as Map<String, dynamic>)
            .map((k, v) => MapEntry(k, v as int)),
        firedEventIds: (json['fired_event_ids'] as List).map((e) => e as String).toSet(),
        breachedRegionIds: ((json['breached_region_ids'] as List?) ?? const []).map((e) => e as String).toSet(),
        pendingEvent: json['pending_event'] as Map<String, dynamic>?,
        ended: json['ended'] as bool,
        endResult: json['end_result'] as String?,
        endReason: json['end_reason'] as String?,
        lastEventDay: json['last_event_day'] as int? ?? 0,
        adsUsedThisMatch: json['ads_used_this_match'] as int? ?? 0,
        secondChanceUsed: json['second_chance_used'] as bool? ?? false,
        opponentTimer: json['opponent_timer'] as int? ?? 0,
      );
}

