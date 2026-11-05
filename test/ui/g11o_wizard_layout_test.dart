import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';

/// G11o: the setup wizard fits every screen. On the mandatory lab step the left panel takes the room between the top row and the banner,
/// what it says scrolls, and the two buttons (borrow by an ad, Start) stay pinned inside the visible area - Start whole, tappable, and clear
/// of the banner and of the Back button. Every other step renders without overflow on the same sizes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
    ProgressService.instance.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    AdsHub.service = FakeAdService(grantsReward: true);
  });

  tearDown(() => AdsHub.service = FakeAdService());

  void size(WidgetTester tester, double w, double h) {
    tester.view.physicalSize = Size(w, h);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> pumpWizard(WidgetTester tester, {void Function(NewGameConfig)? openMatch, String lang = 'en'}) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NewGameScreen(seed: 5, openMatch: openMatch),
    ));
    await tester.pump();
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('setup_next')));
    await tester.pump();
  }

  for (final (w, h) in [(800.0, 450.0), (1140.0, 540.0), (1280.0, 720.0)]) {
    for (final lang in ['en', 'ar']) {
      testWidgets('lab step at ${w.toInt()} x ${h.toInt()} ($lang): Start is whole, tappable and clear of the banner and of Back', (tester) async {
        size(tester, w, h);
        WidgetController.hitTestWarningShouldBeFatal = true;
        addTearDown(() => WidgetController.hitTestWarningShouldBeFatal = false);
        NewGameConfig? opened;
        await pumpWizard(tester, openMatch: (c) => opened = c, lang: lang);
        for (var i = 0; i < 4; i++) {
          await next(tester);
        }
        expect(find.byKey(const Key('lab_board')), findsOneWidget);
        final screen = Rect.fromLTWH(0, 0, w, h);
        final start = tester.getRect(find.byKey(const Key('setup_start')));
        final banner = tester.getRect(find.byKey(const Key('banner_slot')));
        final back = tester.getRect(find.byKey(const Key('setup_back')));
        final borrow = tester.getRect(find.byKey(const Key('lab_borrow_ad')));
        expect(screen.contains(start.topLeft) && screen.contains(start.bottomRight), isTrue, reason: 'Start is whole on screen: $start');
        expect(start.bottom, lessThanOrEqualTo(banner.top), reason: 'above the banner');
        expect(start.overlaps(back), isFalse, reason: 'clear of Back');
        expect(borrow.bottom, lessThanOrEqualTo(start.top), reason: 'the borrow button is above Start, both inside the panel');
        expect(borrow.top, greaterThanOrEqualTo(0));
        // the panel never reaches under the banner
        expect(tester.getRect(find.byKey(const Key('lab_board'))).bottom, lessThanOrEqualTo(banner.top + 0.5));
        // the text of the panel scrolls (it exists and is a scroll view)
        expect(find.byKey(const Key('lab_panel_scroll')), findsOneWidget);
        await tester.tap(find.byKey(const Key('setup_start')));
        await tester.pump();
        expect(opened, isNotNull, reason: 'a tap on Start starts the match');
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  for (final (w, h) in [(640.0, 360.0), (800.0, 450.0), (1140.0, 540.0), (1280.0, 720.0)]) {
    testWidgets('every step renders without overflow at ${w.toInt()} x ${h.toInt()}', (tester) async {
      size(tester, w, h);
      await ProgressService.instance.unlockEverythingForTests(
        [for (final t in GameRepository.instance.aiTypes) t['id'] as String],
        [for (final o in GameRepository.instance.labOptions) o['id'] as String],
      );
      await pumpWizard(tester, openMatch: (_) {});
      for (var i = 0; i < 4; i++) {
        expect(tester.takeException(), isNull, reason: 'step $i');
        await next(tester);
      }
      expect(tester.takeException(), isNull, reason: 'lab');
      // the lab with a long description chosen must not push the buttons off
      await tester.tap(find.byKey(const Key('lab_slot_shield')));
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
