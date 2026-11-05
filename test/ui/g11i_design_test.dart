import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/ads/banner_slot.dart';
import 'package:zerooversight/core/points_scale.dart';
import 'package:zerooversight/core/sizes.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';

import 'lab_test_util.dart';

/// G11i: the banner strip on every screen, the map between the bars, the setup screens and the lab as drawings, the tree that
/// fits its area.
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

  Widget app(Widget home, {String lang = 'en', NavigatorObserver? observer}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  MatchController free(String scenario, {int seed = 7}) {
    final config = scenario == 'free_rogue' ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42') : NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1');
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: seed, config: config)..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  Widget match(MatchController c, {bool learn = false}) => MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false, learn: learn);

  group('the banner strip', () {
    testWidgets('the menu, the setup screen and the match each show the test banner', (tester) async {
      size(tester, 1280, 720);
      await tester.pumpWidget(app(const HomeScreen()));
      await tester.pump();
      expect(find.byKey(const Key('test_banner')), findsOneWidget, reason: 'menu');
      expect(find.byType(BannerSlot), findsOneWidget);
      await tester.pumpWidget(app(const NewGameScreen()));
      await tester.pump();
      expect(find.byKey(const Key('test_banner')), findsOneWidget, reason: 'setup');
      final c = free('free_rogue');
      await tester.pumpWidget(app(match(c)));
      await frames(tester);
      expect(find.byKey(const Key('test_banner')), findsOneWidget, reason: 'match');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('in the match: above the big buttons (8 dp or more from any), under the news ticker, and the map sits between the bars', (tester) async {
      size(tester, 1280, 720);
      for (final scenario in ['free_rogue', 'free_rescuer']) {
        final c = free(scenario);
        await tester.pumpWidget(app(match(c)));
        await frames(tester);
        final banner = tester.getRect(find.byKey(const Key('test_banner')));
        final bar = tester.getRect(find.byKey(const Key('btn_ai'))).expandToInclude(tester.getRect(find.byKey(const Key('btn_world'))));
        expect(banner.bottom, lessThanOrEqualTo(bar.top - AppSizes.bannerGap), reason: '$scenario: 8 dp above the buttons');
        final ticker = tester.getRect(find.byKey(const Key('btn_newslog')));
        expect(ticker.bottom, lessThanOrEqualTo(banner.top - AppSizes.bannerGap), reason: '$scenario: 8 dp under the ticker');
        final map = tester.getRect(find.byType(WorldMapWidget));
        expect(map.bottom, lessThanOrEqualTo(ticker.top), reason: '$scenario: no map under the ticker, the banner or the buttons');
        expect(map.top, greaterThanOrEqualTo(tester.getRect(find.byKey(const Key('match_top_bar'))).bottom), reason: '$scenario: no map under the top bar');
        await tester.pumpWidget(const SizedBox());
      }
    });

    testWidgets('hidden while a window, the pause menu or Learn is open; back when they close', (tester) async {
      size(tester, 1280, 720);
      final c = free('free_rogue');
      await tester.pumpWidget(app(match(c)));
      await frames(tester);
      expect(find.byKey(const Key('test_banner')), findsOneWidget);
      // the pause menu
      await tester.binding.handlePopRoute();
      await frames(tester);
      expect(find.byKey(const Key('pause_card')), findsOneWidget);
      expect(find.byKey(const Key('test_banner')), findsNothing, reason: 'pause menu');
      await tester.tap(find.byKey(const Key('pause_continue')));
      await frames(tester);
      expect(find.byKey(const Key('test_banner')), findsOneWidget, reason: 'back after the pause menu');
      c.setSpeed(0);
      // a full-screen window (the AI screen)
      await tester.tap(find.byKey(const Key('btn_ai')));
      await frames(tester);
      expect(find.byKey(const Key('ai_screen')), findsOneWidget);
      expect(find.byKey(const Key('test_banner')), findsNothing, reason: 'a window');
      await tester.tap(find.byKey(const Key('ai_close')));
      await frames(tester);
      expect(find.byKey(const Key('test_banner')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      // Learn
      final l = free('free_rogue');
      await tester.pumpWidget(app(match(l, learn: true)));
      await frames(tester);
      expect(find.byKey(const Key('test_banner')), findsNothing, reason: 'Learn');
      l.setSpeed(0);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a screen under another one does not show its banner: one banner at a time', (tester) async {
      size(tester, 1280, 720);
      await tester.pumpWidget(app(Builder(
        builder: (ctx) => Scaffold(
          bottomNavigationBar: const BannerSlot(),
          body: ElevatedButton(
            key: const Key('push'),
            onPressed: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const Scaffold(bottomNavigationBar: BannerSlot(), body: SizedBox()))),
            child: const Text('push'),
          ),
        ),
      )));
      await tester.pump();
      expect(find.byKey(const Key('test_banner')), findsOneWidget);
      await tester.tap(find.byKey(const Key('push')));
      await frames(tester);
      expect(find.byKey(const Key('test_banner')), findsOneWidget, reason: 'the page below keeps the space but not the ad');
      expect(find.byType(BannerSlot, skipOffstage: false), findsNWidgets(2));
    });
  });

  group('the map', () {
    Future<Matrix4> pumpMap(WidgetTester tester, double w, double h) async {
      size(tester, w, h);
      final world = GameRepository.instance.regionsRaw;
      await tester.pumpWidget(app(Scaffold(body: SizedBox(width: w, height: h, child: WorldMapWidget(regions: const [], worldData: world, role: 'rogue_ai', bubbles: const [])))));
      await tester.pump();
      return tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).transformationController!.value;
    }

    for (final (w, h) in [(1280.0, 720.0), (800.0, 300.0), (400.0, 800.0), (1280.0, 440.0)]) {
      testWidgets('the smallest zoom fills the area and never shows a void: ${w.toInt()} x ${h.toInt()}', (tester) async {
        final m = await pumpMap(tester, w, h);
        final map = WorldGeometry.size;
        final cover = math.max(w / map.width, h / map.height);
        expect(m.entry(0, 0), closeTo(cover, 1e-6), reason: 'the first view is the smallest zoom: it covers the area');
        final viewer = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
        expect(viewer.minScale, closeTo(cover, 1e-6), reason: 'no zooming out beyond the cover');
        expect(viewer.boundaryMargin, EdgeInsets.zero, reason: 'the view cannot leave the map');
        final tx = m.entry(0, 3), ty = m.entry(1, 3);
        expect(tx, lessThanOrEqualTo(1e-6));
        expect(ty, lessThanOrEqualTo(1e-6));
        expect(tx + map.width * cover, greaterThanOrEqualTo(w - 1e-6), reason: 'the map reaches the right edge');
        expect(ty + map.height * cover, greaterThanOrEqualTo(h - 1e-6), reason: 'the map reaches the bottom edge');
        // anything that shows outside the map is the dark ocean, not a black void
        expect(find.ancestor(of: find.byType(InteractiveViewer), matching: find.byWidgetPredicate((w) => w is ColoredBox && w.color == AppColors.sea)), findsOneWidget);
      });
    }
  });

  group('the setup screens', () {
    Future<void> pumpWizard(WidgetTester tester, {bool unlocked = true}) async {
      size(tester, 1280, 720);
      if (unlocked) {
        await ProgressService.instance.unlockEverythingForTests(
          [for (final t in GameRepository.instance.aiTypes) t['id'] as String],
          [for (final o in GameRepository.instance.labOptions) o['id'] as String],
        );
      }
      await tester.pumpWidget(app(const NewGameScreen(seed: 5)));
      await tester.pump();
    }

    Future<void> next(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('setup_next')));
      await tester.pump();
    }

    testWidgets('role: two big equal cards that fill the width; type: six equal cards in one row; difficulty: three equal cards with three light lines', (tester) async {
      await pumpWizard(tester);
      Rect r(String k) => tester.getRect(find.byKey(Key(k)));
      final a = r('role_rogue'), b = r('role_rescuer');
      expect(a.size, b.size, reason: 'equal cards');
      expect(a.width, greaterThan(400));
      expect(b.right - a.left, greaterThan(1280 * 0.85), reason: 'they fill the screen width');
      await next(tester);
      final ids = [for (final t in GameRepository.instance.aiTypes) t['id'] as String];
      final rects = [for (final id in ids) r('type_$id')];
      expect(rects.length, 6);
      for (final x in rects) {
        expect(x.size, rects.first.size, reason: 'six equal cards');
        expect(x.top, rects.first.top, reason: 'in one row');
      }
      expect(rects.last.right - rects.first.left, greaterThan(1280 * 0.85));
      for (final id in ids) {
        expect(find.descendant(of: find.byKey(Key('type_$id')), matching: find.byType(CustomPaint)), findsWidgets, reason: 'a big icon drawn on a hexagon');
      }
      await next(tester);
      final l = AppLocalizations.of(tester.element(find.byType(NewGameScreen)));
      final d = [r('diff_normal'), r('diff_hard'), r('diff_expert')];
      expect(d[0].size, d[1].size);
      expect(d[1].size, d[2].size);
      for (final s in [l.setupDiffNormalL1, l.setupDiffNormalL2, l.setupDiffNormalL3, l.setupDiffHardL1, l.setupDiffHardL2, l.setupDiffHardL3, l.setupDiffExpertL1, l.setupDiffExpertL2, l.setupDiffExpertL3]) {
        expect(find.text(s), findsOneWidget, reason: s);
      }
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('a locked card shows a lock, its condition and the unlock strip', (tester) async {
      await pumpWizard(tester, unlocked: false);
      final l = AppLocalizations.of(tester.element(find.byType(NewGameScreen)));
      expect(find.text(l.setupLockedRole), findsOneWidget);
      expect(find.byKey(const Key('unlock_ads_role:rescuer')), findsOneWidget);
      await next(tester);
      expect(find.text(l.setupLockedType), findsNWidgets(5), reason: 'five of the six types are locked at the start');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('name: a big centred field, a random button and Next', (tester) async {
      await pumpWizard(tester);
      await next(tester); // type
      await next(tester); // difficulty
      await next(tester); // name
      final field = tester.widget<TextField>(find.byKey(const Key('name_field')));
      expect(field.style!.fontSize, greaterThanOrEqualTo(28));
      expect(field.textAlign, TextAlign.center);
      final fieldRect = tester.getRect(find.byKey(const Key('name_field')));
      expect((fieldRect.center.dx - 640).abs(), lessThan(20), reason: 'in the middle of the screen');
      expect(find.byKey(const Key('name_random')), findsOneWidget);
      await tester.tap(find.byKey(const Key('name_random')));
      await tester.pump();
      expect(tester.widget<TextField>(find.byKey(const Key('name_field'))).controller!.text, isNotEmpty);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('lab: a figure in the middle, five hexagonal slots with +, options with their descriptions on a tap, the icon when filled, discovery % and a big Start', (tester) async {
      await pumpWizard(tester);
      for (var i = 0; i < 3; i++) {
        await next(tester);
      }
      await next(tester); // lab
      expect(find.byKey(const Key('lab_board')), findsOneWidget);
      final slots = GameRepository.instance.labSlots;
      expect(slots.length, 5);
      final board = tester.getRect(find.byKey(const Key('lab_board')));
      for (final s in slots) {
        final slot = find.byKey(Key('lab_slot_${s['id']}'));
        expect(slot, findsOneWidget);
        expect(find.descendant(of: slot, matching: find.byIcon(Icons.add)), findsOneWidget, reason: '${s['id']} is empty: +');
        expect(board.contains(tester.getCenter(slot)), isTrue);
      }
      // nothing is chosen: the lab is fully discovered (everything was unlocked for this test) and says so
      expect(tester.widget<Text>(find.byKey(const Key('lab_discovered'))).data, '100%');
      // a tap on a slot opens its three options with descriptions
      final first = slots.first;
      await tester.tap(find.byKey(Key('lab_slot_${first['id']}')));
      await tester.pump();
      for (final o in (first['options'] as List).cast<Map<String, dynamic>>()) {
        expect(find.byKey(Key('lab_opt_${o['id']}')), findsOneWidget);
        expect(find.text(PointsScale.fillLab((o['description'] as Map)['en'] as String, o, 'rogue_ai')), findsOneWidget, reason: 'the description of ${o['id']}');
      }
      final picked = ((first['options'] as List).first as Map)['id'] as String;
      await tester.tap(find.byKey(Key('lab_opt_$picked')));
      await tester.pump();
      expect(find.byKey(Key('lab_options_${first['id']}')), findsNothing, reason: 'the options close after a pick');
      expect(find.descendant(of: find.byKey(Key('lab_slot_${first['id']}')), matching: find.byIcon(Icons.add)), findsNothing, reason: 'the slot is filled');
      expect(find.byKey(Key('lab_slot_mark_${first['id']}')), findsOneWidget);
      expect(tester.getSize(find.byKey(const Key('setup_start'))).height, greaterThanOrEqualTo(48), reason: 'a big Start button');
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('an option the player does not own cannot be chosen; the discovery percentage counts the owned ones', (tester) async {
      await pumpWizard(tester, unlocked: false);
      for (var i = 0; i < 3; i++) {
        await next(tester);
      }
      await next(tester);
      expect(tester.widget<Text>(find.byKey(const Key('lab_discovered'))).data, '0%');
      await tapLabOption(tester, 'lab_l1');
      expect(find.byKey(const Key('lab_slot_mark_launch')), findsNothing);
      expect(find.byKey(const Key('lab_focus_text')), findsOneWidget, reason: 'the description shows on the right even for a locked option');
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the control tree fits its area', () {
    for (final (w, h) in [(1280.0, 720.0), (900.0, 420.0), (760.0, 360.0)]) {
      testWidgets('no node touches another or the details panel: ${w.toInt()} x ${h.toInt()}', (tester) async {
        size(tester, w, h);
        final c = free('free_rescuer');
        await tester.pumpWidget(app(ControlScreen(controller: c, initialTab: 2)));
        await tester.pump();
        final nodes = [for (final e in find.byWidgetPredicate((x) => x.key.toString().startsWith("[<'node_")).evaluate()) tester.getRect(find.byWidget(e.widget))];
        expect(nodes.length, 15, reason: 'infrastructure, society and response: 5 + 5 + 5');
        for (var i = 0; i < nodes.length; i++) {
          for (var j = i + 1; j < nodes.length; j++) {
            expect(nodes[i].overlaps(nodes[j]), isFalse, reason: 'nodes $i and $j overlap at $w x $h');
          }
        }
        final panel = tester.getRect(find.byKey(const Key('ai_details')));
        final bars = tester.getRect(find.byKey(const Key('rescuer_bars')));
        for (final n in nodes) {
          expect(n.overlaps(panel), isFalse, reason: 'a node under the details panel at $w x $h');
          expect(n.bottom, lessThanOrEqualTo(bars.top + 0.5), reason: 'a node under the bars at $w x $h');
          expect(n.left, greaterThanOrEqualTo(0));
        }
        c.setSpeed(0);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });
}
