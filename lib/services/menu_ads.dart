import '../ads/first_ad_notice.dart';
import '../ads/ad_service.dart';
import '../ads/ads_hub.dart';
import 'progress_service.dart';

/// What came of a rewarded ad started outside a match (menus, lab, progress, wizard, end screen).
enum MenuAdResult {
  /// The ad was watched to the end: the caller grants its reward.
  granted,

  /// Closed early / failed / nothing to show: nothing is granted or consumed.
  notEarned,

  /// Not started: the 16 rewarded ads of the day are used up.
  dayCap,
}

/// Rewarded ads outside a match (docs/G11_SPEC.md 6, placements 3, 12-16): one at a time through the shared ad service, counted
/// against the daily 16 only, and the reward is the caller's to give after [MenuAdResult.granted].
class MenuAds {
  MenuAds._();

  static bool _busy = false;

  /// An ad is on screen right now.
  static bool get busy => _busy;

  /// Whether a menu ad may start now (daily budget left and none running).
  static bool get available => !_busy && ProgressService.instance.dailyAdsLeft() > 0;

  static Future<MenuAdResult> run() async {
    if (_busy) return MenuAdResult.notEarned;
    if (ProgressService.instance.dailyAdsLeft() <= 0) return MenuAdResult.dayCap;
    _busy = true;
    var earned = false;
    try {
      await FirstAdNotice.ensure(); // G17: once in the player's life, before the first rewarded ad
      earned = await AdsHub.service.showRewarded(RewardedKind.matchHook);
    } catch (_) {
      earned = false;
    } finally {
      _busy = false;
    }
    if (!earned) return MenuAdResult.notEarned;
    ProgressService.instance.countRewardedToday();
    return MenuAdResult.granted;
  }
}
