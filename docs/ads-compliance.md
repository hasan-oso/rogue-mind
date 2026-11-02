# Ads: how they work and why they are policy-safe

Single source for what the code does. Numbers live ONLY in `lib/config/ads_config.dart` (`AdsConfig`); logic is pure Dart in `lib/ads/` (the game never imports the AdMob SDK, it only knows `AdService`).

## 1. API for a screen (usage example)

Everything a game screen needs is on `AdService` (`lib/ads/ad_service.dart`). Forced ads (interstitial, rewarded interstitial) are scheduled by the service itself; the screen only reports what happens and supplies the pre-screen.

```dart
final ads = app.ads; // AdService

// 1. once, when the screen starts: the pre-screen of the rewarded interstitial and its reward
ads.forcedHooks = AdForcedHooks(
  // reward text + a visible "No thanks"; no timer, no auto-dismiss. true = "Watch ad"
  prompt: () async => (await showDialog<bool>(context: context, barrierDismissible: false,
      builder: (_) => const AdPromptDialog())) == true,
  onRewarded: () => engine.startBoost(), // called once when an accepted rewarded interstitial was watched
);

// 2. every frame the game runs (active play only; never while paused / closed)
ads.onActivePlaySeconds(dt);        // counts to the 5 min and ages the 3 s tap gap
// 3. every tap or drag on the game, and every dialog / sheet open or close
ads.onTap();
ads.setDialogOpen(dialogCount > 0);
// 4. natural breaks (the only moments a due ad may start)
ads.onNaturalMoment(AdMoment.questClaim);     // after a quest claim
ads.onNaturalMoment(AdMoment.upgrade);        // an upgrade finished; also a build / parcel / hire / land purchase
ads.onNaturalMoment(AdMoment.stageChange);    // after the next stage started
ads.onNaturalMoment(AdMoment.offlineReturn);  // after the offline-earnings dialog closed
ads.onNaturalMoment(AdMoment.disasterEnd);    // the disaster is over AND its result dialog was closed
// 4b. a disaster starts / ends (no forced ad and no lowMoney ad while it is active)
ads.setDisasterActive(true);   // ... false when it is over
// 5. lifecycle (HomeScreen: didChangeAppLifecycleState)
ads.onAppPaused();  ads.onAppResumed();
// 6. player-chosen rewarded ad (button with the AD badge): the reward is paid by YOU when it returns true
if (ads.rewardedStatusFor(RewardedKind.freeCoins) == RewardedStatus.ready) {
  if (await ads.showRewarded(RewardedKind.freeCoins)) engine.claimAdCoins();
}
// 7. half-price counters survive a restart only if the UI saves them: build the service with the saved values
late final AdCounters counters = AdCounters(halfPriceDay: save.adDay, halfPriceCount: save.adCount,
    halfPriceLastMs: save.adLastMs, onChanged: () => save.writeAdCounters(counters));
final ads = AdMobAdService(counters: counters); // FakeAdService(counters: counters) in tests
// 8. dispose: ads.forcedHooks = null;
```

- `onPlayTick(dt, secondsSinceLastTap:, dialogOpen:)` is the one-call form of 2 + 3 (for a screen that already tracks the tap gap and its dialogs).
- Legacy: `maybeOfferRewardedInterstitial(...)` and `maybeShowInterstitial(...)` still exist so the pre-scheduler UI compiles. They only report a natural moment and let a due ad start, never show a stand-alone offer, and always return false (a rewarded interstitial pays through `forcedHooks.onRewarded`). Remove their call sites when the home screen is rewired.
- `ads.adFlowBusy`: a pre-screen, load or ad is in progress (story / tips wait, buttons show "loading").
- `ads.absenceWasAd(since)`: the time away was a full-screen ad, so do not show an offline-earnings dialog for it.
- `RewardedStatus`: `grace` (first session: hide the button), `unavailable` (consent refused / SDK failed: hide), `loading` (no ad yet or another one running: show disabled), `ready`.
- `RewardedKind`: `incomeBoost`, `offlineDouble`, `questDouble`, `goldMultiply`, `freeCoins` (unit 2, the only one with its own unit), `lowMoney`, `halfPriceUpgrade`, `emergencyHelp` (all three on the shared rewarded unit 1, no new unit id).
- Per-kind limits, enforced by the service (`lib/ads/ad_limits.dart`, numbers in `AdsConfig`): `lowMoney` needs a 20 s gap after the end of the previous one (status `loading` while it runs, `ads.rewardedCooldownLeft(kind)` for a countdown) and is `unavailable` (hide the button) while a disaster is active; `halfPriceUpgrade` has a 240 s cooldown after the last EARNED one (`loading`) and 8 earned per calendar day (`unavailable` for the rest of the day, `ads.halfPriceLeftToday`); `emergencyHelp` has none (it is the button of a disaster). `showRewarded` refuses (false, nothing shown) whenever the status is not `ready`.
- `AdCounters` (`ads.counters`): half-price day / count / last time, in memory by default; the UI persists them (constructor argument + `onChanged`). The lowMoney gap is not persisted (20 s).
- Tests: `FakeAdService(forcedAds: true, clock: FakeAdClock())` runs the real scheduler; `AdScript` injects every callback sequence; see `test/ads/`.

## 2. Formats

| Format | Unit | Started by | Reward |
|---|---|---|---|
| Rewarded (8 kinds above) | 1 (`rewardedId`), free coins: 2 (`freeCoinsId`) | the player pressing a labelled "AD" button | only on `onUserEarnedReward`, paid by the UI once |
| Rewarded interstitial | 3 (`rewardedInterstitialId`) | the scheduler, but only after the player pressed "Watch ad" on the pre-screen | double income boost, once |
| Interstitial | 4 (`interstitialId`) | the scheduler | none |

Build modes: default builds, tests and the phone APK use **Google's official TEST units**; the owner's live units are compiled only with `--dart-define=LIVE_ADS=true` (store AAB). Never tap live ads. No analytics SDK.

## 3. Forced ads (`ad_scheduler.dart`, `ad_director.dart`)

- Every **4 min of ACTIVE play** (`forcedAdIntervalSec = 240`; only `onActivePlaySeconds` counts, accumulated and persisted across restarts via `AdCounters`, reset only if absence exceeds 30 min) one forced ad becomes due. Slots alternate: **plain interstitial, then rewarded interstitial, then plain...** (a rewarded interstitial every 8 min).
- It starts only at a **natural moment**: quest claim, upgrade / build / parcel / hire / land done, stage change, return from the offline dialog, end of a disaster. A moment stays usable for `momentWindowSec = 60` s (natural window). A due ad with no fresh moment **keeps waiting for the next one; it is never forced** (not after 60 s, not after an hour).
- **Never**: within 3 s of the last tap (`minSecondsSinceTap`); with a dialog / sheet open; while a disaster is active (`ads.setDisasterActive`; a pre-screen that was already open when it began is dropped silently, nothing is shown and nothing is paid); while another ad, pre-screen or load is in progress; within 90 s of the end of ANY full-screen ad, including rewarded ads the player chose (`fullScreenGapSec`).
- A **rewarded ad the player chose** (any `RewardedKind`, available from minute 0) resets the 4 min counter and cancels a due forced ad.
- **Rewarded interstitial pre-screen**: reward text ("Watch a short ad to get double income for 5 minutes"), a "Watch ad" button and an equally visible "No thanks"; no timer, no auto-dismiss, a tap outside does not close it; the ad never starts behind it. If nobody answers for 10 min (`adPromptCapSec`) it counts as declined (the flow is released; the dialog itself stays until the player closes it). Declining never blocks play and counts as "offered": the counter restarts. After **2 declines in a row** (`declinesBeforePlain`) the next rewarded-interstitial slot is a plain interstitial and the streak starts over; an accepted one also resets it.
- **Preload**: the interstitial and the rewarded interstitial are preloaded and reloaded after use, so they show instantly. No ad loaded (or it fails to show) = the due ad is **postponed 60 s of play** (`loadFailurePostponeSec`), silently; no pre-screen is shown for an ad that cannot play. Load failures retry with backoff (5 s doubling to 300 s) and expiry reload after 50 min.
- No click baiting: nothing moves, covers or imitates game buttons; the "AD" badge marks every ad button; no reward for clicking, only for watching.

## 4. Never frozen (`ad_flow.dart`)

Each full-screen ad is one state machine (`showing -> rewarded -> dismissed | failed`) that **always ends**: on the dismiss / failed-to-show callback, 8 s after the app resumes from the ad with no dismiss callback (`adResumeTimeoutSec`), or after 3 min at most (`adHardCapSec`) when no resume or dismiss ever arrives. The reward is decided once, at the first `earned` callback (repeats and late callbacks are ignored); an earned reward is still paid when the dismiss callback is lost. The UI additionally guards every ad future (`guardAdFuture`, 190 s). Every transition is logged with `debugPrint` (`[ads] ...`). `test/ads/ad_stress_test.dart`: 500 cycles per rewarded kind (all 8) plus >= 500 shown of each forced kind, random order, fake clock, with disasters thrown in: never stuck, exact release times, reward exactly once, a disaster never lets a forced ad or a lowMoney ad through, half-price counters never above 8. Policy outranks the city decisions: no forced ad within 3 s of a tap or with a dialog open, declining never blocks play.

## 5. Consent and privacy

UMP (`ConsentInformation` / `ConsentForm`) runs before the first ad request; no consent = no ad requests, rewarded buttons hidden. Settings shows "Privacy options" when UMP requires it. Test switches `UMP_DEBUG_EEA` / `UMP_TEST_DEVICE` are off in every normal and store build. See `docs/consent-test-ar.md`, `docs/privacy-policy.md`, `docs/data-safety.md`.

## 6. Numbers (`AdsConfig`)

| Constant | Value |
|---|---|
| `forcedAdIntervalSec` | 240 |
| `fullScreenGapSec` | 90 |
| `minSecondsSinceTap` | 3 |
| `momentWindowSec` | 60 |
| `loadFailurePostponeSec` | 60 |
| `declinesBeforePlain` | 2 |
| `adResumeTimeoutSec` / `adHardCapSec` / `adMinShowSec` | 8 / 180 / 2 |
| `adPromptCapSec` / `adUiGuardSec` / `adAbsenceSlackSec` | 600 / 190 / 30 |
| `lowMoneyGapSec` | 20 |
| `halfPriceCooldownSec` / `halfPriceDailyMax` | 240 / 8 |
