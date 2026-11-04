import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engine/engine.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/widgets/top_bar.dart';
import 'package:zerooversight/ui/widgets/event_dialog.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';

void main() {
  setUpAll(() async {
    // Populate GameRepository from local files for widget tests
    final repo = GameRepository.instance;
    if (!repo.isLoaded) {
      // Mock loading via local files if needed, or instantiate base data
    }
  });

  Widget wrapWithTheme(Widget child) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: const Locale('en'),
      home: Scaffold(body: child),
    );
  }

  testWidgets('HomeScreen renders title, buttons and logo', (tester) async {
    await tester.pumpWidget(wrapWithTheme(const HomeScreen()));
    final l = AppLocalizations.of(tester.element(find.byType(HomeScreen)));
    expect(find.text(l.homeTitle), findsOneWidget);
    expect(find.text(l.homePlayCampaign), findsOneWidget);
    expect(find.text(l.homeDailyBtn), findsOneWidget);
    expect(find.text(l.homeResearchLab), findsOneWidget);
  });

  testWidgets('MatchTopBar renders day, points and containment bars', (tester) async {
    final state = MatchState(
      scenarioId: 's1_first_signal',
      difficulty: 'normal',
      role: 'rescuer',
      seed: 42,
      rng: Rng(42),
      globalVars: GlobalVars(
        containmentProgress: 45.0,
        autonomyProgress: 30.0,
        lossOfControl: 20.0,
        points: 88.0,
      ),
      regions: {},
      labEffects: LabEffects(),
      day: 12,
    );

    await tester.pumpWidget(
      wrapWithTheme(
        MatchTopBar(
          state: state,
          speed: 1,
          onSpeedChanged: (_) {},
          onTogglePause: () {},
        ),
      ),
    );

    final l = AppLocalizations.of(tester.element(find.byType(MatchTopBar)));
    expect(find.text(l.matchDayof(12, 240)), findsOneWidget);
    expect(find.text('88'), findsOneWidget);
    // rescuer: own goal = containment, adversary = AI autonomy (A13 item 3)
    expect(find.text(l.topbarContainment), findsOneWidget);
    expect(find.text('45.0%'), findsOneWidget);
    expect(find.text(l.topbarAutonomy), findsOneWidget);
    expect(find.text('30.0%'), findsOneWidget);
    expect(find.byKey(const Key('topbar_adversary')), findsOneWidget);
  });

  testWidgets('EventDialog renders title, choices and adHook', (tester) async {
    final eventData = {
      'id': 'test_event',
      'kind': 'crisis',
      'text': {'en': 'Unidentified compute cluster detected!'},
      'choices': [
        {
          'label': {'en': 'Investigate'},
          'costPoints': 10,
          'effects': [
            {'target': 'global', 'var': 'points', 'op': 'add', 'value': 5},
            {'target': 'global', 'var': 'public_trust', 'op': 'add', 'value': -3},
          ],
        },
        {
          'label': {'en': 'Ignore'},
          'costPoints': 0,
        },
      ],
      'adHook': 'intel_report',
      'adHookOffer': {'en': 'Scan all clusters with Satellite Intel'},
    };

    var chosenIdx = -1;
    var adHookCalled = false;

    await tester.pumpWidget(
      wrapWithTheme(
        EventDialog(
          eventData: eventData,
          points: 50.0,
          onChoose: (idx) => chosenIdx = idx,
          onAdHook: () => adHookCalled = true,
        ),
      ),
    );

    expect(find.text('Crisis'), findsOneWidget);
    expect(find.text('Unidentified compute cluster detected!'), findsOneWidget);
    expect(find.text('Investigate'), findsOneWidget);
    expect(find.text('Ignore'), findsOneWidget);
    expect(find.text('Scan all clusters with Satellite Intel'), findsOneWidget);

    // A15: numeric effect under each choice
    expect(find.byKey(const Key('event_choice_effects_0')), findsOneWidget);
    expect(find.text('+5 Points · −3 Public Trust'), findsOneWidget);
    expect(find.text('No immediate effect'), findsOneWidget);

    await tester.tap(find.text('Investigate'));
    expect(chosenIdx, 0);

    await tester.tap(find.text('Scan all clusters with Satellite Intel'));
    expect(adHookCalled, true);
  });

  testWidgets('EventDialog without choices shows only an OK button (A15)', (tester) async {
    var acked = 0;
    await tester.pumpWidget(
      wrapWithTheme(
        EventDialog(
          eventData: const {
            'id': 'news_1',
            'kind': 'news',
            'text': {'en': 'Quiet day on the wire.'},
          },
          points: 0,
          onChoose: (_) {},
          onAcknowledge: () => acked++,
        ),
      ),
    );

    expect(find.text('Quiet day on the wire.'), findsOneWidget);
    expect(find.byType(ElevatedButton), findsOneWidget);
    await tester.tap(find.byKey(const Key('event_ack_button')));
    expect(acked, 1);
  });

  testWidgets('WorldMapWidget draws the real-world map and selects a tapped region', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final world = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
    final regionsList = (world['regions'] as List)
        .map((r) => RegionState.fromJson(r as Map<String, dynamic>))
        .toList();

    RegionState? selected;
    await tester.pumpWidget(
      wrapWithTheme(
        SizedBox(
          width: 1280,
          height: 720,
          child: WorldMapWidget(
            regions: regionsList,
            worldData: world,
            role: 'rescuer',
            bubbles: const [],
            onRegionSelected: (reg) => selected = reg,
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(WorldMapWidget), findsOneWidget);
    expect(selected, isNull);

    // Tap the label anchor of the first region: the map is fitted to the viewport (scale < 1, centred).
    final geo = WorldGeometry.fromJson(world);
    final target = regionsList.first;
    final anchor = geo.regions[target.id]!.centroid;
    final origin = tester.getTopLeft(find.byType(WorldMapWidget));
    final fit = (1280 / WorldGeometry.size.width) < (720 / WorldGeometry.size.height)
        ? 1280 / WorldGeometry.size.width
        : 720 / WorldGeometry.size.height;
    final dy = (720 - WorldGeometry.size.height * fit) / 2;
    final dx = (1280 - WorldGeometry.size.width * fit) / 2;
    await tester.tapAt(origin + Offset(dx + anchor.dx * fit, dy + anchor.dy * fit));
    await tester.pump();
    expect(selected?.id, target.id);
  });

  test('world geometry: 42 polygons, every label anchor selects its own region, sea routes are flagged', () {
    final world = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
    final geo = WorldGeometry.fromJson(world);
    expect(geo.regions.length, 42);
    for (final r in geo.regions.values) {
      expect(geo.hitTest(r.centroid), r.id, reason: 'anchor of ${r.id} must hit its own region');
    }
    // links (21) + sea routes between non-touching neighbours, de-duplicated
    expect(geo.routes.length, greaterThanOrEqualTo(21));
    expect(geo.routes.where((x) => x.sea).length, greaterThanOrEqualTo(3));
    // g9e: every route is ONE arc inside the map (no cut at the date-line edge)
    expect(geo.routes.every((x) => x.segments.length == 1), isTrue);
    for (final r in geo.routes) {
      for (final p in r.segments.first) {
        expect(p.dx, inInclusiveRange(0, WorldGeometry.size.width));
        expect(p.dy, inInclusiveRange(0, WorldGeometry.size.height));
      }
    }
    // Turkey carries the Caucasus in its name, and the crowded European regions have short zoomed-out labels
    expect(geo.regions.values.any((r) => r.names['en'] == 'Turkey & Caucasus' && r.names['ar'] == 'تركيا والقوقاز' && r.names['tr'] == 'Türkiye ve Kafkasya'), isTrue);
    final europe = ['UK & Ireland', 'Germany & Central Europe', 'France & Iberia', 'Italy & Greece'];
    for (final n in europe) {
      final r = geo.regions.values.firstWhere((x) => x.names['en'] == n);
      expect(r.shortNames.isNotEmpty, isTrue, reason: n);
      for (final lang in ['ar', 'tr', 'en']) {
        expect(r.shortNameFor(lang).length, lessThan(r.nameFor(lang).length), reason: '$n/$lang');
      }
    }
  });

  testWidgets('MatchResultScreen displays victory, no ad buttons without a controller', (tester) async {
    final state = MatchState(
      scenarioId: 's1_first_signal',
      difficulty: 'normal',
      role: 'rescuer',
      seed: 42,
      rng: Rng(42),
      globalVars: GlobalVars(),
      regions: {},
      labEffects: LabEffects(),
      day: 85,
    );

    await tester.pumpWidget(
      wrapWithTheme(
        MatchResultScreen(
          scenarioId: 's1_first_signal',
          difficulty: 'normal',
          endingId: 'win',
          finalState: state,
        ),
      ),
    );

    final l = AppLocalizations.of(tester.element(find.byType(MatchResultScreen)));
    expect(find.text(l.resultTitleWin), findsOneWidget);
    // g9e: the ad buttons need the finished match's controller (AdFlow); without one they are not offered at all
    expect(find.text(l.resultDoubleBtn), findsNothing);
    expect(find.text(l.resultContinueBtn), findsOneWidget);
  });
}
