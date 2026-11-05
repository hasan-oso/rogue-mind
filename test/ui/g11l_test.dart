import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11l: the match layout like the reference. From the top: ONE slim row (news ticker, day, speed, points), the map, the three-cell
/// info strip, and the bottom row [AI / control | banner | world] as tall as the banner. The banner keeps its place and its loaded ad
/// while a window opens over it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  late FakeAdService ads;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
    ProgressService.instance.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    ads = FakeAdService(grantsReward: true);
    AdsHub.service = ads;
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

  Widget app(Widget home, {String lang = 'en'}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  MatchController make(String scenario) {
    final config = scenario == 'free_rogue'
        ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42')
        : (scenario == 'free_rescuer' ? NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1') : null);
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 7, config: config)..init();
    c.setSpeed(0);
    if (config != null) c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> pumpMatch(WidgetTester tester, MatchController c) async {
    await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
    await frames(tester);
  }

  Rect r(WidgetTester tester, String key) => tester.getRect(find.byKey(Key(key)));

  group('the match layout', () {
    for (final (w, h) in [(1280.0, 720.0), (1140.0, 540.0), (960.0, 450.0)]) {
      for (final scenario in ['free_rogue', 'free_rescuer', 's1_first_signal']) {
        testWidgets('$scenario at ${w.toInt()} x ${h.toInt()}: slim bars, banner between the buttons, the map takes 70% or more', (tester) async {
          size(tester, w, h);
          final c = make(scenario);
          await pumpMatch(tester, c);
          final top = r(tester, 'match_top_bar');
          final strip = r(tester, 'info_strip');
          final row = r(tester, 'bottom_row');
          final map = tester.getRect(find.byType(WorldMapWidget));
          expect(top.height, lessThanOrEqualTo(56), reason: 'the top row is one slim row');
          expect(strip.height, lessThanOrEqualTo(44), reason: 'the info strip');
          expect(row.height, lessThanOrEqualTo(64), reason: 'the bottom row is as tall as the banner');
          // stacked with nothing between them: top row, map, strip, bottom row
          expect(top.top, 0);
          expect(map.top, closeTo(top.bottom, 0.5));
          expect(map.bottom, closeTo(strip.top, 0.5));
          expect(strip.bottom, closeTo(row.top, 0.5));
          expect(row.bottom, closeTo(h, 0.5));
          expect(map.height / h, greaterThanOrEqualTo(0.70), reason: 'the map is ${(map.height / h * 100).toStringAsFixed(1)}% of the screen');
          // the ticker, the day, the speed and the points are all in the top row
          expect(find.descendant(of: find.byKey(const Key('match_top_bar')), matching: find.byKey(const Key('btn_newslog'))), findsOneWidget);
          for (final k in ['topbar_day', 'speed_2', 'topbar_points']) {
            expect(top.contains(tester.getCenter(find.byKey(Key(k)))), isTrue, reason: k);
          }
          // the bottom row: [button | banner | world] with 8 dp or more between the banner and each button
          final left = scenario == 's1_first_signal' ? 'btn_abilities' : 'btn_ai';
          final banner = r(tester, 'test_banner');
          final a = r(tester, left);
          final wd = r(tester, 'btn_world');
          expect(a.right + 8, lessThanOrEqualTo(banner.left), reason: '$left to the banner');
          expect(banner.right + 8, lessThanOrEqualTo(wd.left), reason: 'the banner to the world button');
          expect(banner.height, lessThanOrEqualTo(row.height));
          for (final b in [a, banner, wd]) {
            expect(row.contains(b.center), isTrue);
          }
          // nothing in the reserved space says "ad" (no text): the empty slot is as big as the loaded one
          expect(find.descendant(of: find.byKey(const Key('banner_slot')), matching: find.byType(Text)), findsNothing);
          // the strip's three cells
          for (final k in scenario == 'free_rescuer' ? ['cell_investigated', 'cell_selected', 'cell_isolated'] : ['cell_breached', 'cell_selected', 'cell_contained']) {
            expect(strip.contains(tester.getCenter(find.byKey(Key(k)))), isTrue, reason: k);
          }
          if (scenario == 's1_first_signal') expect(find.byKey(const Key('btn_adversary')), findsOneWidget);
          c.setSpeed(0);
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  });

  group('the banner', () {
    testWidgets('it is hidden while a window is open, back on closing it, and the view is created only once', (tester) async {
      size(tester, 1140, 540);
      final c = make('free_rogue');
      await pumpMatch(tester, c);
      expect(find.byKey(const Key('test_banner')), findsOneWidget);
      expect(ads.bannerLoads, 1);
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.byKey(const Key('btn_world')));
        await frames(tester);
        expect(find.byKey(const Key('test_banner')), findsNothing, reason: 'a window is open: the ad is not drawn over it');
        Navigator.of(tester.element(find.byType(MatchScreen))).pop();
        await frames(tester);
        expect(find.byKey(const Key('test_banner')), findsOneWidget, reason: 'closed: back at once');
      }
      expect(ads.bannerLoads, 1, reason: 'opening and closing windows must not restart the ad (that is what kept it from ever loading on the phone)');
      c.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
