import '../model/region_state.dart';

/// The special rule of the AI type of a match (data/ai_types.json, docs/G11_SPEC.md 1.4). One instance per match; it
/// only answers questions ("how much faster does the AI grow here?") and keeps no state of its own. A match without a
/// type (the six scenarios) uses [AiTypeRules.none] and every answer is neutral.
class AiTypeRules {
  const AiTypeRules._(this.id, this._p, [this._role, this._difficulty = 'normal']);

  /// No type: all multipliers 1, no caps, no periodic rules.
  static const AiTypeRules none = AiTypeRules._(null, {});

  /// Rules of [typeId] from the decoded data/ai_types.json; [none] when [typeId] is null. An unknown id is an error.
  factory AiTypeRules.fromData(Map<String, dynamic>? aiTypes, String? typeId, {String? role, String difficulty = 'normal'}) {
    if (typeId == null) return none;
    final list = (aiTypes?['types'] as List?)?.cast<Map<String, dynamic>>() ?? const [];
    final t = list.cast<Map<String, dynamic>?>().firstWhere((x) => x?['id'] == typeId, orElse: () => null);
    if (t == null) throw StateError('data/ai_types.json has no type "$typeId"');
    return AiTypeRules._(typeId, (t['params'] as Map).cast<String, dynamic>(), role, difficulty);
  }

  final String? id;
  final Map<String, dynamic> _p;
  final String? _role;
  final String _difficulty;

  double _d(String k) {
    final v = _p[k];
    if (v == null) throw StateError('ai_types.json type $id: parameter "$k" is missing');
    return (v as num).toDouble();
  }

  bool get isNone => id == null;

  /// G13: a type whose rule refuses the end-of-match second chance ("people do not forgive being deceived twice").
  bool get noSecondChance => _p['noSecondChance'] == true;

  /// Chat, "persuasion": the AI grows faster where people trust it and slower where they do not.
  double growthMult(RegionState r) {
    if (id != 'chat') return 1.0;
    if (r.trust >= _d('trustHigh')) return _d('growthHigh');
    if (r.trust < _d('trustLow')) return _d('growthLow');
    return 1.0;
  }

  /// Spread through one link: military and research spread slower overall; the network type is faster over sea cables
  /// and slower over land fibre.
  double linkMult({required bool sea}) {
    final base = switch (id) {
      'military' || 'research' => _d('spreadMult'),
      'network' => sea ? _d('cableSpeedMult') : _d('fibreSpeedMult'),
      _ => 1.0,
    };
    // G11g: the optional `rescuerSpreadMult` of any type sets how fast the AI of the type spreads when the player is the rescuer
    // (the type's slowness is an advantage for the rescuer, so it is calibrated apart from the AI role)
    // G11o: `rescuerNormalMult` (default 1) is the per-type knob of the Normal level only, set on the beginner
    // G11p: `rescuerHardMult` / `rescuerExpertMult` (default 1) are the same per-type knobs of the two harder levels: the isolation of a known
    // infected country is a strong answer, so each level is set on the good player (bot_smart) alone
    final level = switch (_difficulty) { 'normal' => 'rescuerNormalMult', 'hard' => 'rescuerHardMult', 'expert' => 'rescuerExpertMult', _ => '' };
    final side = _role == 'rescuer' ? ((_p['rescuerSpreadMult'] as num?)?.toDouble() ?? 1.0) * ((_p[level] as num?)?.toDouble() ?? 1.0) : 1.0;
    return base * side;
  }

  /// Swarm, "distribution": the presence in any region never exceeds this (null: no cap).
  double? get presenceCap => id == 'swarm' ? _d('presenceCap') : null;

  /// Finance: the AI is more visible in financial centres (its spread there counts double towards attention).
  double detectionRegionMult(RegionState r) =>
      id == 'finance' && r.tags.contains('financial_center') ? _d('financialVisibilityMult') : 1.0;

  /// Military: detected sooner (attention grows faster). Network: cables are harder to see.
  double get detectionMult {
    switch (id) {
      case 'military':
        return _d('detectionMult');
      case 'network':
        return _d('cableDetectionMult');
      default:
        return 1.0;
    }
  }

  /// Military, "shield": a human campaign cuts only this share of what it would cut.
  double get campaignMult => id == 'military' ? _d('campaignMult') : 1.0;

  /// Research: the AI gains autonomy faster. G11g: any type may carry an `autonomyMult` of its own (the calibration knob that
  /// sets the overall pace of a type); without one it is neutral.
  /// G11n/G11o: the optional per-type knobs of one level (`normalMult`, `hardMult`, `expertMult`, default 1.0): the AI's autonomy pace is multiplied by
  /// the one of the match's difficulty, so one type that is too hard (or too easy) on Hard / Expert can be set right alone.
  double difficultyMult(String difficulty) => switch (difficulty) {
        'normal' => (_p['normalMult'] as num?)?.toDouble() ?? 1.0,
        'hard' => (_p['hardMult'] as num?)?.toDouble() ?? 1.0,
        'expert' => (_p['expertMult'] as num?)?.toDouble() ?? 1.0,
        _ => 1.0,
      };

  double get autonomyMult => id == 'research' ? _d('autonomyMult') : ((_p['autonomyMult'] as num?)?.toDouble() ?? 1.0);

  /// Research, "learning": every N days the cheapest available ability is granted free (null: no such rule).
  int? get freeUpgradePeriodDays => id == 'research' ? _d('freeUpgradePeriodDays').round() : null;

  /// Finance, "liquidity": once every N days one ability costs only [liquidityDiscount] of its price (null: no rule).
  int? get liquidityPeriodDays => id == 'finance' ? _d('liquidityPeriodDays').round() : null;
  double get liquidityDiscount => _d('liquidityDiscount');

  /// Swarm: how many extra distant start regions are added, and how far (degrees) they must be from each other.
  int get extraStartRegions => id == 'swarm' ? _d('extraStartRegions').round() : 0;
  double get minStartDistanceDeg => _d('minStartDistanceDeg');

  /// Network: how much of a satellite jamming still bites (0.5 = half). Neutral 1.0 for every other type.
  double get satelliteJamFactor => id == 'network' ? _d('satelliteJamFactor') : 1.0;
}
