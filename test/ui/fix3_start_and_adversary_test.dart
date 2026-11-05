import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/map/world_painter.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/widgets/region_sheet.dart';
import 'package:zerooversight/ui/widgets/top_bar.dart';

/// Version 20 fixes: the adversary bar moves (and says "not detected yet" before it starts), the start of the match is
/// known (where the AI began, the rescuer's own first base).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  Future<void> frames(WidgetTester tester, {int n = 3}) async {
    await tester.pump();
    for (var i = 0; i < n; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  MatchController make(String scenario) {
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 5)..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    return c;
  }

  Future<void> pump(WidgetTester tester, MatchController c, {bool? ask, bool zoom = false, String locale = 'en'}) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MatchScreen(
          scenarioId: c.scenarioId,
          difficulty: 'normal',
          controller: c,
          askStartRegion: ask,
          introZoom: zoom,
        ),
      ),
    );
    await frames(tester);
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  group('adversary bar', () {
    test('the rescuer\'s adversary is the AI\'s loss of control, so the bar moves with the match', () {
      final c = make('s1_first_signal');
      c.state.globalVars.lossOfControl = 30;
      expect(c.opponentProgress, 30);
      c.state.globalVars.lossOfControl = 61;
      expect(c.opponentProgress, 61);
      // autonomy progress never moves in a rescuer match: it is not what the bar shows
      c.state.globalVars.autonomyProgress = 99;
      expect(c.opponentProgress, 61);
    });

    test('not detected yet below the data threshold, normal bar above it', () {
      final c = make('s2_open_weights');
      c.state.globalVars.countermeasureProgress = 0.4;
      expect(c.adversaryUndetected, isTrue);
      c.state.globalVars.countermeasureProgress = 3;
      expect(c.adversaryUndetected, isFalse);
      c.state.globalVars.attention = 12;
      expect(c.attention, 12);
    });

    test('over a real rogue match the bar shows something that moves every few days (never a silent 0%)', () {
      final c = make('s2_open_weights');
      final seen = <String>{};
      for (var i = 0; i < 20; i++) {
        if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
        c.stepDay();
        seen.add(c.adversaryUndetected ? 'a${c.attention.round()}' : 'c${c.opponentProgress.round()}');
      }
      expect(seen.length, greaterThan(3));
    });

    testWidgets('top bar: before the adversary starts it reads "Not detected yet: attention 12%"', (tester) async {
      final c = make('s2_open_weights');
      c.state.globalVars.attention = 12;
      c.state.globalVars.countermeasureProgress = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: MatchTopBar(
              state: c.state,
              speed: 1,
              onSpeedChanged: (_) {},
              onTogglePause: () {},
              ownProgress: c.ownProgress,
              opponentProgress: c.opponentProgress,
              undetected: true,
            ),
          ),
        ),
      );
      expect(find.text('Not detected yet: attention'), findsOneWidget);
      expect(find.text('12%'), findsOneWidget);
    });
  });

  group('the start of the match', () {
    test('the AI\'s first region is named in the news, ringed on the map and zoomed on', () {
      for (final scenario in ['s1_first_signal', 's2_open_weights']) {
        final c = make(scenario);
        final start = c.startRegionId;
        expect(start, isNotNull, reason: scenario);
        expect(c.newsHistory.first.kind, 'start');
        for (final lang in ['ar', 'tr', 'en']) {
          expect(c.newsHistory.first.text[lang] as String, contains(MatchController.regionNameFor(start!, lang)), reason: '$scenario $lang');
        }
        expect(c.activeFlashes.any((f) => f.regionId == start && f.kind == 'start'), isTrue);
        expect(c.focus?.regionId, start);
        expect(c.state.regions[start]!.isRevealed, isTrue);
      }
    });

    test('rescuer: choosing a base reveals it, writes a headline and asks for a zoom; only once', () {
      final c = make('s1_first_signal');
      expect(c.canChooseBase, isTrue);
      final id = c.state.regions.values.firstWhere((r) => !r.isRevealed).id;
      final token = c.focus!.token;
      expect(c.chooseStartRegion(id), isTrue);
      expect(c.baseRegionId, id);
      expect(c.state.regions[id]!.isRevealed, isTrue);
      expect(c.newsHistory.last.eventId, 'base_$id');
      expect(c.focus!.token, token + 1);
      expect(c.canChooseBase, isFalse);
      expect(c.chooseStartRegion(c.state.regions.keys.last), isFalse);
    });

    test('rogue AI has no base to choose', () {
      expect(make('s2_open_weights').canChooseBase, isFalse);
    });

    testWidgets('rescuer: the match waits on a card; a tap marks a region, Confirm starts the match', (tester) async {
      final c = make('s1_first_signal');
      c.state.unlockedSpeeds.add(2);
      c.setSpeed(2);
      await pump(tester, c, ask: true);
      expect(find.byKey(const Key('start_choice_card')), findsOneWidget);
      expect(find.text('Choose your starting region'), findsOneWidget);
      expect(c.speed, 0, reason: 'nothing happens before the base is chosen');
      expect(find.byKey(const Key('start_choice_confirm')), findsNothing);

      // tap the label anchor of a region that is not the AI's start
      final world = GameRepository.instance.regionsRaw;
      final geo = WorldGeometry.fromJson(world);
      final target = (world['regions'] as List).cast<Map<String, dynamic>>().firstWhere((r) => r['id'] != c.startRegionId);
      final anchor = geo.regions[target['id'] as String]!.centroid;
      final fit = (1280 / WorldGeometry.size.width) < (720 / WorldGeometry.size.height)
          ? 1280 / WorldGeometry.size.width
          : 720 / WorldGeometry.size.height;
      final dx = (1280 - WorldGeometry.size.width * fit) / 2;
      final dy = (720 - WorldGeometry.size.height * fit) / 2;
      await tester.tapAt(Offset(dx + anchor.dx * fit, dy + anchor.dy * fit));
      await frames(tester);
      expect(find.byType(RegionSheet), findsNothing, reason: 'while choosing, a tap does not open the region sheet');
      expect(find.byKey(const Key('start_choice_confirm')), findsOneWidget);

      await tester.tap(find.byKey(const Key('start_choice_confirm')));
      await frames(tester);
      expect(find.byKey(const Key('start_choice_card')), findsNothing);
      expect(c.baseRegionId, isNotNull);
      expect(c.speed, 2, reason: 'the match goes on at the speed it had');
      c.setSpeed(0);
      await leave(tester);
    });

    testWidgets('rogue AI match: no choice card, the clock is not touched', (tester) async {
      final c = make('s2_open_weights');
      await pump(tester, c, ask: true);
      expect(find.byKey(const Key('start_choice_card')), findsNothing);
      await leave(tester);
    });

    testWidgets('Arabic: the card is in Arabic', (tester) async {
      final c = make('s1_first_signal');
      await pump(tester, c, ask: true, locale: 'ar');
      expect(find.text('اختر منطقة البداية'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('the intro zoom goes in on the AI\'s first region and comes back to the whole world', (tester) async {
      final c = make('s2_open_weights');
      await pump(tester, c, zoom: true);
      InteractiveViewer viewer() => tester.widget<InteractiveViewer>(find.byType(InteractiveViewer));
      // G11i: the smallest zoom covers the whole area the map has (it sits between the bars now)
      final area = tester.getSize(find.byType(WorldMapWidget));
      final fit = (area.width / WorldGeometry.size.width) > (area.height / WorldGeometry.size.height)
          ? area.width / WorldGeometry.size.width
          : area.height / WorldGeometry.size.height;
      // somewhere inside the animation the view is zoomed well beyond the fitted scale
      var maxScale = 0.0;
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 250));
        maxScale = maxScale < viewer().transformationController!.value.entry(0, 0)
            ? viewer().transformationController!.value.entry(0, 0)
            : maxScale;
      }
      expect(maxScale, greaterThan(fit * 2.0));
      await tester.pump(const Duration(seconds: 3));
      expect(viewer().transformationController!.value.entry(0, 0), closeTo(fit, fit * 0.05));
      await leave(tester);
    });
  });

  testWidgets('a phone-sized map (fitted scale 0.39) starts zoomed OUT: short names and coarse outlines, not the zoomed-in set', (tester) async {
    final c = make('s1_first_signal');
    tester.view.physicalSize = const Size(700, 320);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, askStartRegion: false),
      ),
    );
    await frames(tester);
    final painters = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((p) => p.painter)
        .whereType<WorldMarkerPainter>()
        .toList();
    expect(painters, isNotEmpty);
    expect(painters.every((p) => !p.zoomedIn), isTrue, reason: 'regression: getMaxScaleOnAxis counted the z axis (1.0)');
    await leave(tester);
  });
}
