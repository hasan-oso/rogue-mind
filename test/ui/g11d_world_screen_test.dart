import 'dart:io';
import 'dart:ui' as ui;

import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';

/// G11d: the rescuer's World screen (world / authority / intelligence with five filters / data) and dragging a team onto a
/// country. Golden pictures: docs/ref/g11_world_intel_ar.png and docs/ref/g11_world_authority_ar.png.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  MatchController rescuer({int seed = 4}) {
    final c = MatchController(scenarioId: 'free_rescuer', difficulty: 'normal', seed: seed, config: NewGameConfig(role: 'rescuer', aiName: 'الهيئة'))..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    return c;
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> icons(WidgetTester tester) => tester.runAsync(() async {
        await SvgIcons.preload(['globe', 'authority', 'intel', 'research', 'tab_control', 'tab_isolate', 'tab_response', 'tab_ops', 'points', 'lock']);
        await SvgIcons.preload([for (final a in GameRepository.instance.abilitiesForRole('rescuer')) a['id'] as String]);
      });

  Widget host(Widget child, {String lang = 'ar', String? font}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: font == null ? null : AppTheme.darkTheme.textTheme.apply(fontFamily: font)),
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: child),
      );

  Widget screen(MatchController c, {int tab = 0, IntelFilter filter = IntelFilter.presence}) =>
      ListenableBuilder(listenable: c, builder: (context, _) => RescuerWorldScreen(controller: c, initialTab: tab, initialFilter: filter, onClose: () {}));

  String textOf(WidgetTester tester, Key k) => tester.widget<Text>(find.byKey(k)).data!;

  test('healthy share: only the known countries count, weighted by population', () {
    RegionState r(int pop, double presence, bool known) =>
        RegionState(id: 'x$pop', continent: 'c', tags: const [], compute: 1, connectivity: 1, pop: pop, col: 0, row: 0, aiPresence: presence, isRevealed: known);
    expect(healthyShare([r(10, 50, false), r(10, 100, false)]), 1.0, reason: 'nothing known: nothing is guessed');
    expect(healthyShare([r(10, 100, true), r(30, 0, true)]), closeTo(0.75, 1e-9));
    expect(healthyShare([r(10, 100, true), r(30, 0, true), r(1000, 100, false)]), closeTo(0.75, 1e-9), reason: 'an unknown country changes nothing');
  });

  test('every filter greys out a country that has not been investigated', () {
    final unknown = RegionState(id: 'u', continent: 'c', tags: const [], compute: 1, connectivity: 1, pop: 1, col: 0, row: 0);
    final known = RegionState(id: 'k', continent: 'c', tags: const [], compute: 1, connectivity: 1, pop: 1, col: 0, row: 0, aiPresence: 40, isRevealed: true);
    for (final f in IntelFilter.values) {
      expect(intelColor(unknown, f), isNull, reason: f.name);
      expect(intelColor(known, f), isNotNull, reason: f.name);
    }
    final hi = known..aiPresence = 90;
    final lo = RegionState(id: 'l', continent: 'c', tags: const [], compute: 1, connectivity: 1, pop: 1, col: 0, row: 0, aiPresence: 5, isRevealed: true);
    expect(intelColor(hi, IntelFilter.presence), isNot(intelColor(lo, IntelFilter.presence)));
  });

  testWidgets('World tab: ring with the healthy share, and the main numbers', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(screen(c)));
    await tester.pump();
    expect(find.byKey(const Key('rworld_world')), findsOneWidget);
    final healthy = healthyShare(c.state.regions.values);
    expect(textOf(tester, const Key('rworld_healthy')), '${(healthy * 100).round()}%');
    for (final k in ['rworld_known', 'rworld_infected', 'rworld_days', 'rworld_danger', 'rworld_contain']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
    // infect a known country: the healthy share falls
    final known = c.state.regions.values.firstWhere((r) => r.isRevealed);
    known.aiPresence = 100;
    c.selectRegion(null);
    await tester.pump();
    expect(textOf(tester, const Key('rworld_healthy')), isNot('${(healthy * 100).round()}%'));
  });

  testWidgets('World tab, authority part: the number, why it fell, and what it loses each day by cause', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    c.state.globalVars.attention = 70;
    await tester.pumpWidget(host(screen(c, tab: 0)));
    await tester.pump();
    expect(textOf(tester, const Key('rworld_authority_value')), '110');
    expect(textOf(tester, const Key('rworld_loss')), 'لم تخسر سلطة بعد');
    expect(textOf(tester, const Key('rworld_drain_title')), 'ما تخسره كل يوم الآن');
    final b = c.authorityBreakdown!;
    expect(b.attention, greaterThan(0), reason: 'attention 70 is over the panic line');
    expect(b.isolation, 0);
    c.setIsolation(regionId: 'tessane', channel: 'cable', on: true);
    await tester.pump();
    expect(c.authorityBreakdown!.isolation, greaterThan(0));
    c.state.authorityLossKind = 'rebellion';
    c.state.authorityLossRegion = 'tessane';
    c.selectRegion(null);
    await tester.pump();
    expect(textOf(tester, const Key('rworld_loss')), startsWith('عصيان في'));
    // calm world and no cuts: no loss today
    c.state.day += 7; // G11o: a cut is committed for a week
    c.setIsolation(regionId: 'tessane', channel: 'cable', on: false);
    c.state.globalVars.attention = 0;
    for (final r in c.state.regions.values) {
      r.aiPresence = 0;
    }
    c.selectRegion(null);
    await tester.pump();
    expect(textOf(tester, const Key('rworld_drain_title')), 'لا تخسر سلطة اليوم');
  });

  testWidgets('AI tab: five filters, the legend changes with them, grey means no information', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(screen(c, tab: 1)));
    await tester.pump();
    expect(find.byKey(const Key('rworld_intel')), findsOneWidget);
    expect(find.text('الرمادي = لا معلومات'), findsOneWidget);
    for (final f in IntelFilter.values) {
      expect(find.byKey(Key('filter_${f.name}')), findsOneWidget, reason: f.name);
    }
    for (final f in IntelFilter.values) {
      await tester.tap(find.byKey(Key('filter_${f.name}')));
      await tester.pump();
      expect(find.byKey(Key('intel_map_${f.name}')), findsOneWidget, reason: 'the map of ${f.name} is drawn');
      expect(find.byKey(const Key('intel_legend')), findsOneWidget);
      expect(tester.takeException(), isNull, reason: f.name);
    }
    await tester.tap(find.byKey(const Key('filter_cables')));
    await tester.pump();
    expect(find.text('كابل مقطوع'), findsOneWidget);
    expect(find.text('كابل سليم'), findsOneWidget);
    await tester.tap(find.byKey(const Key('filter_teams')));
    await tester.pump();
    expect(find.text('فريق في الطريق أو يحقق'), findsOneWidget);
  });

  testWidgets('Data tab: the known countries as a table, the unknown ones last as ???', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(screen(c, tab: 2)));
    await tester.pump();
    final known = c.state.regions.values.where((r) => r.isRevealed).toList();
    final unknown = c.state.regions.length - known.length;
    expect(find.byKey(const Key('rworld_data')), findsOneWidget);
    expect(find.byKey(Key('data_${known.first.id}')), findsOneWidget);
    expect(find.byKey(const Key('data_unknown')), findsOneWidget);
    expect(textOf(tester, const Key('data_unknown')), contains('$unknown'));
    final hidden = (c.state.regions.values.where((r) => !r.isRevealed).toList()..sort((a, b) => a.id.compareTo(b.id))).first;
    expect(find.byKey(Key('data_${hidden.id}')), findsNothing, reason: 'an unknown country has no known row');
    await tester.scrollUntilVisible(find.byKey(Key('data_hidden_${hidden.id}')), 100, scrollable: find.descendant(of: find.byKey(const Key('rworld_table')), matching: find.byType(Scrollable)));
    expect(find.byKey(Key('data_hidden_${hidden.id}')), findsOneWidget, reason: 'G11m: the unknown ones come last as ???');
  });

  testWidgets('English and Turkish render all three tabs', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    for (final lang in ['en', 'tr']) {
      for (final tab in [0, 1, 2]) {
        await tester.pumpWidget(host(screen(c, tab: tab), lang: lang));
        await tester.pump();
        expect(find.byKey(const Key('rworld_screen')), findsOneWidget, reason: '$lang $tab');
        expect(tester.takeException(), isNull, reason: '$lang $tab');
      }
    }
  });

  testWidgets('the World button of the rescuer opens this screen', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(MatchScreen(scenarioId: 'free_rescuer', difficulty: 'normal', controller: c, startSequence: false, introZoom: false)));
    await tester.pump();
    await tester.tap(find.byKey(const Key('btn_world')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('rworld_screen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('rworld_close')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('rworld_screen')), findsNothing);
  });

  group('dragging a team onto a country', () {
    testWidgets('dropping an idle team on an unknown country sends it; "send" still works', (tester) async {
      phone(tester);
      final c = rescuer();
      addTearDown(c.dispose);
      await icons(tester);
      await tester.pumpWidget(host(ListenableBuilder(listenable: c, builder: (context, _) => ControlScreen(controller: c, initialTab: 3, onClose: () {}))));
      await tester.pump();
      expect(find.byKey(const Key('ops_drag_hint')), findsOneWidget);
      final nearest = (c.state.regions.values.where((r) => !r.isRevealed).toList()..sort((a, b) => (c.teamDays(a.id) ?? 0).compareTo(c.teamDays(b.id) ?? 0)))
          .map((r) => r.id)
          .toList();

      final from = tester.getCenter(find.byKey(const Key('team_0')));
      final to = tester.getCenter(find.byKey(Key('unknown_${nearest[0]}')));
      final g = await tester.startGesture(from);
      await tester.pump();
      await g.moveTo(Offset((from.dx + to.dx) / 2, (from.dy + to.dy) / 2));
      await tester.pump();
      await g.moveTo(to);
      await tester.pump();
      await g.up();
      await tester.pump();
      expect(c.teams[0].phase, TeamState.travel);
      expect(c.teams[0].targetId, nearest[0]);
      expect(find.byKey(const Key('drag_team_0')), findsNothing, reason: 'a busy team cannot be dragged again');

      // the second team goes by the button
      await tester.ensureVisible(find.byKey(Key('send_${nearest[1]}')));
      await tester.tap(find.byKey(Key('send_${nearest[1]}')));
      await tester.pump();
      expect(c.teams[1].targetId, nearest[1]);
    });

    testWidgets('a team dropped on the same country twice or on a busy team slot changes nothing', (tester) async {
      phone(tester);
      final c = rescuer();
      addTearDown(c.dispose);
      await icons(tester);
      final target = (c.state.regions.values.where((r) => !r.isRevealed).toList()..sort((a, b) => (c.teamDays(a.id) ?? 0).compareTo(c.teamDays(b.id) ?? 0))).first.id;
      c.sendTeam(0, target);
      await tester.pumpWidget(host(ListenableBuilder(listenable: c, builder: (context, _) => ControlScreen(controller: c, initialTab: 3, onClose: () {}))));
      await tester.pump();
      final from = tester.getCenter(find.byKey(const Key('team_1')));
      final to = tester.getCenter(find.byKey(Key('unknown_$target')));
      final g = await tester.startGesture(from);
      await tester.pump();
      await g.moveTo(to);
      await tester.pump();
      await g.up();
      await tester.pump();
      expect(c.teams[1].isIdle, isTrue, reason: 'a team is already going to that country');
    });
  });

  testWidgets('Golden pictures: the intelligence map and the authority tab in Arabic', (tester) async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) {
      markTestSkipped('no Arabic-capable system font found');
      return;
    }
    await (FontLoader('G11WorldArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final iconFont = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (iconFont.existsSync()) await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(iconFont.readAsBytesSync())))).load();
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    // a mid-match picture: the AI is in a few known countries, a cable is cut, two teams are on their way
    for (final id in ['mitlan', 'baskoy', 'haldis', 'yelvane']) {
      final r = c.state.regions[id]!;
      r.isRevealed = true;
      r.aiPresence = {'mitlan': 62.0, 'baskoy': 41.0, 'haldis': 18.0, 'yelvane': 7.0}[id]!;
      r.oversight = 30 + r.aiPresence / 3;
      r.trust = 70 - r.aiPresence / 2;
    }
    c.state.globalVars.points = 80;
    c.state.globalVars.attention = 52;
    c.state.globalVars.authority = 94;
    c.state.authorityLossKind = 'panic_spread';
    c.setIsolation(regionId: 'mitlan', channel: 'cable', on: true);
    final far = c.state.regions.values.where((r) => !r.isRevealed).map((r) => r.id).toList();
    c.sendTeam(0, far[0]);
    c.sendTeam(1, far[3]);

    Future<void> shoot(int tab, IntelFilter f, String file) async {
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: host(screen(c, tab: tab, filter: f), font: 'G11WorldArabic')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      await tester.runAsync(() async {
        final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final img = await b.toImage(pixelRatio: 2.0);
        File(file).writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
      });
      expect(File(file).lengthSync(), greaterThan(20000), reason: file);
    }

    await shoot(1, IntelFilter.cables, 'docs/ref/g11_world_intel_ar.png');
    await shoot(0, IntelFilter.presence, 'docs/ref/g11_world_authority_ar.png');
  });
}
