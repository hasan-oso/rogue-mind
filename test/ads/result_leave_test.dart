import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ads/ad_flow.dart';
import 'package:zerooversight/ads/ad_scheduler.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/config/ads_config.dart';

/// G11f / D33: the interstitial comes only when a result screen is left - never earlier than 240 s after any other full-screen
/// ad, 3 s after the last tap, alternating plain / rewarded (with a pre-screen), plain after two declines, 60 s retry on a
/// load failure, and nothing in the first-session grace.
void main() {
  late FakeAdClock clock;
  late FakeAdService ads;
  var prompts = 0;
  var rewards = 0;
  var accept = true;

  setUp(() {
    clock = FakeAdClock();
    ads = FakeAdService(clock: clock, forcedAds: true);
    prompts = 0;
    rewards = 0;
    accept = true;
    ads.forcedHooks = AdForcedHooks(
      prompt: () async {
        prompts++;
        return accept;
      },
      onRewarded: () => rewards++,
    );
  });

  Future<void> leave({double tap = 3, bool dialog = false}) async {
    await ads.onResultLeave(secondsSinceLastTap: tap, dialogOpen: dialog);
    await clock.settle();
  }

  Future<void> wait(Duration d) => clock.advance(d);

  test('the first result leave shows a plain interstitial', () async {
    await leave();
    expect(ads.interstitialsShown, 1);
    expect(ads.rewardedInterstitialsShown, 0);
    expect(prompts, 0);
  });

  test('nothing within 3 seconds of the last tap, nothing while a dialog is open', () async {
    await leave(tap: 2.9);
    expect(ads.interstitialsShown, 0);
    await leave(dialog: true);
    expect(ads.interstitialsShown, 0);
    await leave(tap: 3);
    expect(ads.interstitialsShown, 1);
  });

  test('never within 240 s of another full-screen ad; free again at 240 s', () async {
    await leave();
    expect(ads.interstitialsShown + ads.rewardedInterstitialsShown, 1);
    await wait(const Duration(seconds: 239));
    await leave();
    expect(ads.interstitialsShown + ads.rewardedInterstitialsShown, 1, reason: '239 s is too soon');
    await wait(const Duration(seconds: 2));
    await leave();
    expect(ads.interstitialsShown + ads.rewardedInterstitialsShown, 2);
  });

  test('a rewarded button ad counts as a full-screen ad: the interstitial skips 240 s after it', () async {
    expect(await ads.showRewarded(RewardedKind.matchHook), isTrue);
    await clock.settle();
    await wait(const Duration(seconds: 100));
    await leave();
    expect(ads.interstitialsShown, 0, reason: 'a rewarded ad was shown 100 s ago');
    await wait(const Duration(seconds: 141));
    await leave();
    expect(ads.interstitialsShown, 1);
  });

  test('the formats alternate: plain, then a rewarded interstitial behind its pre-screen, then plain', () async {
    await leave();
    expect(ads.interstitialsShown, 1);
    await wait(const Duration(seconds: 241));
    await leave();
    expect(prompts, 1);
    expect(ads.rewardedInterstitialsShown, 1);
    expect(rewards, 1, reason: 'watched to the end: the reward is paid once');
    await wait(const Duration(seconds: 241));
    await leave();
    expect(ads.interstitialsShown, 2);
  });

  test('"No thanks" shows nothing and pays nothing; two refusals in a row make the next one a plain interstitial', () async {
    accept = false;
    await leave(); // plain
    await wait(const Duration(seconds: 241));
    await leave(); // rewarded slot: declined
    expect(prompts, 1);
    expect(ads.rewardedInterstitialsShown, 0);
    expect(rewards, 0);
    await wait(const Duration(seconds: 1)); // the decline itself starts no gap: the next leave may offer again at once
    await leave(); // plain slot
    expect(ads.interstitialsShown, 2);
    await wait(const Duration(seconds: 241));
    await leave(); // rewarded slot: declined again
    expect(prompts, 2);
    expect(ads.scheduler.declinesInRow, 2);
    await wait(const Duration(seconds: 1));
    await leave(); // plain slot
    await wait(const Duration(seconds: 241));
    await leave(); // would be rewarded, but two refusals made it plain
    expect(prompts, 2, reason: 'no third pre-screen');
    expect(ads.interstitialsShown, 4);
  });

  test('a failed load is postponed 60 s silently and then tried again', () async {
    ads.forcedLoaded[ForcedKind.interstitial] = false;
    await leave();
    expect(ads.interstitialsShown, 0);
    ads.forcedLoaded[ForcedKind.interstitial] = true;
    await wait(const Duration(seconds: 59));
    await leave();
    expect(ads.interstitialsShown, 0, reason: 'still inside the 60 s postpone');
    await wait(const Duration(seconds: 2));
    await leave();
    expect(ads.interstitialsShown, 1);
  });

  test('no ad in the first-session grace window', () async {
    final g = FakeAdService(clock: clock, forcedAds: true, inGrace: true);
    await g.onResultLeave(secondsSinceLastTap: 5, dialogOpen: false);
    expect(g.interstitialsShown, 0);
  });

  test('without forced ads (every ordinary test) the call does nothing', () async {
    final plain = FakeAdService(clock: clock);
    await plain.onResultLeave(secondsSinceLastTap: 5, dialogOpen: false);
    expect(plain.interstitialsShown, 0);
  });

  test('the 240 s gap in code equals interstitial.minGapSec of data/ads_config.json', () {
    final cfg = jsonDecode(File('data/ads_config.json').readAsStringSync()) as Map<String, dynamic>;
    final i = cfg['interstitial'] as Map<String, dynamic>;
    expect(AdsConfig.resultLeaveGapSec, i['minGapSec']);
    expect(AdsConfig.minSecondsSinceTap, i['minSecSinceLastTap']);
    expect(AdsConfig.loadFailurePostponeSec, i['loadFailRetrySec']);
    expect(AdsConfig.declinesBeforePlain, i['rewardedInterstitialDeclineFallbackAfter']);
    expect(i['placement'], 'after_result_only');
  });
}
