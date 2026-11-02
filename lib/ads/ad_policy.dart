import '../config/ads_config.dart';
import 'ad_limits.dart';
import 'ad_service.dart' show RewardedKind, RewardedStatus;

/// Pure-Dart rules for the player's own (rewarded button) ads and the first-session grace window. No SDK,
/// no Flutter; the clock is injectable for tests. The pacing of FORCED ads lives in `ad_scheduler.dart`.
///
/// - First-ever session: no ad of any kind, and no rewarded buttons, for [firstSessionNoAdsSec] seconds after
///   the session start. Until [startSession] is called the session is assumed to be the first one (conservative).
/// - Rewarded buttons are user-initiated: they ignore the tap gap, open dialogs and every forced-ad stamp, and
///   they never write a stamp either; only the grace window, the SDK state, ad inventory and an ad already in
///   progress matter, plus the per-kind limits of [RewardedLimits] (lowMoney gap, half-price cooldown / daily maximum).
class AdPolicy {
  AdPolicy({
    DateTime Function()? now,
    this.firstSessionNoAdsSec = AdsConfig.firstSessionNoAdsSec,
    AdCounters? counters,
    RewardedLimits? limits,
  })  : _now = now ?? DateTime.now,
        limits = limits ?? RewardedLimits(now: now, counters: counters) {
    _graceEnd = _now().add(Duration(seconds: firstSessionNoAdsSec));
  }

  final DateTime Function() _now;
  final int firstSessionNoAdsSec;

  /// Per-kind limits of the rewarded buttons (and the persistable half-price counters).
  final RewardedLimits limits;

  DateTime? _graceEnd;

  /// Call once per app session. The grace window is measured from this moment (the session
  /// start), which is never earlier than the install time, so it is the conservative choice.
  void startSession({required bool firstSession}) {
    _graceEnd = firstSession ? _now().add(Duration(seconds: firstSessionNoAdsSec)) : null;
  }

  /// Time left of the first-session grace window ([Duration.zero] when over or not applicable).
  Duration graceRemaining() {
    final end = _graceEnd;
    if (end == null) return Duration.zero;
    final now = _now();
    final left = end.difference(now);
    if (left <= Duration.zero) return Duration.zero;
    final max = Duration(seconds: firstSessionNoAdsSec);
    if (left > max) {
      // The clock was moved back: restart the window instead of blocking ads for the whole shift.
      _graceEnd = now.add(max);
      return max;
    }
    return left;
  }

  bool get inGrace => graceRemaining() > Duration.zero;

  /// Optional (user-initiated) rewarded buttons may be shown.
  bool rewardedButtonsAllowed() => true;

  /// What a rewarded button (any kind, including free coins) should do right now. With a [kind] the per-kind
  /// limits apply too (lowMoney gap / disaster, half-price cooldown / daily maximum); without one only the
  /// grace window, the SDK state, inventory and an ad in progress count.
  RewardedStatus rewardedStatus({
    required bool adsUsable,
    required bool adLoaded,
    required bool busy,
    RewardedKind? kind,
    bool disasterActive = false,
  }) {
    // Optional rewarded ads are available from minute 0
    // if (inGrace) return RewardedStatus.grace;
    if (!adsUsable) return RewardedStatus.unavailable;
    if (kind != null) {
      final limit = limits.statusFor(kind, disasterActive: disasterActive);
      if (limit != null) return limit;
    }
    return adLoaded && !busy ? RewardedStatus.ready : RewardedStatus.loading;
  }
}
