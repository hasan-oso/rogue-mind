import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/src/ump/user_messaging_codec.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/admob_ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/config/ads_config.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/screens/settings_screen.dart';

/// G15: the consent (UMP) flow of the real service, with the native side simulated on the plugin's channel. What the SDK decides
/// by itself (EEA / UK: form shown; elsewhere: nothing) is simulated by the native answers; what is OURS is checked here: the form
/// is always requested through `loadAndShowConsentFormIfRequired` (so the SDK can show it where the law needs it), the debug
/// geography and the stored-consent reset are OFF in every normal build, a refusal never stops the game, and the Settings
/// "Privacy options" entry appears only where the SDK says it is required.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channelName = 'plugins.flutter.io/google_mobile_ads/ump';
  final channel = MethodChannel(channelName, StandardMethodCodec(UserMessagingCodec()));
  late List<String> calls;
  late List<MethodCall> raw;

  /// [canRequest]: what `canRequestAds` answers after the form (false = the player refused everything).
  /// [privacyRequired]: the privacy-options requirement status (EEA / UK = required).
  void native({required bool canRequest, required bool privacyRequired, bool formThrows = false}) {
    calls = [];
    raw = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method.split('#').last);
      raw.add(call);
      switch (call.method) {
        case 'UserMessagingPlatform#loadAndShowConsentFormIfRequired':
          if (formThrows) throw PlatformException(code: '3', message: 'form failed');
          return null; // the player answered (or nothing was needed): the form is dismissed
        case 'ConsentInformation#canRequestAds':
          return canRequest;
        case 'ConsentInformation#getPrivacyOptionsRequirementStatus':
          return privacyRequired ? 1 : 0;
        default:
          return null;
      }
    });
  }

  setUpAll(() async {
    // the mobile-ads channel itself (no native side here): every call answers null, so the SDK start is "not ready" (a clean no-ads state)
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('plugins.flutter.io/google_mobile_ads'), (call) async => null);
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    await ProgressService.instance.init();
    AudioService.instance.sfxEnabled = false;
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
    AdsHub.service = FakeAdService();
  });

  test('normal builds: no debug geography and no stored-consent reset (the debug switches are off)', () async {
    expect(AdsConfig.umpDebugEea, isFalse);
    expect(AdsConfig.umpTestDevice, isEmpty);
    native(canRequest: true, privacyRequired: false);
    final s = AdMobAdService();
    await s.init();
    expect(calls, isNot(contains('reset')), reason: 'the stored consent is never wiped in a real build');
    final update = raw.firstWhere((c) => c.method == 'ConsentInformation#requestConsentInfoUpdate');
    final params = (update.arguments as Map)['params'];
    expect(params.consentDebugSettings, isNull, reason: 'no simulated geography: the SDK uses the real one');
    s.dispose();
  });

  test('the form is requested through load-and-show-if-required after the info update (it appears only where the SDK says so)', () async {
    native(canRequest: true, privacyRequired: true); // an EEA player
    final s = AdMobAdService();
    await s.init();
    expect(calls.indexOf('requestConsentInfoUpdate'), lessThan(calls.indexOf('loadAndShowConsentFormIfRequired')));
    expect(calls.indexOf('loadAndShowConsentFormIfRequired'), lessThan(calls.indexOf('canRequestAds')), reason: 'consent is read after the player answered');
    expect(s.privacyOptionsRequired, isTrue);
    s.dispose();
  });

  test('outside the EEA: nothing is required, no privacy-options entry, and init ends', () async {
    native(canRequest: true, privacyRequired: false);
    final s = AdMobAdService();
    await s.init();
    expect(s.privacyOptionsRequired, isFalse);
    s.dispose();
  });

  test('consent refused: init ends, the game is not blocked, ads stay off with the reason "no consent"', () async {
    native(canRequest: false, privacyRequired: true);
    final s = AdMobAdService();
    await s.init().timeout(const Duration(seconds: 5)); // it ends: nothing waits for a "yes"
    expect(s.rewardedStatusFor(RewardedKind.matchHook), RewardedStatus.unavailable, reason: 'rewarded buttons say "no ad available", the match plays on');
    expect(s.rewardedAvailable, isFalse);
    expect(s.bannerStatus.state, BannerState.notRequested);
    s.dispose();
  });

  test('a consent form that fails to load never blocks: init ends', () async {
    native(canRequest: true, privacyRequired: false, formThrows: true);
    final s = AdMobAdService();
    await s.init().timeout(const Duration(seconds: 5));
    s.dispose();
  });

  testWidgets('Settings: the privacy-options entry shows where required and opens the form; hidden elsewhere', (tester) async {
    tester.view.physicalSize = const Size(1140, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final fake = _PrivacyFake(required: false);
    AdsHub.service = fake;
    Widget app() => MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const SettingsScreen(),
        );
    await tester.pumpWidget(app());
    await tester.pump();
    expect(find.byKey(const Key('settings_privacy_options')), findsNothing);

    fake.required = true;
    fake.refresh();
    await tester.pump();
    expect(find.byKey(const Key('settings_privacy_options')), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings_privacy_options')));
    await tester.pump();
    expect(fake.optionsShown, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a tester package has no "unlock everything" button (a development build only)', (tester) async {
    tester.view.physicalSize = const Size(1140, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    AdsHub.service = FakeAdService();
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsScreen(),
    ));
    await tester.pump();
    expect(find.byKey(const Key('settings_unlock_all')), findsNothing);
    expect(find.byKey(const Key('settings_banner_status')), findsOneWidget, reason: 'the banner status line stays in test builds');
    await tester.pumpWidget(const SizedBox());
  });
}

class _PrivacyFake extends FakeAdService {
  _PrivacyFake({required this.required});
  bool required;
  int optionsShown = 0;

  @override
  bool get privacyOptionsRequired => required;

  @override
  Future<void> showPrivacyOptions() async => optionsShown++;
}
