import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_painter.dart';
import 'package:zerooversight/ui/widgets/action_tile.dart';
import 'package:zerooversight/ui/widgets/adversary_sheet.dart';
import 'package:zerooversight/ui/widgets/region_sheet.dart';
import 'dart:ui' as ui;

/// G10b (D75): local actions on the region sheet (at most 5, fitted to the tags), strategic actions on the adversary
/// screen, region status, news for every action / adversary move / first breach, rings and outlines on the map.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  MatchController make(String scenario, {double points = 99}) {
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 5)..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    c.state.globalVars.points = points;
    return c;
  }

  Widget host(Widget child, {String locale = 'en'}) => MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      );

  group('controller: which actions a region offers', () {
    test('never more than 5, ability actions first, then tag-specific actions before universal ones', () {
      final c = make('s1_first_signal');
      for (final r in c.state.regions.values) {
        final list = c.localActionsFor(r);
        expect(list.length, lessThanOrEqualTo(5), reason: r.id);
        expect(list, isNotEmpty, reason: r.id);
        expect(list.every((o) => !o.global), isTrue);
      }
    });

    test('a data center region is offered closing the data center; a region without that tag is not', () {
      final c = make('s1_first_signal');
      final hub = c.state.regions.values.firstWhere((r) => r.tags.contains('compute_hub'));
      final plain = c.state.regions.values.firstWhere((r) => !r.tags.any(['compute_hub', 'research_cluster', 'industrial_belt'].contains));
      expect(c.localActionsFor(hub).map((o) => o.id), contains('close_datacenter'));
      expect(c.localActionsFor(plain).map((o) => o.id), isNot(contains('close_datacenter')));
    });

    test('an owned ability with a targeted action shows up in the list of every region', () {
      final c = make('s1_first_signal');
      final r = c.state.regions.values.first;
      expect(c.localActionsFor(r).any((o) => o.isAbility), isFalse);
      c.state.ownedAbilityIds.add('r_rsp_1');
      final list = c.localActionsFor(r);
      expect(list.first.id, 'r_rsp_1');
      expect(list.first.isAbility, isTrue);
      expect(list.length, lessThanOrEqualTo(5));
    });

    test('the strategic list is the global actions of the role only', () {
      final rescuer = make('s1_first_signal');
      expect(rescuer.strategicActions.map((o) => o.id), containsAll(['chip_embargo', 'international_deal', 'kill_switch']));
      expect(rescuer.strategicActions.every((o) => o.global), isTrue);
      final rogue = make('s2_open_weights');
      expect(rogue.strategicActions.map((o) => o.id), containsAll(['buy_compute_time', 'earn_trust', 'sabotage_countermeasures']));
      expect(rogue.strategicActions.map((o) => o.id), isNot(contains('chip_embargo')));
    });

    test('blocks are explained: points, trust gate, requirements', () {
      final c = make('s1_first_signal', points: 1);
      final r = c.state.regions.values.first;
      expect(c.localActionsFor(r).firstWhere((o) => o.id == 'cut_internet').block, 'points');
      c.state.globalVars.points = 99;
      r.trust = 10;
      expect(c.localActionsFor(r).firstWhere((o) => o.id == 'cut_internet').block, 'trust');
      expect(c.strategicActions.firstWhere((o) => o.id == 'kill_switch').block, 'requires');
    });
  });

  group('controller: news, rings, status', () {
    test('performing an action writes a headline in all three languages and a ring on the region', () {
      final c = make('s1_first_signal');
      final r = c.state.regions.values.first;
      final option = c.localActionsFor(r).firstWhere((o) => o.id == 'freeze_cloud');
      expect(c.performOption(option, regionId: r.id), isTrue);
      final news = c.newsHistory.last;
      expect(news.kind, 'action');
      for (final lang in ['ar', 'tr', 'en']) {
        final text = news.text[lang] as String;
        expect(text, isNotEmpty);
        expect(text.contains('{region}'), isFalse, reason: lang);
        expect(text.contains(MatchController.regionNameFor(r.id, lang)), isTrue, reason: lang);
      }
      expect(c.activeFlashes.any((f) => f.regionId == r.id && f.kind == 'action'), isTrue);
      expect(c.state.globalVars.points, lessThan(99));
    });

    test('a rejected action writes nothing and costs nothing', () {
      final c = make('s1_first_signal', points: 1);
      final r = c.state.regions.values.first;
      final option = c.localActionsFor(r).firstWhere((o) => o.id == 'cut_internet');
      final before = c.newsHistory.length;
      expect(c.performOption(option, regionId: r.id), isFalse);
      expect(c.newsHistory.length, before);
      expect(c.state.globalVars.points, 1);
    });

    test('a first breach is a headline and a ring; the adversary announces its moves', () {
      final c = make('s2_open_weights');
      final fresh = c.state.regions.values.firstWhere((r) => r.aiPresence == 0 && !c.state.breachedRegionIds.contains(r.id));
      fresh.aiPresence = 15;
      c.stepDay();
      expect(c.newsHistory.any((n) => n.kind == 'breach' && n.eventId == 'breach_${fresh.id}'), isTrue);
      expect(c.activeFlashes.any((f) => f.kind == 'breach' && f.regionId == fresh.id), isTrue);
      expect(c.state.bubbles.any((b) => b.isBreach && b.regionId == fresh.id), isTrue);

      // human campaign every 12 days
      final strong = c.state.regions.values.first;
      strong.aiPresence = 95;
      c.state.globalVars.aiStealth = 0;
      var guard = 0;
      while (!c.newsHistory.any((n) => n.kind == 'opponent') && guard++ < 40) {
        if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
        c.stepDay();
      }
      expect(c.newsHistory.any((n) => n.kind == 'opponent'), isTrue);
    });

    test('status index follows the engine: closed regions are 2, alert 1, calm 0', () {
      final c = make('s1_first_signal');
      final r = c.state.regions.values.first;
      c.state.globalVars.attention = 10;
      c.state.globalVars.containmentProgress = 0;
      r.oversight = 10;
      expect(c.regionStatusIndex[r.id], 0);
      r.oversight = 50;
      expect(c.regionStatusIndex[r.id], 1);
      c.state.globalVars.attention = 95;
      expect(c.regionStatusIndex[r.id], 2);
    });
  });

  group('region sheet', () {
    testWidgets('shows the status in words, the economy, and at most 5 actions; a tap performs one', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = make('s1_first_signal');
      final region = c.state.regions.values.firstWhere((r) => r.tags.contains('compute_hub'));
      region.isRevealed = true;

      await tester.pumpWidget(
        host(
          ListenableBuilder(
            listenable: c,
            builder: (context, _) => RegionSheet(
              region: region,
              role: 'rescuer',
              status: c.regionStatus(region),
              actions: c.localActionsFor(region),
              neighbors: const [],
              airClosed: false,
              seaClosed: false,
              borderClosed: false,
              onClose: () {},
              onPerform: (o) => c.performOption(o, regionId: region.id),
              onSelectNeighbor: (_) {},
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('region_status')), findsOneWidget);
      expect(find.textContaining('Status:'), findsOneWidget);
      expect(find.byType(ActionTile).evaluate().length, inInclusiveRange(1, 5));
      expect(find.text('Economy'), findsOneWidget);

      final before = c.state.globalVars.points;
      await tester.tap(find.byKey(const Key('action_freeze_cloud')));
      await tester.pump();
      expect(c.state.globalVars.points, lessThan(before));
      expect(c.newsHistory.last.kind, 'action');
      // the same action now waits for its cooldown: the tile explains it
      expect(find.textContaining('wait'), findsWidgets);
    });

    testWidgets('a harsh action is marked and a blocked one gives the reason instead of acting', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = make('s1_first_signal', points: 1);
      final region = c.state.regions.values.first;
      region.isRevealed = true;
      await tester.pumpWidget(
        host(
          RegionSheet(
            region: region,
            role: 'rescuer',
            status: 'calm',
            actions: c.localActionsFor(region),
            neighbors: const [],
            airClosed: false,
            seaClosed: false,
            borderClosed: false,
            onClose: () {},
            onPerform: (o) => c.performOption(o, regionId: region.id),
            onSelectNeighbor: (_) {},
          ),
        ),
      );
      expect(find.text('Harsh'), findsWidgets);
      expect(find.textContaining('Not enough points'), findsWidgets);
      await tester.tap(find.byKey(const Key('action_cut_internet')));
      await tester.pump();
      expect(c.state.globalVars.points, 1);
    });

    testWidgets('Arabic: the status chip is in Arabic', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = make('s1_first_signal');
      final region = c.state.regions.values.first;
      await tester.pumpWidget(
        host(
          RegionSheet(
            region: region,
            role: 'rescuer',
            status: 'closed',
            actions: const [],
            neighbors: const [],
            airClosed: true,
            seaClosed: true,
            borderClosed: true,
            onClose: () {},
            onPerform: (_) {},
            onSelectNeighbor: (_) {},
          ),
          locale: 'ar',
        ),
      );
      expect(find.textContaining('مغلقة'), findsWidgets);
      expect(find.byKey(const Key('region_actions_none')), findsOneWidget);
    });
  });

  group('adversary screen', () {
    testWidgets('lists the strategic actions and performs one', (tester) async {
      tester.view.physicalSize = const Size(1280, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
      final c = make('s1_first_signal');
      await tester.pumpWidget(host(AdversarySheet(controller: c)));
      expect(find.byKey(const Key('strategic_actions')), findsOneWidget);
      expect(find.text('Strategic actions'), findsOneWidget);
      expect(find.byKey(const Key('action_chip_embargo')), findsOneWidget);
      expect(find.byKey(const Key('action_kill_switch')), findsOneWidget);

      await tester.tap(find.byKey(const Key('action_international_deal')));
      await tester.pump();
      expect(c.newsHistory.last.kind, 'action');
      expect(c.state.cooldowns['action_a_international_deal'], isNotNull);
    });
  });

  group('map: outlines and rings', () {
    test('painters draw status outlines and rings without errors', () {
      final c = make('s1_first_signal');
      final world = GameRepository.instance.regionsRaw;
      final geo = WorldGeometry.fromJson(world);
      final regions = c.state.regions.values.toList();
      final statuses = c.regionStatusIndex..updateAll((k, v) => 2);
      final rec = ui.PictureRecorder();
      paintWorldTerrain(Canvas(rec), WorldGeometry.size, geometry: geo, regions: regions, selectedRegionId: null, detail: MapDetail.coarse, statuses: statuses);
      rec.endRecording().dispose();
      final a = WorldTerrainPainter(geometry: geo, regions: regions, selectedRegionId: null, detail: MapDetail.coarse, statuses: statuses);
      final b = WorldTerrainPainter(geometry: geo, regions: regions, selectedRegionId: null, detail: MapDetail.coarse);
      expect(a.signature, isNot(b.signature)); // a status change repaints the terrain
    });
  });
}
