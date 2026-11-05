/// Aggregated active lab feature effects applied to a match.
class LabEffects {
  LabEffects({
    this.startPointsAdd = 0,
    this.pointsPct = 0,
    this.bubbleChancePct = 0,
    this.bubbleValueAdd = 0,
    this.visibilityPctAdd = 0,
    this.abilityCostPct = 0,
    this.opponentSpeedPct = 0,
    Map<String, double>? startVarAdd,
    this.revealOnStart = 0,
    this.eventWarningDays = 0,
    this.secondChanceStrength = 0,
    this.advisorDurationSec = 0,
    this.rewardFilesAdd = 0,
    this.rewardResearchAdd = 0,
    this.progressRatePct = 0,
    this.stealthFloor = 0.0,
    this.trustFloor = 0.0,
    this.startPresenceAdd = 0,
    this.freeFirstAbility = false,
    this.actionCooldownPct = 0,
    this.freeIntelReports = 0,
    this.authorityStartAdd = 0,
    this.authorityFloor = 0,
  }) : startVarAdd = startVarAdd ?? {};

  final int startPointsAdd;
  final int pointsPct;
  final int bubbleChancePct;
  final int bubbleValueAdd;
  final int visibilityPctAdd;
  final int abilityCostPct;
  final int opponentSpeedPct;
  final Map<String, double> startVarAdd;
  final int revealOnStart;
  final int eventWarningDays;
  final int secondChanceStrength;
  final int advisorDurationSec;
  final int rewardFilesAdd;
  final int rewardResearchAdd;
  final int progressRatePct;
  final double stealthFloor;
  final double trustFloor;

  /// G11c lab options: extra start presence of the AI, the first ability free, shorter action cooldowns (negative =
  /// shorter, in percent), free intelligence reports per match, and the rescuer's authority start/floor (G11d consumes).
  final int startPresenceAdd;
  final bool freeFirstAbility;
  final int actionCooldownPct;
  final int freeIntelReports;
  final int authorityStartAdd;
  final int authorityFloor;

  /// The effects of the chosen lab options of data/lab_slots.json (one per slot) for [role].
  factory LabEffects.fromOptions(List<Map<String, dynamic>> options, String role) {
    final features = <Map<String, dynamic>>[
      for (final o in options)
        for (final eff in (o['effects'] as List).cast<Map<String, dynamic>>()) {'effect': eff},
    ];
    return LabEffects.fromFeatures(features, role);
  }

  factory LabEffects.fromFeatures(List<Map<String, dynamic>> features, String role) {
    var startPoints = 0;
    var ptsPct = 0;
    var bubbleChance = 0;
    var bubbleVal = 0;
    var visPct = 0;
    var abilityCost = 0;
    var oppSpeed = 0;
    final startVar = <String, double>{};
    var revealStart = 0;
    var eventWarn = 0;
    var secondChance = 0;
    var advisorSec = 0;
    var rewardFiles = 0;
    var rewardRes = 0;
    var progressRate = 0;
    var stealthFl = 0.0;
    var trustFl = 0.0;
    var startPresence = 0;
    var firstFree = false;
    var cooldownPct = 0;
    var intelReports = 0;
    var authStart = 0;
    var authFloor = 0;

    for (final feat in features) {
      final eff = feat['effect'] as Map<String, dynamic>;
      final targetRole = eff['role'] as String?;
      if (targetRole != null && targetRole != role) continue;

      final kind = eff['kind'] as String;
      final val = (eff['value'] as num).toDouble();

      switch (kind) {
        case 'start_points_add':
          startPoints += val.toInt();
          break;
        case 'points_pct':
          ptsPct += val.toInt();
          break;
        case 'bubble_chance_pct':
          bubbleChance += val.toInt();
          break;
        case 'bubble_value_add':
          bubbleVal += val.toInt();
          break;
        case 'visibility_pct_add':
          visPct += val.toInt();
          break;
        case 'ability_cost_pct':
          abilityCost += val.toInt();
          break;
        case 'opponent_speed_pct':
          oppSpeed += val.toInt();
          break;
        case 'start_var_add':
          final v = eff['var'] as String;
          startVar[v] = (startVar[v] ?? 0.0) + val;
          break;
        case 'reveal_on_start':
          revealStart += val.toInt();
          break;
        case 'event_warning_days':
          eventWarn += val.toInt();
          break;
        case 'second_chance_strength':
          secondChance += val.toInt();
          break;
        case 'advisor_duration_sec':
          advisorSec += val.toInt();
          break;
        case 'reward_files_add':
          rewardFiles += val.toInt();
          break;
        case 'reward_research_add':
          rewardRes += val.toInt();
          break;
        case 'progress_rate_pct':
          progressRate += val.toInt();
          break;
        case 'stealth_floor':
          if (val > stealthFl) stealthFl = val;
          break;
        case 'trust_floor':
          if (val > trustFl) trustFl = val;
          break;
        case 'start_presence_add':
          startPresence += val.toInt();
          break;
        case 'first_ability_free':
          firstFree = val > 0;
          break;
        case 'action_cooldown_pct':
          cooldownPct += val.toInt();
          break;
        case 'free_intel_report':
          intelReports += val.toInt();
          break;
        case 'authority_start_add':
          authStart += val.toInt();
          break;
        case 'authority_floor':
          if (val.toInt() > authFloor) authFloor = val.toInt();
          break;
      }
    }

    return LabEffects(
      startPointsAdd: startPoints,
      pointsPct: ptsPct,
      bubbleChancePct: bubbleChance,
      bubbleValueAdd: bubbleVal,
      visibilityPctAdd: visPct,
      abilityCostPct: abilityCost,
      opponentSpeedPct: oppSpeed,
      startVarAdd: startVar,
      revealOnStart: revealStart,
      eventWarningDays: eventWarn,
      secondChanceStrength: secondChance,
      advisorDurationSec: advisorSec,
      rewardFilesAdd: rewardFiles,
      rewardResearchAdd: rewardRes,
      progressRatePct: progressRate,
      stealthFloor: stealthFl,
      trustFloor: trustFl,
      startPresenceAdd: startPresence,
      freeFirstAbility: firstFree,
      actionCooldownPct: cooldownPct,
      freeIntelReports: intelReports,
      authorityStartAdd: authStart,
      authorityFloor: authFloor,
    );
  }

  Map<String, dynamic> toJson() => {
        'start_points_add': startPointsAdd,
        'points_pct': pointsPct,
        'bubble_chance_pct': bubbleChancePct,
        'bubble_value_add': bubbleValueAdd,
        'visibility_pct_add': visibilityPctAdd,
        'ability_cost_pct': abilityCostPct,
        'opponent_speed_pct': opponentSpeedPct,
        'start_var_add': startVarAdd,
        'reveal_on_start': revealOnStart,
        'event_warning_days': eventWarningDays,
        'second_chance_strength': secondChanceStrength,
        'advisor_duration_sec': advisorDurationSec,
        'reward_files_add': rewardFilesAdd,
        'reward_research_add': rewardResearchAdd,
        'progress_rate_pct': progressRatePct,
        'stealth_floor': stealthFloor,
        'trust_floor': trustFloor,
        'start_presence_add': startPresenceAdd,
        'first_ability_free': freeFirstAbility,
        'action_cooldown_pct': actionCooldownPct,
        'free_intel_report': freeIntelReports,
        'authority_start_add': authorityStartAdd,
        'authority_floor': authorityFloor,
      };

  factory LabEffects.fromJson(Map<String, dynamic> json) => LabEffects(
        startPointsAdd: json['start_points_add'] as int? ?? 0,
        pointsPct: json['points_pct'] as int? ?? 0,
        bubbleChancePct: json['bubble_chance_pct'] as int? ?? 0,
        bubbleValueAdd: json['bubble_value_add'] as int? ?? 0,
        visibilityPctAdd: json['visibility_pct_add'] as int? ?? 0,
        abilityCostPct: json['ability_cost_pct'] as int? ?? 0,
        opponentSpeedPct: json['opponent_speed_pct'] as int? ?? 0,
        startVarAdd: (json['start_var_add'] as Map<String, dynamic>?)
                ?.map((k, v) => MapEntry(k, (v as num).toDouble())) ??
            {},
        revealOnStart: json['reveal_on_start'] as int? ?? 0,
        eventWarningDays: json['event_warning_days'] as int? ?? 0,
        secondChanceStrength: json['second_chance_strength'] as int? ?? 0,
        advisorDurationSec: json['advisor_duration_sec'] as int? ?? 0,
        rewardFilesAdd: json['reward_files_add'] as int? ?? 0,
        rewardResearchAdd: json['reward_research_add'] as int? ?? 0,
        progressRatePct: json['progress_rate_pct'] as int? ?? 0,
        stealthFloor: (json['stealth_floor'] as num?)?.toDouble() ?? 0.0,
        trustFloor: (json['trust_floor'] as num?)?.toDouble() ?? 0.0,
        startPresenceAdd: json['start_presence_add'] as int? ?? 0,
        freeFirstAbility: json['first_ability_free'] as bool? ?? false,
        actionCooldownPct: json['action_cooldown_pct'] as int? ?? 0,
        freeIntelReports: json['free_intel_report'] as int? ?? 0,
        authorityStartAdd: json['authority_start_add'] as int? ?? 0,
        authorityFloor: json['authority_floor'] as int? ?? 0,
      );
}

