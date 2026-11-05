import 'dart:async';
import 'ads_hub.dart';

/// D33 (G11f): the interstitial after a match. [afterResult] is called when the player leaves a result screen (continue /
/// home); it waits the 3 seconds since the last tap, gives up when a new match has opened meanwhile (never in a match), and
/// then lets the ad service decide (240 s since any full-screen ad, alternation, declines, retry - see AdScheduler).
class ResultLeaveAds {
  ResultLeaveAds._();

  static int _matches = 0;

  /// Tests set this to zero.
  static Duration delay = const Duration(seconds: 3);

  /// A match screen opened / closed (an interstitial never starts while one is open).
  static void matchOpened() => _matches++;
  static void matchClosed() => _matches = _matches > 0 ? _matches - 1 : 0;
  static bool get matchOpen => _matches > 0;

  static Future<void> afterResult() async {
    await Future<void>.delayed(delay);
    if (matchOpen) return;
    await AdsHub.service.onResultLeave(secondsSinceLastTap: delay.inMilliseconds / 1000.0, dialogOpen: false);
  }
}
