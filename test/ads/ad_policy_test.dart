import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ads/ad_policy.dart';
import 'package:zerooversight/ads/ad_service.dart';

void main() {
  late DateTime clock;
  late AdPolicy policy;

  void advance(int seconds) => clock = clock.add(Duration(seconds: seconds));

  setUp(() {
    clock = DateTime(2026, 1, 1, 12);
    policy = AdPolicy(now: () => clock);
  });

  group('first-session grace', () {
    test('inGrace active for 240 s, while rewarded buttons allowed from minute 0', () {
      policy.startSession(firstSession: true);
      expect(policy.rewardedButtonsAllowed(), isTrue);
      expect(policy.inGrace, isTrue);

      advance(239);
      expect(policy.rewardedButtonsAllowed(), isTrue);
      expect(policy.inGrace, isTrue);

      advance(1);
      expect(policy.rewardedButtonsAllowed(), isTrue);
      expect(policy.inGrace, isFalse);
    });

    test('no grace when it is not the first session', () {
      policy.startSession(firstSession: false);
      expect(policy.rewardedButtonsAllowed(), isTrue);
      expect(policy.graceRemaining(), Duration.zero);
    });

    test('before startSession the session is assumed to be the first (rewarded still allowed)', () {
      expect(policy.rewardedButtonsAllowed(), isTrue);
      expect(policy.inGrace, isTrue);
      advance(240);
      expect(policy.rewardedButtonsAllowed(), isTrue);
      expect(policy.inGrace, isFalse);
    });

    test('graceRemaining counts down', () {
      policy.startSession(firstSession: true);
      advance(40);
      expect(policy.graceRemaining(), const Duration(seconds: 200));
    });

    test('clock moved back does not extend the grace beyond 240 s', () {
      policy.startSession(firstSession: true);
      clock = clock.subtract(const Duration(days: 1));
      expect(policy.graceRemaining(), const Duration(seconds: 240));
      advance(240);
      expect(policy.rewardedButtonsAllowed(), isTrue);
    });
  });

  group('rewarded status (free coins and every other rewarded kind)', () {
    RewardedStatus status({bool usable = true, bool loaded = true, bool busy = false}) =>
        policy.rewardedStatus(adsUsable: usable, adLoaded: loaded, busy: busy);

    test('ready from minute 0 of the first session with an ad loaded', () {
      policy.startSession(firstSession: true);
      expect(status(), RewardedStatus.ready);
      advance(240);
      expect(status(), RewardedStatus.ready);
    });

    test('status reflects state directly without grace period', () {
      policy.startSession(firstSession: true);
      expect(status(usable: false), RewardedStatus.unavailable);
      expect(status(loaded: false), RewardedStatus.loading);
      expect(status(busy: true), RewardedStatus.loading);
    });

    test('ready right away in a later session', () {
      policy.startSession(firstSession: false);
      expect(status(), RewardedStatus.ready);
    });

    test('no ad loaded or another ad in progress = loading; ads that cannot run = unavailable', () {
      policy.startSession(firstSession: false);
      expect(status(loaded: false), RewardedStatus.loading);
      expect(status(busy: true), RewardedStatus.loading);
      expect(status(usable: false, loaded: false), RewardedStatus.unavailable);
    });

    test('asking for the status has no side effects (the rewarded button is never paced)', () {
      policy.startSession(firstSession: false);
      for (var i = 0; i < 5; i++) {
        expect(status(), RewardedStatus.ready);
      }
    });

    test('with a kind, the per-kind limits apply after grace and usability, before inventory', () {
      policy.startSession(firstSession: false);
      RewardedStatus of(RewardedKind k, {bool loaded = true, bool usable = true, bool disaster = false}) =>
          policy.rewardedStatus(adsUsable: usable, adLoaded: loaded, busy: false, kind: k, disasterActive: disaster);

      expect(of(RewardedKind.lowMoney), RewardedStatus.ready);
      expect(of(RewardedKind.lowMoney, disaster: true), RewardedStatus.unavailable);
      expect(of(RewardedKind.emergencyHelp, disaster: true), RewardedStatus.ready);
      expect(of(RewardedKind.freeCoins, disaster: true), RewardedStatus.ready);

      policy.limits.recordEnded(RewardedKind.lowMoney, shown: true, earned: true);
      expect(of(RewardedKind.lowMoney), RewardedStatus.loading);
      expect(of(RewardedKind.lowMoney, usable: false), RewardedStatus.unavailable);
      advance(20);
      expect(of(RewardedKind.lowMoney), RewardedStatus.ready);

      policy.limits.recordEnded(RewardedKind.halfPriceUpgrade, shown: true, earned: true);
      expect(of(RewardedKind.halfPriceUpgrade), RewardedStatus.loading);
      advance(240);
      expect(of(RewardedKind.halfPriceUpgrade), RewardedStatus.ready);
      expect(of(RewardedKind.halfPriceUpgrade, loaded: false), RewardedStatus.loading);
    });

    test('disaster makes lowMoney unavailable without grace period', () {
      policy.startSession(firstSession: true);
      expect(
        policy.rewardedStatus(adsUsable: true, adLoaded: true, busy: false, kind: RewardedKind.lowMoney, disasterActive: true),
        RewardedStatus.unavailable,
      );
    });

    test('the policy owns the limits and the half-price counters (injectable)', () {
      final counters = AdCounters(halfPriceDay: '2026-01-01', halfPriceCount: 8);
      final p = AdPolicy(now: () => clock, counters: counters);
      expect(identical(p.limits.counters, counters), isTrue);
      expect(p.limits.halfPriceLeftToday, 0);
    });

    test('free coins is one more RewardedKind with no pacing of its own', () {
      expect(RewardedKind.values, contains(RewardedKind.freeCoins));
    });
  });
}
