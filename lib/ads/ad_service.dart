import 'package:flutter/widgets.dart';

import '../config/ads_config.dart';
import 'ad_director.dart' show AdForcedHooks;
import 'ad_limits.dart' show AdCounters;
import 'ad_scheduler.dart' show AdMoment;

// The fake lives in its own file; it stays reachable from here so tests keep one import.
export 'ad_director.dart' show AdForcedHooks;
export 'ad_limits.dart' show AdCounters;
export 'ad_scheduler.dart' show AdMoment;
export 'fake_ad_service.dart';

/// [matchHook] is every in-match rewarded button of this game (advisor, delay the adversary, event hooks, double reward,
/// second chance): one shared unit, paced by `MatchAdGate` (lib/ads/match_ad_gate.dart) from data/ads_config.json.
/// What a user-initiated rewarded ad pays out (the UI grants the reward when the future returns true).
/// Every kind is started by a labelled "AD" button, is hidden in the first-session grace window and is never held
/// back by the forced-ad pacing. [freeCoins] is the "watch an ad, get coins" button and the only kind with its own
/// unit id slot (unit 2 in `AdsConfig`); all other kinds share the main rewarded unit (unit 1).
/// [lowMoney] (not enough money for the thing the player wants) has a >= 20 s gap between two such ads and is never
/// offered while a disaster is active; [halfPriceUpgrade] (the next upgrade / build costs half) has a 240 s cooldown
/// and 8 per day; [emergencyHelp] (help during a disaster) has no limit of its own. The limits are enforced by the
/// service (lib/ads/ad_limits.dart): `rewardedStatusFor` says `loading` / `unavailable` and `showRewarded` refuses.
enum RewardedKind { incomeBoost, offlineDouble, questDouble, goldMultiply, freeCoins, lowMoney, halfPriceUpgrade, emergencyHelp, autoCollect, freeUpgradeAll, helicopter, matchHook }

extension RewardedKindUnit on RewardedKind {
  /// Only the free-coins button uses its own AdMob unit (and its own preloaded ad).
  bool get usesFreeCoinsUnit => this == RewardedKind.freeCoins;

  /// The AdMob unit this kind loads from.
  String get unitId => usesFreeCoinsUnit ? AdsConfig.freeCoinsId : AdsConfig.rewardedId;
}

/// Why a rewarded button may or may not be offered right now.
enum RewardedStatus {
  /// An ad is loaded and the pacing rules allow it: the button works.
  ready,

  /// First-session grace window: rewarded buttons must not be shown at all.
  grace,

  /// Ads work but none is loaded yet, or another ad / prompt is in progress: show the button disabled.
  loading,

  /// Ads cannot run (consent refused, SDK failed): nothing will load, so hide the button.
  unavailable,
}

/// G14: where the banner stands (the test builds show it in Settings): not asked yet (with the reason), asked and waiting,
/// loaded, or failed (with the SDK's reason).
enum BannerState { notRequested, loading, loaded, failed }

class BannerStatus {
  const BannerStatus(this.state, [this.reason]);
  final BannerState state;

  /// A short diagnostic (SDK code and message, or why no request was made); never player-facing prose.
  final String? reason;
}

/// The only ad surface the game knows. The AdMob implementation lives in `admob_ad_service.dart`;
/// tests and the balance sim use [FakeAdService]. Implementations must never throw.
abstract class AdService extends ChangeNotifier {
  /// Runs consent (UMP) first, then initialises the SDK and preloads. Call once at startup.
  Future<void> init();

  /// Tells the policy when this install started (ms epoch) and whether this is the first-ever
  /// session, so the "no ads in the first 4 minutes of the first session" rule can be applied.
  void onSessionStart({required int firstLaunchMs, required bool firstSession});

  /// True when an optional rewarded ad can be offered right now (consent done, ad loaded,
  /// first-session grace over). The UI hides rewarded buttons when this is false.
  bool get rewardedAvailable;

  /// Finer-grained [rewardedAvailable] for one kind, so a button can tell "hide" (grace, no ads at
  /// all) from "show disabled" (still loading). User-initiated rewarded kinds are never held back
  /// by the forced-ad pacing (tap gap, open dialog, interstitial gaps); only by the first-session
  /// grace window, a missing ad, or another ad in progress, plus the per-kind limits of
  /// [RewardedKind.lowMoney] (gap: `loading`; disaster: `unavailable`) and [RewardedKind.halfPriceUpgrade]
  /// (cooldown: `loading`; daily maximum: `unavailable`). The default maps the old bool
  /// conservatively (hidden when not available).
  RewardedStatus rewardedStatusFor(RewardedKind kind) =>
      rewardedAvailable ? RewardedStatus.ready : RewardedStatus.unavailable;

  /// Shows a rewarded ad because the user pressed an ad button. Returns true only if the reward was earned
  /// (the caller pays exactly once when it returns true, nothing otherwise).
  /// The future ALWAYS completes: on dismiss / failure, [AdsConfig.adResumeTimeoutSec] after the app resumed
  /// from the ad without a dismiss callback, or after [AdsConfig.adHardCapSec] at the latest; a reward that
  /// was earned before a lost dismiss callback is still reported as earned.
  /// Never held back by the forced-ad pacing; a watched one resets the forced-ad counter and starts the 90 s gap.
  Future<bool> showRewarded(RewardedKind kind);

  // ---- Forced ads (plain interstitial and rewarded interstitial) -----------------------------------------
  // Scheduled by the service itself (lib/ads/ad_scheduler.dart): every 5 min of active play, alternating, at a
  // natural moment only. The home screen just reports play time and moments, and supplies the pre-screen.

  /// The pre-screen and the reward of the rewarded interstitial. Set by the home screen, cleared on dispose.
  AdForcedHooks? forcedHooks;

  /// The player tapped (any tap or drag on the game). Resets the 3 s gap forced ads need.
  void onTap() {}

  /// A dialog or sheet opened (true) or closed (false). No forced ad starts while one is open.
  void setDialogOpen(bool open) {}

  /// [dt] seconds of ACTIVE play passed (call it every frame the game runs; never while paused or closed).
  /// Counts towards the 5 minutes, ages the tap gap, and starts a due forced ad when every rule allows it.
  void onActivePlaySeconds(double dt) {}

  /// All-in-one form of [onTap] + [setDialogOpen] + [onActivePlaySeconds] for a screen that already tracks the
  /// seconds since the last tap and its open dialogs (the old home screen).
  void onPlayTick(double dt, {required double secondsSinceLastTap, required bool dialogOpen}) {}

  /// D33 (G11f): the player left a result screen (continue / home). The only place a forced ad may come: the service
  /// applies every rule (3 s since the last tap, 240 s since any full-screen ad, alternation, two declines, 60 s retry).
  Future<void> onResultLeave({required double secondsSinceLastTap, required bool dialogOpen}) async {}

  /// A natural break just happened (quest claim, upgrade done, stage change, back from the offline dialog).
  void onNaturalMoment(AdMoment moment) {}

  /// A pre-screen, an ad load or a full-screen ad is in progress (story / tips wait, buttons show "loading").
  bool get adFlowBusy => false;

  /// A disaster is going on (default false). While true: no forced ad starts (a pre-screen that was already open is
  /// dropped silently) and [RewardedKind.lowMoney] is `unavailable`; [RewardedKind.emergencyHelp] and the other
  /// player-chosen kinds still work. Report the end with `onNaturalMoment(AdMoment.disasterEnd)` once the result
  /// dialog is closed.
  bool get disasterActive => false;
  void setDisasterActive(bool active) {}

  /// The half-price counters (day, count, last time). In memory unless the UI passed saved values to the service's
  /// constructor; read the fields (and listen to [AdCounters.onChanged]) to save them.
  AdCounters get counters => _fallbackCounters ??= AdCounters();
  AdCounters? _fallbackCounters;

  /// Half-price ads still allowed today (see [RewardedKind.halfPriceUpgrade]).
  int get halfPriceLeftToday => AdsConfig.halfPriceDailyMax;

  /// Time left of the gap / cooldown that holds [kind] back (lowMoney gap, half-price cooldown); zero when none.
  /// The status is `loading` while it runs; use it for a countdown label.
  Duration rewardedCooldownLeft(RewardedKind kind) => Duration.zero;

  // ---- Legacy entry points (kept so the pre-scheduler UI keeps compiling; the home screen is rewired later) --------

  /// LEGACY. A natural transition in the old call sites. Forced ads are now scheduled by the service (every 5 min of
  /// active play), so this only reports the moment ([AdMoment.upgrade]) and lets a due ad start; it never shows the
  /// old stand-alone offer and always returns false. A rewarded interstitial pays through
  /// [AdForcedHooks.onRewarded], not through this return value; [prompt] is not used.
  Future<bool> maybeOfferRewardedInterstitial({
    required Future<bool> Function() prompt,
    required double secondsSinceLastTap,
    required bool dialogOpen,
  }) async {
    onNaturalMoment(AdMoment.upgrade);
    onPlayTick(0, secondsSinceLastTap: secondsSinceLastTap, dialogOpen: dialogOpen);
    return false;
  }

  /// LEGACY. After a big achievement: reports [AdMoment.questClaim] and lets a due ad start (see
  /// [maybeOfferRewardedInterstitial]). Always returns false.
  Future<bool> maybeShowInterstitial({required double secondsSinceLastTap, required bool dialogOpen}) async {
    onNaturalMoment(AdMoment.questClaim);
    onPlayTick(0, secondsSinceLastTap: secondsSinceLastTap, dialogOpen: dialogOpen);
    return false;
  }

  /// The banner strip (G11i, `BannerSlot`): the ad view, or nothing while ads cannot run. The slot reserves the space.
  ///
  /// G11l: the view is built ONCE per slot and kept alive; [visible] only says whether it may be drawn now (a window, the pause menu
  /// or another screen is over it). Building and disposing it at every window used to restart the ad request each time, so on a
  /// phone it hardly ever finished loading. [width] is the room the slot has (an adaptive banner fills it).
  ///
  /// G14: [height] is the slot's real height; the request is made only when it is above 0. The banner is asked for as soon as a
  /// slot is built (no first-session wait: that grace window never applied to the banner) and the answer belongs to the service,
  /// not to the slot, so rebuilding or replacing a screen never cancels it.
  Widget buildBanner(BuildContext context, {bool visible = true, double? width, double? height}) => const SizedBox.shrink();

  /// G14: the state of the banner request, for the status line in Settings (test builds).
  BannerStatus get bannerStatus => const BannerStatus(BannerState.notRequested, 'no ad service'); // l10n-ok: diagnostic

  /// UMP privacy options entry (Settings screen shows it only when required).
  bool get privacyOptionsRequired;
  Future<void> showPrivacyOptions();

  /// The app moved to the background (HomeScreen: AppLifecycleState paused / hidden). A full-screen ad
  /// takes the screen this way; the flow remembers that the app really left.
  void onAppPaused() {}

  /// The app is in the foreground again (HomeScreen: AppLifecycleState.resumed). Arms the safety timeout of
  /// an ad flow still waiting for its dismiss callback, so the game can never stay locked behind a lost callback.
  void onAppResumed() {}

  /// A full-screen ad is on screen right now (showing or just rewarded).
  bool get fullScreenAdActive => false;

  /// True when the time since [since] (when the app left, e.g. the last save stamp) was spent in a
  /// full-screen ad: the ad is still open, or it ended a moment before the return. The home screen then does
  /// not treat the absence as an offline period.
  bool absenceWasAd(DateTime since) => false;
}

