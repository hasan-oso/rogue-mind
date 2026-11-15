import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Immersive full screen on every screen (G10): the status and navigation bars stay hidden and come back for a moment
/// with an edge swipe (`SystemUiMode.immersiveSticky`). Android drops this mode when another window takes the screen
/// (a full-screen ad, the keyboard, a dialog of the system, returning from the background), so it is applied again
/// when the app resumes, when the window metrics change, when the system bars show up, and after every ad.
class Immersive with WidgetsBindingObserver {
  Immersive._();

  static final Immersive instance = Immersive._();
  static bool _started = false;
  static Timer? _later;

  /// Applies the mode now and keeps it applied. Safe to call more than once.
  static Future<void> start() async {
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addObserver(instance);
      // the bars that appear with an edge swipe hide again by themselves; if the system shows them for another
      // reason (a dialog), take the mode back shortly after
      SystemChrome.setSystemUIChangeCallback((visible) async {
        if (visible) reapplyLater();
      });
    }
    await apply();
  }

  static Future<void> apply() => SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);

  /// Stops observing and cancels the pending re-apply (tests only).
  @visibleForTesting
  static void reset() {
    _later?.cancel();
    _later = null;
    if (_started) WidgetsBinding.instance.removeObserver(instance);
    _started = false;
  }

  /// Re-applies after a short delay (the window needs a moment to settle after an ad or a resume).
  static void reapplyLater([Duration delay = const Duration(milliseconds: 600)]) {
    _later?.cancel();
    _later = Timer(delay, () {
      apply();
    });
  }

  static Timer? _later2;

  /// G18: after ANY ad closes: the full screen and the hidden system buttons come back at once, again when the ad's window has settled,
  /// and once more late (some devices bring the bars back a second after the ad).
  static void afterAd() {
    apply();
    reapplyLater(const Duration(milliseconds: 300));
    _later2?.cancel();
    _later2 = Timer(const Duration(milliseconds: 1500), () {
      apply();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      apply();
      reapplyLater(const Duration(milliseconds: 400));
    }
  }

  @override
  void didChangeMetrics() => reapplyLater();
}
