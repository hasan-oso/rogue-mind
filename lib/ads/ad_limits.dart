import '../config/ads_config.dart';
import 'ad_service.dart' show RewardedKind, RewardedStatus;

// Per-kind limits of the player's own rewarded buttons. Pure Dart (no SDK, no Flutter, no timers): the AdMob
// service and FakeAdService both ask this class, so the real rule is exactly what the tests exercise.
//
//  - lowMoney: at least `lowMoneyGapSec` (20 s) between the END of one such ad and the start of the next (status
//    `loading` while the gap runs), and never while a disaster is active (status `unavailable`: hide the button).
//  - halfPriceUpgrade: at least `halfPriceCooldownSec` (240 s) after the last EARNED one (status `loading`) and at most
//    `halfPriceDailyMax` (8) earned per calendar day of the device clock (status `unavailable` for the rest of the day).
//  - Every other kind: no limit here (grace window, ad inventory and "another ad in progress" are handled elsewhere).
//
// Two things that must survive an app restart (the half-price day / count / last time) live in [AdCounters], a plain
// data object the UI owns: create it from its saved game, hand it to the service, read it back to save it.

/// The half-price counters. In memory by default (starts empty = nothing used today); the UI persists them by
/// passing saved values to the constructor and saving the fields again whenever [onChanged] fires.
class AdCounters {
  AdCounters({
    this.halfPriceDay = '',
    this.halfPriceCount = 0,
    this.halfPriceLastMs = 0,
    this.forcedSinceReset = 0.0,
    this.forcedPlay = 0.0,
    this.lastActiveEpochMs = 0,
    this.onChanged,
  });

  /// Calendar day (`yyyy-mm-dd`, device clock) that [halfPriceCount] belongs to; '' = never used.
  String halfPriceDay;

  /// Half-price ads EARNED on [halfPriceDay].
  int halfPriceCount;

  /// Epoch milliseconds of the last earned half-price ad (0 = never).
  int halfPriceLastMs;

  /// Active play time since the last forced interstitial (or reset).
  double forcedSinceReset;

  /// Total active play seconds across sessions.
  double forcedPlay;

  /// Epoch milliseconds when the player was last active.
  int lastActiveEpochMs;

  /// Called after the service changed a field (save fields here). Never required.
  void Function()? onChanged;

  AdCounters copy() => AdCounters(
        halfPriceDay: halfPriceDay,
        halfPriceCount: halfPriceCount,
        halfPriceLastMs: halfPriceLastMs,
        forcedSinceReset: forcedSinceReset,
        forcedPlay: forcedPlay,
        lastActiveEpochMs: lastActiveEpochMs,
      );

  @override
  String toString() =>
      'AdCounters(day $halfPriceDay, count $halfPriceCount, last $halfPriceLastMs, forcedReset $forcedSinceReset, forcedPlay $forcedPlay)';
}

class RewardedLimits {
  RewardedLimits({
    DateTime Function()? now,
    AdCounters? counters,
    this.lowMoneyGapSec = AdsConfig.lowMoneyGapSec,
    this.halfPriceCooldownSec = AdsConfig.halfPriceCooldownSec,
    this.halfPriceDailyMax = AdsConfig.halfPriceDailyMax,
  })  : _now = now ?? DateTime.now,
        counters = counters ?? AdCounters();

  final DateTime Function() _now;
  final AdCounters counters;
  final int lowMoneyGapSec;
  final int halfPriceCooldownSec;
  final int halfPriceDailyMax;

  DateTime? _lowMoneyEnd;

  static String dayKey(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';

  /// The limit's verdict for [kind]: [RewardedStatus.loading] (a gap is running: show disabled),
  /// [RewardedStatus.unavailable] (nothing will be offered now: hide) or null (no limit applies).
  RewardedStatus? statusFor(RewardedKind kind, {bool disasterActive = false}) {
    switch (kind) {
      case RewardedKind.lowMoney:
        if (disasterActive) return RewardedStatus.unavailable;
        return cooldownLeft(kind) > Duration.zero ? RewardedStatus.loading : null;
      case RewardedKind.halfPriceUpgrade:
        if (halfPriceLeftToday <= 0) return RewardedStatus.unavailable;
        return cooldownLeft(kind) > Duration.zero ? RewardedStatus.loading : null;
      case RewardedKind.incomeBoost:
      case RewardedKind.offlineDouble:
      case RewardedKind.questDouble:
      case RewardedKind.goldMultiply:
      case RewardedKind.freeCoins:
      case RewardedKind.emergencyHelp:
      case RewardedKind.autoCollect:
      case RewardedKind.freeUpgradeAll:
      case RewardedKind.helicopter:
      case RewardedKind.matchHook:
        return null;
    }
  }

  /// Time left of the gap / cooldown that holds [kind] back ([Duration.zero] when none runs).
  Duration cooldownLeft(RewardedKind kind) {
    switch (kind) {
      case RewardedKind.lowMoney:
        final end = _lowMoneyEnd;
        if (end == null) return Duration.zero;
        final now = _now();
        final passed = now.difference(end);
        if (passed.isNegative) {
          _lowMoneyEnd = now; // the clock moved back: restart the gap instead of blocking for the whole shift
          return Duration(seconds: lowMoneyGapSec);
        }
        final left = Duration(seconds: lowMoneyGapSec) - passed;
        return left.isNegative ? Duration.zero : left;
      case RewardedKind.halfPriceUpgrade:
        final last = counters.halfPriceLastMs;
        if (last <= 0) return Duration.zero;
        final now = _now();
        final passed = now.difference(DateTime.fromMillisecondsSinceEpoch(last, isUtc: now.isUtc));
        if (passed.isNegative) {
          counters.halfPriceLastMs = now.millisecondsSinceEpoch;
          counters.onChanged?.call();
          return Duration(seconds: halfPriceCooldownSec);
        }
        final left = Duration(seconds: halfPriceCooldownSec) - passed;
        return left.isNegative ? Duration.zero : left;
      case RewardedKind.incomeBoost:
      case RewardedKind.offlineDouble:
      case RewardedKind.questDouble:
      case RewardedKind.goldMultiply:
      case RewardedKind.freeCoins:
      case RewardedKind.emergencyHelp:
      case RewardedKind.autoCollect:
      case RewardedKind.freeUpgradeAll:
      case RewardedKind.helicopter:
      case RewardedKind.matchHook:
        return Duration.zero;
    }
  }

  /// Half-price ads still allowed today (a new calendar day starts from the maximum again).
  int get halfPriceLeftToday {
    if (counters.halfPriceDay != dayKey(_now())) return halfPriceDailyMax;
    final left = halfPriceDailyMax - counters.halfPriceCount;
    return left < 0 ? 0 : left;
  }

  /// A rewarded ad of [kind] ended: [shown] = it was on screen, [earned] = the reward fired (once).
  /// lowMoney starts its gap when an ad was shown; halfPriceUpgrade counts and starts its cooldown when earned.
  void recordEnded(RewardedKind kind, {required bool shown, required bool earned}) {
    switch (kind) {
      case RewardedKind.lowMoney:
        if (shown) _lowMoneyEnd = _now();
      case RewardedKind.halfPriceUpgrade:
        if (!earned) return;
        final now = _now();
        final day = dayKey(now);
        if (counters.halfPriceDay != day) {
          counters.halfPriceDay = day;
          counters.halfPriceCount = 0;
        }
        counters.halfPriceCount++;
        counters.halfPriceLastMs = now.millisecondsSinceEpoch;
        counters.onChanged?.call();
      case RewardedKind.incomeBoost:
      case RewardedKind.offlineDouble:
      case RewardedKind.questDouble:
      case RewardedKind.goldMultiply:
      case RewardedKind.freeCoins:
      case RewardedKind.emergencyHelp:
      case RewardedKind.autoCollect:
      case RewardedKind.freeUpgradeAll:
      case RewardedKind.helicopter:
      case RewardedKind.matchHook:
        break;
    }
  }
}
