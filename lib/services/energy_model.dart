/// Match energy (docs/G11_SPEC.md 5.3): 3 matches, +1 every 30 minutes, a refill by ad (at most 3 a day), and the first day
/// of a new player (24 hours from the first launch, by the device clock) is free. All numbers come from the `energy` block of
/// data/ads_config.json. Pure and clock-injectable: every method takes `now`.
class EnergyModel {
  EnergyModel({
    required this.max,
    required this.regenMinutes,
    required this.firstDayFree,
    required this.refillAdsPerDay,
    int? count,
    DateTime? stamp,
    this.firstRun,
    String refillDay = '',
    int refillCount = 0,
  })  : _count = count ?? max,
        _stamp = stamp,
        _refillDay = refillDay,
        _refillCount = refillCount;

  factory EnergyModel.fromConfig(Map<String, dynamic> cfg, {Map<String, dynamic>? saved}) => EnergyModel(
        max: (cfg['max'] as num).toInt(),
        regenMinutes: (cfg['regenMinutes'] as num).toInt(),
        firstDayFree: cfg['firstDayFree'] == true,
        refillAdsPerDay: (cfg['refillAdsPerDay'] as num).toInt(),
        count: (saved?['count'] as num?)?.toInt(),
        stamp: saved?['stamp'] == null ? null : DateTime.fromMillisecondsSinceEpoch((saved!['stamp'] as num).toInt()),
        firstRun: saved?['firstRun'] == null ? null : DateTime.fromMillisecondsSinceEpoch((saved!['firstRun'] as num).toInt()),
        refillDay: (saved?['refillDay'] as String?) ?? '',
        refillCount: (saved?['refillCount'] as num?)?.toInt() ?? 0,
      );

  final int max;
  final int regenMinutes;
  final bool firstDayFree;
  final int refillAdsPerDay;

  /// When the player first launched the game (starts the free first day); set once.
  DateTime? firstRun;

  int _count;
  DateTime? _stamp; // the moment the next point is counted from (null while full)
  String _refillDay;
  int _refillCount;

  static String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  /// Remembers the first launch (once).
  void markFirstRun(DateTime now) => firstRun ??= now;

  /// The first 24 hours of a new player cost no energy.
  bool isFirstDay(DateTime now) => firstDayFree && firstRun != null && now.difference(firstRun!) < const Duration(hours: 24);

  /// Energy points now (regeneration since the last change is counted).
  int current(DateTime now) {
    if (_count >= max) {
      _count = max;
      _stamp = null;
      return _count;
    }
    final s = _stamp ??= now;
    final gained = now.difference(s).inMinutes ~/ regenMinutes;
    if (gained > 0) {
      _count = (_count + gained).clamp(0, max);
      _stamp = _count >= max ? null : s.add(Duration(minutes: gained * regenMinutes));
    }
    return _count;
  }

  /// A match may start: the free first day, or at least one point.
  bool canStart(DateTime now) => isFirstDay(now) || current(now) > 0;

  /// Pays for one match; false (and nothing changes) when there is no energy. Free on the first day.
  bool consume(DateTime now) {
    if (isFirstDay(now)) return true;
    if (current(now) <= 0) return false;
    if (_count >= max) _stamp = now;
    _count--;
    return true;
  }

  /// Time until the next point (null when full).
  Duration? untilNext(DateTime now) {
    if (current(now) >= max) return null;
    final left = Duration(minutes: regenMinutes) - now.difference(_stamp ?? now);
    return left.isNegative ? Duration.zero : left;
  }

  /// Refills used today.
  int refillsToday(DateTime now) => _refillDay == _dayKey(now) ? _refillCount : 0;

  /// A refill by ad is allowed: not full, not the free first day, and under the daily limit.
  bool canRefill(DateTime now) => !isFirstDay(now) && current(now) < max && refillsToday(now) < refillAdsPerDay;

  /// Fills the energy (after a completed ad); counts against the daily limit.
  bool refillFull(DateTime now) {
    if (!canRefill(now)) return false;
    final key = _dayKey(now);
    if (_refillDay != key) {
      _refillDay = key;
      _refillCount = 0;
    }
    _refillCount++;
    _count = max;
    _stamp = null;
    return true;
  }

  Map<String, dynamic> toJson() => {
        'count': _count,
        if (_stamp != null) 'stamp': _stamp!.millisecondsSinceEpoch,
        if (firstRun != null) 'firstRun': firstRun!.millisecondsSinceEpoch,
        'refillDay': _refillDay,
        'refillCount': _refillCount,
      };
}
