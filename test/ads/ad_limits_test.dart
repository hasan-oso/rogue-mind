import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ads/ad_flow.dart' show FakeAdClock;
import 'package:zerooversight/ads/ad_limits.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/config/ads_config.dart';

/// Per-kind limits of the player's own rewarded buttons: lowMoney gap + disaster, half-price cooldown + daily maximum.
void main() {
  test('the numbers live in AdsConfig: 20 s gap, 240 s cooldown, 8 per day', () {
    expect(AdsConfig.lowMoneyGapSec, 20);
    expect(AdsConfig.halfPriceCooldownSec, 240);
    expect(AdsConfig.halfPriceDailyMax, 8);
    final l = RewardedLimits();
    expect((l.lowMoneyGapSec, l.halfPriceCooldownSec, l.halfPriceDailyMax), (20, 240, 8));
  });

  group('AdCounters', () {
    test('start empty and in memory; copy is independent; onChanged is optional', () {
      final c = AdCounters();
      expect((c.halfPriceDay, c.halfPriceCount, c.halfPriceLastMs), ('', 0, 0));
      final d = AdCounters(halfPriceDay: '2026-01-01', halfPriceCount: 3, halfPriceLastMs: 5).copy();
      d.halfPriceCount = 9;
      expect(AdCounters(halfPriceCount: 3).copy().halfPriceCount, 3);
      expect(d.halfPriceDay, '2026-01-01');
    });
  });

  group('RewardedLimits (pure)', () {
    late DateTime now;
    late RewardedLimits limits;
    void advance(Duration d) => now = now.add(d);

    setUp(() {
      now = DateTime.utc(2026, 3, 10, 9);
      limits = RewardedLimits(now: () => now);
    });

    test('kinds without a limit never report one', () {
      for (final k in [
        RewardedKind.incomeBoost,
        RewardedKind.offlineDouble,
        RewardedKind.questDouble,
        RewardedKind.goldMultiply,
        RewardedKind.freeCoins,
        RewardedKind.emergencyHelp,
      ]) {
        limits.recordEnded(k, shown: true, earned: true);
        expect(limits.statusFor(k), isNull, reason: k.name);
        expect(limits.statusFor(k, disasterActive: true), isNull, reason: '${k.name} during a disaster');
        expect(limits.cooldownLeft(k), Duration.zero, reason: k.name);
      }
    });

    group('lowMoney', () {
      test('free until one was shown; then exactly 20 s of "loading"', () {
        expect(limits.statusFor(RewardedKind.lowMoney), isNull);
        limits.recordEnded(RewardedKind.lowMoney, shown: true, earned: true);
        expect(limits.statusFor(RewardedKind.lowMoney), RewardedStatus.loading);
        expect(limits.cooldownLeft(RewardedKind.lowMoney), const Duration(seconds: 20));
        advance(const Duration(seconds: 19, milliseconds: 999));
        expect(limits.statusFor(RewardedKind.lowMoney), RewardedStatus.loading);
        expect(limits.cooldownLeft(RewardedKind.lowMoney), const Duration(milliseconds: 1));
        advance(const Duration(milliseconds: 1));
        expect(limits.statusFor(RewardedKind.lowMoney), isNull);
        expect(limits.cooldownLeft(RewardedKind.lowMoney), Duration.zero);
      });

      test('the gap runs from the END of the ad, also when it was closed early; an ad that never showed starts none', () {
        limits.recordEnded(RewardedKind.lowMoney, shown: false, earned: false);
        expect(limits.statusFor(RewardedKind.lowMoney), isNull);
        limits.recordEnded(RewardedKind.lowMoney, shown: true, earned: false);
        expect(limits.statusFor(RewardedKind.lowMoney), RewardedStatus.loading);
      });

      test('never during a disaster: unavailable (hide), also when the gap is over', () {
        expect(limits.statusFor(RewardedKind.lowMoney, disasterActive: true), RewardedStatus.unavailable);
        limits.recordEnded(RewardedKind.lowMoney, shown: true, earned: true);
        expect(limits.statusFor(RewardedKind.lowMoney, disasterActive: true), RewardedStatus.unavailable);
        advance(const Duration(seconds: 60));
        expect(limits.statusFor(RewardedKind.lowMoney, disasterActive: true), RewardedStatus.unavailable);
        expect(limits.statusFor(RewardedKind.lowMoney), isNull);
      });

      test('a clock moved back restarts the gap instead of blocking for the whole shift', () {
        limits.recordEnded(RewardedKind.lowMoney, shown: true, earned: true);
        now = now.subtract(const Duration(hours: 5));
        expect(limits.statusFor(RewardedKind.lowMoney), RewardedStatus.loading);
        advance(const Duration(seconds: 20));
        expect(limits.statusFor(RewardedKind.lowMoney), isNull);
      });
    });

    group('halfPriceUpgrade', () {
      void earn() => limits.recordEnded(RewardedKind.halfPriceUpgrade, shown: true, earned: true);

      test('240 s cooldown after an EARNED one; a closed-early ad counts nothing and starts no cooldown', () {
        limits.recordEnded(RewardedKind.halfPriceUpgrade, shown: true, earned: false);
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), isNull);
        expect(limits.halfPriceLeftToday, 8);
        earn();
        expect(limits.halfPriceLeftToday, 7);
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
        advance(const Duration(seconds: 239));
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
        expect(limits.cooldownLeft(RewardedKind.halfPriceUpgrade), const Duration(seconds: 1));
        advance(const Duration(seconds: 1));
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), isNull);
      });

      test('8 per day, then unavailable for the rest of the day (cooldown or not); a new day starts from 8', () {
        for (var i = 0; i < 8; i++) {
          expect(limits.statusFor(RewardedKind.halfPriceUpgrade), isNull, reason: 'use ${i + 1}');
          earn();
          advance(const Duration(seconds: 241));
        }
        expect(limits.halfPriceLeftToday, 0);
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.unavailable);
        advance(const Duration(hours: 5)); // still the same calendar day (9:00 + ~32 min + 5 h)
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.unavailable);
        advance(const Duration(hours: 10)); // next day
        expect(limits.halfPriceLeftToday, 8);
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), isNull);
        earn();
        expect(limits.halfPriceLeftToday, 7);
        expect(limits.counters.halfPriceCount, 1);
        expect(limits.counters.halfPriceDay, '2026-03-11');
      });

      test('the counters are the persistence: restoring them restores count, day and cooldown; onChanged fires', () {
        var saves = 0;
        limits.counters.onChanged = () => saves++;
        earn();
        earn();
        expect(saves, 2);
        final saved = limits.counters.copy();
        expect((saved.halfPriceDay, saved.halfPriceCount), ('2026-03-10', 2));

        advance(const Duration(seconds: 100)); // app restarted 100 s later
        final restored = RewardedLimits(now: () => now, counters: saved);
        expect(restored.halfPriceLeftToday, 6);
        expect(restored.cooldownLeft(RewardedKind.halfPriceUpgrade), const Duration(seconds: 140));
        expect(restored.statusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
      });

      test('a clock moved back restarts the cooldown instead of blocking for the whole shift', () {
        earn();
        now = now.subtract(const Duration(hours: 3));
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
        advance(const Duration(seconds: 240));
        expect(limits.statusFor(RewardedKind.halfPriceUpgrade), isNull);
      });

      test('the day key is year-month-day with zero padding', () {
        expect(RewardedLimits.dayKey(DateTime(2026, 1, 5)), '2026-01-05');
        expect(RewardedLimits.dayKey(DateTime(2026, 12, 31, 23, 59)), '2026-12-31');
      });
    });
  });

  group('service level (FakeAdService on a fake clock)', () {
    late FakeAdClock clock;
    late FakeAdService ads;

    setUp(() {
      clock = FakeAdClock();
      ads = FakeAdService(clock: clock);
    });
    tearDown(() => ads.dispose());

    test('lowMoney: a second one within 20 s is refused (status loading), the other kinds are not held back', () async {
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.ready);
      expect(await ads.showRewarded(RewardedKind.lowMoney), isTrue);
      expect(ads.rewardedShown, 1);

      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.loading);
      expect(ads.rewardedCooldownLeft(RewardedKind.lowMoney), const Duration(seconds: 20));
      expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.ready);
      expect(ads.rewardedStatusFor(RewardedKind.emergencyHelp), RewardedStatus.ready);
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);

      await clock.advance(const Duration(seconds: 19));
      expect(await ads.showRewarded(RewardedKind.lowMoney), isFalse, reason: 'inside the gap');
      expect(ads.rewardedShown, 1, reason: 'refused, nothing shown');
      expect(ads.rewardedCooldownLeft(RewardedKind.lowMoney), const Duration(seconds: 1));

      await clock.advance(const Duration(seconds: 1));
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.ready);
      expect(await ads.showRewarded(RewardedKind.lowMoney), isTrue);
      expect(ads.rewardedShown, 2);
    });

    test('lowMoney: the gap starts when the ad ENDS (a long ad does not eat it)', () async {
      ads.queue(AdScript.earnedThenDismissed(watch: const Duration(seconds: 30)));
      final shown = ads.showRewarded(RewardedKind.lowMoney);
      await clock.advance(const Duration(seconds: 30));
      expect(await shown, isTrue);
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.loading);
      expect(ads.rewardedCooldownLeft(RewardedKind.lowMoney), const Duration(seconds: 20));
    });

    test('lowMoney: an ad that failed to show starts no gap', () async {
      ads.queue(AdScript.failedToShow());
      expect(await ads.showRewarded(RewardedKind.lowMoney), isFalse);
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.ready);
    });

    test('lowMoney: never while a disaster is active (unavailable, refused); emergencyHelp still works; back after it', () async {
      ads.setDisasterActive(true);
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.unavailable);
      expect(await ads.showRewarded(RewardedKind.lowMoney), isFalse);
      expect(ads.rewardedShown, 0);
      expect(ads.rewardedStatusFor(RewardedKind.emergencyHelp), RewardedStatus.ready);
      expect(await ads.showRewarded(RewardedKind.emergencyHelp), isTrue);
      ads.setDisasterActive(false);
      expect(ads.rewardedStatusFor(RewardedKind.lowMoney), RewardedStatus.ready);
      expect(await ads.showRewarded(RewardedKind.lowMoney), isTrue);
    });

    test('halfPriceUpgrade: 240 s cooldown, 8 earned per day, the ninth refused until the next day', () async {
      expect(ads.halfPriceLeftToday, 8);
      for (var i = 0; i < 8; i++) {
        expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.ready, reason: 'use ${i + 1}');
        expect(await ads.showRewarded(RewardedKind.halfPriceUpgrade), isTrue, reason: 'use ${i + 1}');
        expect(ads.halfPriceLeftToday, 7 - i);
        if (i < 7) {
          // inside the cooldown: refused and nothing shown
          expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
          expect(ads.rewardedCooldownLeft(RewardedKind.halfPriceUpgrade), const Duration(seconds: 240));
          await clock.advance(const Duration(seconds: 239));
          final before = ads.rewardedShown;
          expect(await ads.showRewarded(RewardedKind.halfPriceUpgrade), isFalse);
          expect(ads.rewardedShown, before);
          await clock.advance(const Duration(seconds: 1));
        }
      }
      expect(ads.counters.halfPriceCount, 8);
      expect(ads.rewardedShown, 8);

      await clock.advance(const Duration(minutes: 10)); // cooldown long over, same day
      expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.unavailable, reason: 'hide for today');
      expect(await ads.showRewarded(RewardedKind.halfPriceUpgrade), isFalse);
      expect(ads.rewardedShown, 8);

      await clock.advance(const Duration(days: 1));
      expect(ads.halfPriceLeftToday, 8);
      expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.ready);
      expect(await ads.showRewarded(RewardedKind.halfPriceUpgrade), isTrue);
      expect(ads.halfPriceLeftToday, 7);
    });

    test('halfPriceUpgrade: closed early = nothing counted, no cooldown (declining never blocks play)', () async {
      ads.queue(AdScript.dismissedOnly());
      expect(await ads.showRewarded(RewardedKind.halfPriceUpgrade), isFalse);
      expect(ads.halfPriceLeftToday, 8);
      expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.ready);
    });

    test('halfPriceUpgrade: counters injected from a save survive "a restart" and the UI can persist them', () async {
      var saved = AdCounters();
      final first = FakeAdService(clock: clock, counters: AdCounters(onChanged: () {}));
      first.counters.onChanged = () => saved = first.counters.copy();
      expect(await first.showRewarded(RewardedKind.halfPriceUpgrade), isTrue);
      expect(saved.halfPriceCount, 1);
      first.dispose();

      await clock.advance(const Duration(seconds: 100));
      final second = FakeAdService(clock: clock, counters: saved);
      expect(second.halfPriceLeftToday, 7);
      expect(second.rewardedCooldownLeft(RewardedKind.halfPriceUpgrade), const Duration(seconds: 140));
      expect(second.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
      expect(await second.showRewarded(RewardedKind.halfPriceUpgrade), isFalse);
      second.dispose();
    });

    test('the first-session grace window still wins over every limit', () async {
      final grace = FakeAdService(inGrace: true, clock: clock);
      grace.setDisasterActive(true);
      for (final k in RewardedKind.values) {
        expect(grace.rewardedStatusFor(k), RewardedStatus.grace, reason: k.name);
      }
      grace.dispose();
    });

    test('the fake starts no timer for a gap (a pending timer would fail widget tests)', () async {
      await ads.showRewarded(RewardedKind.lowMoney);
      await ads.showRewarded(RewardedKind.halfPriceUpgrade);
      expect(clock.pendingTimers, 0);
    });
  });

  group('legacy entry points (old UI call sites keep compiling)', () {
    test('FakeAdService keeps its flags and fields; the old offers never show an ad and answer false', () async {
      final ads = FakeAdService(available: true, grantsReward: true, inGrace: false, off: false);
      ads.gate = null;
      expect(
        await ads.maybeOfferRewardedInterstitial(
          prompt: () async => true,
          secondsSinceLastTap: 99,
          dialogOpen: false,
        ),
        isFalse,
      );
      expect(await ads.maybeShowInterstitial(secondsSinceLastTap: 99, dialogOpen: false), isFalse);
      expect(ads.offers, 1);
      expect(ads.interstitialsShown, 0);
      expect(ads.rewardedShown, 0);
      expect(ads.rewardedKinds, isEmpty);
      expect(ads.privacyOptionsRequired, isFalse);
      await ads.showPrivacyOptions();
      await ads.init();
      ads.dispose();
    });

    test('a legacy call is a natural moment: a due forced ad starts through the scheduler, not through the return value', () async {
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true);
      addTearDown(ads.dispose);
      ads.forcedHooks = AdForcedHooks(prompt: () async => true, onRewarded: () {});
      ads.onActivePlaySeconds(300); // 5 min of active play: due, but no moment yet
      await clock.settle();
      expect(ads.interstitialsShown, 0);
      expect(await ads.maybeShowInterstitial(secondsSinceLastTap: 99, dialogOpen: false), isFalse);
      await clock.settle();
      expect(ads.interstitialsShown, 1);
    });

    test('a legacy call with a dialog open or a fresh tap starts nothing', () async {
      final clock = FakeAdClock();
      final ads = FakeAdService(clock: clock, forcedAds: true);
      addTearDown(ads.dispose);
      ads.onActivePlaySeconds(300);
      await ads.maybeShowInterstitial(secondsSinceLastTap: 99, dialogOpen: true);
      await ads.maybeShowInterstitial(secondsSinceLastTap: 1, dialogOpen: false);
      await clock.settle();
      expect(ads.interstitialsShown, 0);
    });

    test('the SDK-free surface is importable from ad_service.dart: AdService, RewardedKind, RewardedStatus, AdCounters', () {
      final AdService ads = FakeAdService();
      expect(ads.rewardedStatusFor(RewardedKind.freeCoins), RewardedStatus.ready);
      expect(ads.counters, isA<AdCounters>());
      expect(AdMoment.values, [
        AdMoment.questClaim,
        AdMoment.upgrade,
        AdMoment.stageChange,
        AdMoment.offlineReturn,
        AdMoment.disasterEnd,
      ]);
      ads.dispose();
    });
  });

  test('a late gate does not leave the gap or the counters half-written', () async {
    final clock = FakeAdClock();
    final ads = FakeAdService(clock: clock)..gate = Completer<void>().future; // never ends
    unawaited(ads.showRewarded(RewardedKind.halfPriceUpgrade));
    await clock.settle();
    expect(ads.rewardedStatusFor(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
    expect(ads.halfPriceLeftToday, 8, reason: 'nothing counted before the ad ended');
    ads.onAppPaused();
    await clock.advance(const Duration(seconds: 3));
    ads.onAppResumed();
    await clock.advance(const Duration(seconds: 8));
    expect(ads.fullScreenAdActive, isFalse);
    expect(ads.halfPriceLeftToday, 8, reason: 'no reward event, so nothing counted');
    ads.dispose();
  });
}
