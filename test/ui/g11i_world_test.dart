import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/containment_eta.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/widgets/world_sheet.dart';

/// G11i: the AI's World screen (spec 4.1): the ring of the healthy world, three numbers and the human containment strip; no chart.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  MatchController rogue() {
    final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  Widget app(Widget home, {String lang = 'en'}) => MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  /// The text of the widget with [key]: the Text itself, or the first Text inside a panel.
  String textOf(WidgetTester tester, Key key) {
    final w = tester.widget(find.byKey(key));
    if (w is Text) return w.data!;
    return tester.widget<Text>(find.descendant(of: find.byKey(key), matching: find.byType(Text)).first).data!;
  }

  testWidgets('the ring and the three numbers are the World tab; the containment strip moved to the Containment tab', (tester) async {
    phone(tester);
    final c = rogue();
    await tester.pumpWidget(app(WorldSheet(controller: c)));
    await tester.pump();
    expect(find.byKey(const Key('aiworld_screen')), findsOneWidget);
    expect(find.byKey(const Key('aiworld_healthy')), findsOneWidget);
    for (final k in ['aiworld_breached', 'aiworld_contained', 'aiworld_days']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    expect(find.byKey(const Key('aiworld_containment')), findsNothing, reason: 'G11m: the strip lives in the Containment tab');
    await tester.tap(find.byKey(const Key('aiworld_tab_1')));
    await tester.pump();
    expect(find.byKey(const Key('aiworld_containment')), findsOneWidget);
    await tester.tap(find.byKey(const Key('aiworld_tab_0')));
    await tester.pump();
    expect(find.byType(SegmentedButton<int>), findsNothing, reason: 'the chart / table switch is gone');
    expect(find.byType(DataTable), findsNothing);
    final l = AppLocalizations.of(tester.element(find.byType(WorldSheet)));
    await tester.tap(find.byKey(const Key('aiworld_tab_1')));
    await tester.pump();
    expect(find.text(l.aiworldContainNone), findsOneWidget, reason: 'nothing discovered at the start');
    await tester.tap(find.byKey(const Key('aiworld_tab_0')));
    await tester.pump();
    // the ring is the population-weighted healthy share of the whole world
    final share = WorldSheet.healthyShareOf(c.state.regions.values);
    expect(textOf(tester, const Key('aiworld_healthy')), '${(share * 100).round()}%');
    expect(textOf(tester, const Key('aiworld_days')), '240');
    expect(textOf(tester, const Key('aiworld_breached')), '1');
    expect(textOf(tester, const Key('aiworld_contained')), '0');
  });

  testWidgets('the numbers follow the match: more presence lowers the ring, a suppressed country counts as contained', (tester) async {
    phone(tester);
    final c = rogue();
    final regions = c.state.regions.values.toList();
    final before = WorldSheet.healthyShareOf(regions);
    for (final r in regions.take(10)) {
      r.aiPresence = 80;
      c.state.breachedRegionIds.add(r.id);
    }
    expect(WorldSheet.healthyShareOf(regions), lessThan(before));
    regions[2].aiPresence = 0; // breached, then suppressed
    await tester.pumpWidget(app(WorldSheet(controller: c)));
    await tester.pump();
    expect(textOf(tester, const Key('aiworld_contained')), '1');
    expect(int.parse(textOf(tester, const Key('aiworld_breached'))), greaterThanOrEqualTo(9));
  });

  group('the human containment strip', () {
    List<ProgressPoint> history(double perDay, {int days = 20, double start = 10}) =>
        [for (var d = 0; d <= days; d++) ProgressPoint(day: d, own: 0, opponent: start + perDay * d)];

    ContainmentView view({required bool discovered, required double progress, required List<ProgressPoint> h}) => containmentView(
          discovered: discovered, progress: progress, history: h, rateWindowDays: 12, preparingBelowRate: 0.05, farHorizonDays: 3650);

    test('not discovered, then preparing, then the expected time', () {
      expect(view(discovered: false, progress: 0, h: history(0)).state, ContainmentState.notDiscovered);
      expect(view(discovered: true, progress: 10, h: history(0.01)).state, ContainmentState.preparing);
      final v = view(discovered: true, progress: 30, h: history(0.5));
      expect(v.state, ContainmentState.eta);
      expect(v.days, 140);
    });

    test('"> 10 years" when the expected time passes the horizon', () {
      final v = containmentView(discovered: true, progress: 10, history: history(0.06), rateWindowDays: 12, preparingBelowRate: 0.05, farHorizonDays: 1000);
      expect(v.state, ContainmentState.far, reason: '90 / 0.06 = 1500 days');
    });

    testWidgets('the screen says each state in the three languages', (tester) async {
      phone(tester);
      final c = rogue();
      c.state.globalVars.countermeasureProgress = 30;
      c.state.day = 25; // G17: the AI player is discovered from day 20 on a quiet match (normal)
      for (var i = 0; i < 14; i++) {
        if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
        c.stepDay();
      }
      for (final lang in ['ar', 'tr', 'en']) {
        await tester.pumpWidget(app(WorldSheet(controller: c, initialTab: 1), lang: lang));
        await tester.pump();
        final l = AppLocalizations.of(tester.element(find.byType(WorldSheet)));
        final status = textOf(tester, const Key('aiworld_containment_status'));
        expect(status, isNot(l.aiworldContainNone), reason: '$lang: it was discovered');
        expect(status.trim(), isNotEmpty);
      }
    });
  });
}
