import '../config/ads_config.dart';
import 'ad_flow.dart' show AdClock, AdLog, SystemAdClock;
import 'ad_limits.dart' show AdCounters;

// Pacing of FORCED ads (plain interstitial and rewarded interstitial). Pure Dart: no SDK, no Flutter, no UI.
// The home screen reports play-time ticks and natural moments; the AdMob / fake service asks [AdScheduler.check]
// what to show. The player's own rewarded buttons are not paced here (they only reset the counter).
//
// Rules (numbers in AdsConfig):
//  - Every `forcedAdIntervalSec` (5 min) of ACTIVE play one forced ad becomes due. Paused / closed time never
//    counts: only [AdScheduler.tick] advances the counter.
//  - Slots alternate: plain interstitial, then rewarded interstitial, then plain interstitial ...
//  - A due ad is shown only at a natural moment (quest claim, upgrade / build / parcel / hire / land done, stage
//    change, back from the offline dialog, end of a disaster) that is still fresh (`momentWindowSec`). With no
//    fresh moment it keeps waiting for the next one; it is never forced.
//  - Never within 3 s of the last tap, with a dialog open, while a disaster is active, in the first-session grace
//    window, while another ad is in progress, or within 90 s of the end of ANY full-screen ad (forced or chosen by
//    the player).
//  - A rewarded ad the player chose resets the counter (and starts the 90 s gap).
//  - A declined pre-screen counts as an offer (the counter restarts). After two declines in a row the next
//    rewarded-interstitial slot is a plain interstitial (and the decline streak starts over).
//  - A missing / failed ad postpones the due ad by 60 s of play, silently.

/// A natural break in play, reported by the home screen. [upgrade] covers every "the player just finished building
/// something" break: an income-lane upgrade, a build, a parcel, a hire, a land purchase. [disasterEnd] is reported once
/// the disaster is over AND its result dialog was closed.
enum AdMoment { questClaim, upgrade, stageChange, offlineReturn, disasterEnd }

/// The two forced formats.
enum ForcedKind { interstitial, rewardedInterstitial }

/// The numbers of the scheduler (defaults from [AdsConfig]; tests pass their own).
class AdSchedulerTiming {
  const AdSchedulerTiming({
    this.interval = const Duration(seconds: AdsConfig.forcedAdIntervalSec),
    this.fullScreenGap = const Duration(seconds: AdsConfig.fullScreenGapSec),
    this.tapGap = const Duration(seconds: AdsConfig.minSecondsSinceTap),
    this.momentWindow = const Duration(seconds: AdsConfig.momentWindowSec),
    this.postpone = const Duration(seconds: AdsConfig.loadFailurePostponeSec),
    this.declinesBeforePlain = AdsConfig.declinesBeforePlain,
    this.resultLeaveGap = const Duration(seconds: AdsConfig.resultLeaveGapSec),
  });

  final Duration interval;
  final Duration fullScreenGap;
  final Duration tapGap;
  final Duration momentWindow;
  final Duration postpone;
  final int declinesBeforePlain;

  /// D33: the least time between the end of any full-screen ad and the interstitial after a result screen.
  final Duration resultLeaveGap;
}

class AdScheduler {
  AdScheduler({
    AdClock clock = const SystemAdClock(),
    this.timing = const AdSchedulerTiming(),
    bool Function()? inGrace,
    AdLog? log,
    this.counters,
  })  : _clock = clock,
        _inGrace = inGrace ?? (() => false),
        _log = log {
    _initCounters();
  }

  final AdSchedulerTiming timing;
  final AdClock _clock;
  final bool Function() _inGrace;
  final AdLog? _log;
  final AdCounters? counters;

  double _play = 0; // all active play seconds
  double _sinceReset = 0; // active seconds since the last forced ad / offer / chosen rewarded ad

  void _initCounters() {
    final c = counters;
    if (c == null) return;
    final now = _clock.now();
    if (c.lastActiveEpochMs > 0) {
      final last = DateTime.fromMillisecondsSinceEpoch(c.lastActiveEpochMs);
      if (now.difference(last).inMinutes >= 30) {
        c.forcedSinceReset = 0.0;
        _say('absence >= 30 min: forced ad counter reset to 0');
      }
    }
    _sinceReset = c.forcedSinceReset;
    _play = c.forcedPlay;
    final limitSec = timing.interval.inMicroseconds / 1e6;
    if (_play >= limitSec && _sinceReset >= limitSec) {
      _sinceReset = limitSec;
      _due = true;
    }
  }

  void _syncCounters() {
    final c = counters;
    if (c != null) {
      c.forcedSinceReset = _sinceReset;
      c.forcedPlay = _play;
      c.lastActiveEpochMs = _clock.now().millisecondsSinceEpoch;
      c.onChanged?.call();
    }
  }
  bool _due = false;
  double? _momentAt; // play time of the latest natural moment
  AdMoment? _moment;
  double _postponedUntil = 0;
  int _slot = 0; // 0 = interstitial, 1 = rewarded interstitial, ...
  int _declines = 0;
  DateTime? _lastFullScreen;
  DateTime? _resultRetryAt; // wall clock: a failed result-leave ad is tried again after the postpone time

  /// Total active play time seen so far, in seconds.
  double get playSeconds => _play;

  /// Active seconds since the counter was last reset (stops growing once the ad is due).
  double get activeSeconds => _sinceReset;

  /// The interval is over; the ad waits for a natural moment.
  bool get due => _due;

  /// Declined pre-screens in a row.
  int get declinesInRow => _declines;

  /// The format of the current slot before the decline rule (strict alternation, interstitial first).
  ForcedKind get slotKind => _slot.isEven ? ForcedKind.interstitial : ForcedKind.rewardedInterstitial;

  /// The format that will be shown next: the slot's, except that after [AdSchedulerTiming.declinesBeforePlain]
  /// declines in a row a rewarded-interstitial slot becomes a plain interstitial.
  ForcedKind get nextKind =>
      slotKind == ForcedKind.rewardedInterstitial && _declines >= timing.declinesBeforePlain ? ForcedKind.interstitial : slotKind;

  // ---------------------------------------------------------------- inputs

  /// Active play time passed (the home screen's frame ticks while the game runs; never while paused or closed).
  void tick(double dt) {
    if (!(dt > 0) || dt.isInfinite) return;
    _play += dt;
    _syncCounters();
    if (_due) return;
    _sinceReset += dt;
    final limitSec = timing.interval.inMicroseconds / 1e6;
    if (_sinceReset >= limitSec && _play >= limitSec) {
      _sinceReset = limitSec;
      _due = true;
      _say('due after ${_sinceReset.toStringAsFixed(0)} s of play: ${nextKind.name} waits for a natural moment');
    }
  }

  /// A natural break just happened.
  void moment(AdMoment m) {
    _momentAt = _play;
    _moment = m;
  }

  /// Any full-screen ad (forced or chosen by the player) was on screen and ended: starts the 90 s gap.
  void fullScreenEnded() => _lastFullScreen = _clock.now();

  /// The player chose a rewarded ad (free coins, x2 boost / offline / quest / gold) and watched it: the counter
  /// starts over and nothing forced is due any more.
  void rewardedChosen() {
    _sinceReset = 0;
    _due = false;
    _momentAt = null;
    _postponedUntil = 0;
    _syncCounters();
    _say('rewarded ad chosen by the player: counter reset');
  }

  /// A forced ad was shown. The slot is used up; a plain interstitial in a rewarded-interstitial slot ends
  /// the decline streak, and so does an accepted rewarded interstitial.
  void forcedShown(ForcedKind kind) {
    if (slotKind == ForcedKind.rewardedInterstitial) _declines = 0;
    _slot++;
    _restart('${kind.name} shown');
    _syncCounters();
  }

  /// The rewarded-interstitial pre-screen was declined: it counts as offered (the counter restarts).
  void declined() {
    _declines++;
    _slot++;
    _restart('pre-screen declined (#$_declines in a row)');
    _syncCounters();
  }

  /// No ad loaded, or it failed to show: try again after [AdSchedulerTiming.postpone] of play, silently.
  void postpone([String why = '']) {
    _postponedUntil = _play + timing.postpone.inMicroseconds / 1e6;
    _resultRetryAt = _clock.now().add(timing.postpone);
    _say('postponed ${timing.postpone.inSeconds} s${why.isEmpty ? '' : ' ($why)'}');
  }

  void _restart(String why) {
    _sinceReset = 0;
    _due = false;
    _momentAt = null;
    _postponedUntil = 0;
    _say('$why; next slot ${nextKind.name}');
  }

  // ---------------------------------------------------------------- decision

  /// What to show right now, or null. Cheap and free of side effects: call it as often as you like.
  /// [secondsSinceLastTap] is the game's own play-time tap gap, [dialogOpen] any open dialog, [adBusy] a
  /// pre-screen / load / full-screen ad already in progress, [disasterActive] a disaster is going on.
  ForcedKind? check({
    required double secondsSinceLastTap,
    required bool dialogOpen,
    required bool adBusy,
    bool disasterActive = false,
  }) {
    if (!_due || adBusy || dialogOpen || disasterActive) return null;
    final limitSec = timing.interval.inMicroseconds / 1e6;
    if (_play < limitSec) return null;
    if (_inGrace()) return null;
    // NaN fails the comparison too, which is the safe answer.
    if (!(secondsSinceLastTap >= timing.tapGap.inMicroseconds / 1e6)) return null;
    if (_play < _postponedUntil) return null;
    final m = _momentAt;
    if (m == null || _play - m > timing.momentWindow.inMicroseconds / 1e6) return null;
    if (!_gapOver()) return null;
    return nextKind;
  }

  /// D33 (G11f): the player is leaving a result screen - the only place an interstitial may come. What to show, or null:
  /// not in the first-session grace, not while another ad / pre-screen / dialog is up, at least [AdSchedulerTiming.tapGap]
  /// after the last tap, not within [AdSchedulerTiming.resultLeaveGap] of any other full-screen ad (a rewarded one counts),
  /// and not before a load-failure postpone is over. The format alternates and a rewarded interstitial becomes a plain one
  /// after two declines (see [nextKind]). Free of side effects.
  ForcedKind? checkResultLeave({
    required double secondsSinceLastTap,
    required bool dialogOpen,
    required bool adBusy,
    bool disasterActive = false,
  }) {
    if (adBusy || dialogOpen || disasterActive || _inGrace()) return null;
    if (!(secondsSinceLastTap >= timing.tapGap.inMicroseconds / 1e6)) return null;
    final retry = _resultRetryAt;
    if (retry != null && _clock.now().isBefore(retry)) return null;
    final last = _lastFullScreen;
    if (last != null) {
      final elapsed = _clock.now().difference(last);
      if (elapsed.isNegative) {
        _lastFullScreen = _clock.now(); // the clock moved back: restart the gap
        return null;
      }
      if (elapsed < timing.resultLeaveGap) return null;
    }
    return nextKind;
  }

  /// The moment that made the last [check] succeed (for logs).
  AdMoment? get lastMoment => _moment;

  bool _gapOver() {
    final last = _lastFullScreen;
    if (last == null) return true;
    final now = _clock.now();
    final elapsed = now.difference(last);
    if (elapsed.isNegative) {
      _lastFullScreen = now; // the clock moved back: restart the gap instead of blocking for the whole shift
      return false;
    }
    return elapsed >= timing.fullScreenGap;
  }

  void _say(String m) => _log?.call('scheduler: $m');
}
