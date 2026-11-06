import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/screens/settings_screen.dart';

/// G14: the Settings screen of a test build has a banner status line: loaded / failed with the reason / not requested.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    await ProgressService.instance.init();
    AudioService.instance.sfxEnabled = false;
  });

  tearDown(() => AdsHub.service = FakeAdService());

  Future<void> show(WidgetTester tester, String lang) async {
    tester.view.physicalSize = const Size(1140, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const SettingsScreen(),
    ));
    await tester.pump();
  }

  String line(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('settings_banner_status_text'))).data!;

  testWidgets('loaded / failed with the reason / not requested, live, in the three languages', (tester) async {
    final fake = FakeAdService();
    AdsHub.service = fake;
    await show(tester, 'en');
    expect(line(tester), 'Banner: loaded');

    fake.fakeBannerStatus = const BannerStatus(BannerState.failed, 'code 3: No fill');
    fake.refresh();
    await tester.pump();
    expect(line(tester), 'Banner: failed: code 3: No fill');

    fake.fakeBannerStatus = const BannerStatus(BannerState.notRequested, 'SDK starting');
    fake.refresh();
    await tester.pump();
    expect(line(tester), 'Banner: not requested (SDK starting)');
    await tester.pumpWidget(const SizedBox());

    fake.fakeBannerStatus = const BannerStatus(BannerState.loaded);
    await show(tester, 'ar');
    expect(line(tester), 'البانر: محمَّل');
    fake.fakeBannerStatus = const BannerStatus(BannerState.failed, 'x');
    fake.refresh();
    await tester.pump();
    expect(line(tester), 'البانر: فشل: x');
    fake.fakeBannerStatus = const BannerStatus(BannerState.notRequested, 'y');
    fake.refresh();
    await tester.pump();
    expect(line(tester), 'البانر: لم يُطلب (y)');
    await tester.pumpWidget(const SizedBox());
  });
}
