import 'ad_service.dart';

/// The one [AdService] the whole game uses. `main.dart` installs the AdMob service on Android (test units unless live
/// mode is explicitly enabled); everywhere else, and in tests, it stays a [FakeAdService] that tests configure.
/// Every rewarded button goes through `MatchController.watchAdFor` -> `service.showRewarded` -> AdFlow, so a reward is
/// only granted after the ad completed.
class AdsHub {
  AdsHub._();

  static AdService service = FakeAdService();
}
