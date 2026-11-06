/// Why an in-match rewarded button cannot be used right now.
enum MatchAdBlock {
  /// The hook is switched off in data/ads_config.json.
  disabled,

  /// Before the hook's minimum day (`minDay`, or the scenario's `adHooksStartDay` when null).
  tooEarly,

  /// `caps.rewardedPerMatch` reached.
  matchCap,

  /// `caps.rewardedPerDay` reached.
  dayCap,

  /// The hook's own `maxPerMatch` reached.
  hookCap,

  /// `oncePerMatch` hook already used.
  onceOnly,

  /// The hook's own `cooldownSec` is still running.
  hookCooldown,

  /// `caps.globalCooldownSec` since the last ad is still running.
  globalCooldown,

  /// Another ad is being shown / loaded (`caps.oneAtATime`).
  busy,

  /// The ad service has nothing to show (no ad loaded, consent refused, ...).
  adUnavailable,
}

/// Pure-Dart pacing of the in-match rewarded buttons, straight from data/ads_config.json (no constants in code):
/// per-match and per-day caps, a global cooldown between ads, a cooldown / maximum per hook, minimum day, once-per-match
/// hooks, one ad at a time. The clock is injectable. Rewards are granted by the caller only after a completed
/// watch; [recordShown] / [recordEarned] keep the counters (a failed or dismissed ad consumes nothing but the pause).
class MatchAdGate {
  MatchAdGate({
    required Map<String, dynamic> adsConfig,
    required this.adHooksStartDay,
    DateTime Function()? now,
    int Function()? rewardedToday,
  })  : _caps = (adsConfig['caps'] as Map).cast<String, dynamic>(),
        _rewarded = (adsConfig['rewarded'] as Map).cast<String, dynamic>(),
        _endOfMatch = ((adsConfig['endOfMatch'] as Map?) ?? const {}).cast<String, dynamic>(),
        _now = now ?? DateTime.now,
        _rewardedToday = rewardedToday ?? (() => 0);

  final int adHooksStartDay;
  final Map<String, dynamic> _caps;
  final Map<String, dynamic> _rewarded;
  final Map<String, dynamic> _endOfMatch;
  final DateTime Function() _now;
  final int Function() _rewardedToday;

  int _usedThisMatch = 0;
  final Map<String, int> _perHook = {};
  final Map<String, DateTime> _lastEarned = {};
  DateTime? _lastShownEnd;

  /// Rewarded hooks (the ones counted against the per-match cap).
  int get usedThisMatch => _usedThisMatch;

  static const _endOfMatchKeys = {'double_reward': 'doubleReward', 'second_chance': 'secondChance'};

  /// True for the two end-of-match hooks (`double_reward`, `second_chance`): paced by `oncePerMatch` / `minDay` only.
  bool isEndOfMatch(String hookId) => _endOfMatchKeys.containsKey(hookId);

  Map<String, dynamic>? configFor(String hookId) {
    final key = _endOfMatchKeys[hookId];
    final raw = key != null ? _endOfMatch[key] : _rewarded[hookId];
    return raw is Map ? raw.cast<String, dynamic>() : null;
  }

  /// null = the button may start an ad now.
  MatchAdBlock? blockFor(String hookId, {required int day, bool busy = false, bool adAvailable = true}) {
    final cfg = configFor(hookId);
    if (cfg == null || cfg['enabled'] != true) return MatchAdBlock.disabled;

    if (day < minDayFor(hookId)) return MatchAdBlock.tooEarly;

    if (cfg['oncePerMatch'] == true && (_perHook[hookId] ?? 0) >= 1) return MatchAdBlock.onceOnly;

    if (!isEndOfMatch(hookId)) {
      if (_usedThisMatch >= (_caps['rewardedPerMatch'] as num).toInt()) return MatchAdBlock.matchCap;
      if (_rewardedToday() >= (_caps['rewardedPerDay'] as num).toInt()) return MatchAdBlock.dayCap;
      final max = (cfg['maxPerMatch'] as num?)?.toInt();
      if (max != null && (_perHook[hookId] ?? 0) >= max) return MatchAdBlock.hookCap;
      if (cooldownLeft(hookId) > Duration.zero) return MatchAdBlock.hookCooldown;
      if (globalWaitLeft(hookId) > Duration.zero) return MatchAdBlock.globalCooldown;
    }

    if (busy && _caps['oneAtATime'] == true) return MatchAdBlock.busy;
    if (!adAvailable) return MatchAdBlock.adUnavailable;
    return null;
  }

  /// Time left of the hook's own cooldown ([Duration.zero] when none runs).
  Duration cooldownLeft(String hookId) {
    final cfg = configFor(hookId);
    final last = _lastEarned[hookId];
    if (cfg == null || last == null) return Duration.zero;
    final left = Duration(seconds: (cfg['cooldownSec'] as num?)?.toInt() ?? 0) - _now().difference(last);
    return left.isNegative ? Duration.zero : left;
  }

  /// G14: the speed buttons (x2 / x4) are not held back by the global cooldown between ads (`ignoresGlobalCooldown` in their
  /// config): x4 right after x2 must answer. They still count against the per-match and per-day caps.
  bool ignoresGlobalCooldown(String hookId) => configFor(hookId)?['ignoresGlobalCooldown'] == true;

  /// Time left of `caps.globalCooldownSec` since the last ad ended, for [hookId] ([Duration.zero] when none runs or the hook ignores it).
  Duration globalWaitLeft(String hookId) {
    final last = _lastShownEnd;
    if (last == null || ignoresGlobalCooldown(hookId)) return Duration.zero;
    final left = Duration(seconds: (_caps['globalCooldownSec'] as num).toInt()) - _now().difference(last);
    return left.isNegative ? Duration.zero : left;
  }

  /// How long until the pacing alone lets [hookId] start (the longer of its own cooldown and the global one).
  Duration waitLeft(String hookId) {
    final own = cooldownLeft(hookId), global = globalWaitLeft(hookId);
    return own > global ? own : global;
  }

  /// The first day [hookId] can be used (its `minDay`, or the scenario's start day).
  int minDayFor(String hookId) {
    final cfg = configFor(hookId);
    return (cfg?['minDay'] as num?)?.toInt() ?? (isEndOfMatch(hookId) ? 0 : adHooksStartDay);
  }

  /// An ad was on screen and ended (earned or not): starts the global cooldown.
  void recordShown() => _lastShownEnd = _now();

  /// The reward was earned and applied: counts against the caps and starts the hook cooldown.
  void recordEarned(String hookId) {
    _perHook[hookId] = (_perHook[hookId] ?? 0) + 1;
    if (!isEndOfMatch(hookId)) {
      _usedThisMatch++;
      _lastEarned[hookId] = _now();
    }
  }
}
