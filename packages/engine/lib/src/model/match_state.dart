import '../rng.dart';
import 'active_effect.dart';
import 'bubble.dart';
import 'global_vars.dart';
import 'lab_effects.dart';
import 'region_state.dart';
import 'team_state.dart';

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
    List<String>? startRegionIds,
    Set<String>? deferredEventIds,
    this.baseRegionId,
    this.aiTypeId,
    Map<String, Set<String>>? isolations,
    Map<String, Map<String, int>>? isolationSince,
    Map<String, int>? sourceAge,
    List<TeamState>? teams,
    this.authorityLossKind,
    this.authorityLossRegion,
    this.authorityLossDay = -1,
    this.investigations = 0,
    Set<int>? unlockedSpeeds,
    this.lastDecisionDay = -1000,
    this.pendingEvent,
    this.ended = false,
    this.endResult,
    this.endReason,
    this.discoveryDone = false,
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
        breachedRegionIds = breachedRegionIds ?? {},
        startRegionIds = startRegionIds ?? [],
        deferredEventIds = deferredEventIds ?? {},
        isolations = isolations ?? {},
        isolationSince = isolationSince ?? {},
        sourceAge = sourceAge ?? {},
        teams = teams ?? [],
        unlockedSpeeds = unlockedSpeeds ?? {1};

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

  /// The discovery of the AI (the adversary started to move) already gave its bubble (G11i).
  bool discoveryDone = false;

  /// Regions where the AI has already got a foothold (a first-breach bubble was offered once for each, D75).
  final Set<String> breachedRegionIds;

  /// Where the AI began, in the order the scenario assigned it (the first is the main one): shown at the start of the match.
  final List<String> startRegionIds;

  /// Scripted decisions whose day passed while the decision gate was closed (they fire at the first allowed day).
  final Set<String> deferredEventIds;

  /// Rescuer: the base the player chose at day 0 (null until chosen). AI role (free play): the start country.
  String? baseRegionId;

  /// The AI type of this match (data/ai_types.json); null in the six scenarios.
  final String? aiTypeId;

  /// Rescuer (G11d): the channels that are cut per country - 'fibre', 'cable' or 'sat' (jammed) - until the player
  /// takes them back.
  final Map<String, Set<String>> isolations;

  /// G11o: the day each isolation was switched on (region -> channel -> day): it works from the second day after and cannot be
  /// cancelled before `isolationMinDays` days have passed.
  final Map<String, Map<String, int>> isolationSince;

  /// G11o: for each region the number of days in a row its AI presence has been at or above the crossing threshold; the AI
  /// crosses a link only from a source that has held that long (fibre 3 days, cables 5).
  final Map<String, int> sourceAge;

  /// The rescuer's response teams.
  final List<TeamState> teams;

  /// Why authority last dropped: panic_attention / panic_spread / panic_isolation / rebellion (+ the country and the day).
  String? authorityLossKind;
  String? authorityLossRegion;
  int authorityLossDay;

  /// Speeds the player may use in this match: x1 is free, x2 and x4 are unlocked by an ad each (x4 only after x2) and
  /// fall with the match (docs/G11_SPEC.md 3.1).
  final Set<int> unlockedSpeeds;

  /// Countries a team has finished investigating (the enemy type is revealed after a few, G11d).
  int investigations;

  /// Day of the last decision window (event with choices): decisions keep a minimum gap (D75/G10).
  int lastDecisionDay;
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
        'discovery_done': discoveryDone,
        'owned_ability_ids': ownedAbilityIds.toList(),
        'rates': rates,
        'cooldowns': cooldowns,
        'fired_event_ids': firedEventIds.toList(),
        'breached_region_ids': breachedRegionIds.toList(),
        'start_region_ids': startRegionIds,
        'deferred_event_ids': deferredEventIds.toList(),
        if (baseRegionId != null) 'base_region_id': baseRegionId,
        if (aiTypeId != null) 'ai_type_id': aiTypeId,
        'isolations': isolations.map((k, v) => MapEntry(k, v.toList())),
        'isolation_since': isolationSince.map((k, v) => MapEntry(k, Map<String, int>.of(v))),
        'source_age': Map<String, int>.of(sourceAge),
        'teams': teams.map((t) => t.toJson()).toList(),
        if (authorityLossKind != null) 'authority_loss_kind': authorityLossKind,
        if (authorityLossRegion != null) 'authority_loss_region': authorityLossRegion,
        'authority_loss_day': authorityLossDay,
        'investigations': investigations,
        'unlocked_speeds': unlockedSpeeds.toList(),
        'last_decision_day': lastDecisionDay,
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
        startRegionIds: ((json['start_region_ids'] as List?) ?? const []).map((e) => e as String).toList(),
        deferredEventIds: ((json['deferred_event_ids'] as List?) ?? const []).map((e) => e as String).toSet(),
        baseRegionId: json['base_region_id'] as String?,
        aiTypeId: json['ai_type_id'] as String?,
        isolations: ((json['isolations'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as List).cast<String>().toSet())),
        isolationSince: ((json['isolation_since'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as Map).map((c, d) => MapEntry(c as String, (d as num).toInt())))),
        sourceAge: ((json['source_age'] as Map?) ?? const {}).map((k, v) => MapEntry(k as String, (v as num).toInt())),
        teams: ((json['teams'] as List?) ?? const []).map((t) => TeamState.fromJson(t as Map<String, dynamic>)).toList(),
        authorityLossKind: json['authority_loss_kind'] as String?,
        authorityLossRegion: json['authority_loss_region'] as String?,
        authorityLossDay: json['authority_loss_day'] as int? ?? -1,
        investigations: json['investigations'] as int? ?? 0,
        unlockedSpeeds: ((json['unlocked_speeds'] as List?) ?? const [1]).map((e) => (e as num).toInt()).toSet(),
        lastDecisionDay: json['last_decision_day'] as int? ?? -1000,
        pendingEvent: json['pending_event'] as Map<String, dynamic>?,
        ended: json['ended'] as bool,
        endResult: json['end_result'] as String?,
        endReason: json['end_reason'] as String?,
        lastEventDay: json['last_event_day'] as int? ?? 0,
        adsUsedThisMatch: json['ads_used_this_match'] as int? ?? 0,
        secondChanceUsed: json['second_chance_used'] as bool? ?? false,
        opponentTimer: json['opponent_timer'] as int? ?? 0,
        discoveryDone: json['discovery_done'] as bool? ?? false,
      );
}

