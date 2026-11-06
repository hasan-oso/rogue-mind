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
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11d: the rescuer's control screen (control / isolate / response / operations), the free-play top bar and bottom bar of
/// the rescuer, and the golden picture docs/ref/g11_control_screen_ar.png.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  MatchController rescuer({int seed = 4}) {
    final c = MatchController(
      scenarioId: 'free_rescuer',
      difficulty: 'normal',
      seed: seed,
      config: NewGameConfig(role: 'rescuer', aiName: 'الهيئة'),
    )..init();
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
        await SvgIcons.preload([for (final a in GameRepository.instance.abilitiesForRole('rescuer')) a['id'] as String]);
        await SvgIcons.preload(['tab_control', 'tab_isolate', 'tab_response', 'tab_ops', 'points', 'authority', 'lock', 'cable', 'satellite', 'type_chat']);
      });

  Widget host(MatchController c, {int tab = 0, String lang = 'ar', String? font, Widget? behind}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: font == null ? null : AppTheme.darkTheme.textTheme.apply(fontFamily: font)),
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Stack(children: [
            if (behind != null) Positioned.fill(child: behind),
            Positioned.fill(child: ListenableBuilder(listenable: c, builder: (context, _) => ControlScreen(controller: c, initialTab: tab, onClose: () {}))),
          ]),
        ),
      );

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  String textOf(WidgetTester tester, Key k) => tester.widget<Text>(find.byKey(k)).data!;

  testWidgets('four tabs; the node tabs show owned/total (0/11, 0/5, 0/10) and purchases move the count', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(c));
    await tester.pump();
    String count(int i) => tester.widget<Text>(find.descendant(of: find.byKey(Key('ai_tab_$i')), matching: find.byKey(const Key('tab_count')))).data!;
    expect(count(0), '0/11');
    expect(find.descendant(of: find.byKey(const Key('ai_tab_1')), matching: find.byKey(const Key('tab_count'))), findsNothing, reason: 'the isolation tab is seven cards, not a tree');
    expect(count(2), '0/15', reason: 'G11j: the infrastructure tree moved to the response tab (5 + 5 + 5)');
    expect(find.descendant(of: find.byKey(const Key('ai_tab_3')), matching: find.byKey(const Key('tab_count'))), findsNothing, reason: 'operations has no tree');
    c.state.globalVars.points = 500;
    c.buyAbility('r_res_1');
    c.buyAbility('r_inf_1');
    await tester.pump();
    expect(count(0), '1/11');
    expect(count(2), '1/15');
    expect(find.byKey(const Key('ai_authority')), findsOneWidget, reason: 'authority sits next to the points');
    expect(find.byKey(const Key('rescuer_bars')), findsOneWidget);
    for (final k in ['bar_points', 'bar_rate', 'bar_danger', 'bar_rebel']) {
      expect(find.byKey(Key(k)), findsOneWidget, reason: k);
    }
  });

  testWidgets('control tab: type unknown until two countries are investigated; why authority fell is named', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(c));
    await tester.pump();
    expect(textOf(tester, const Key('control_type')), contains('مجهول'));
    expect(find.byKey(const Key('node_r_res_1')), findsOneWidget);
    expect(find.byKey(const Key('node_r_gov_1')), findsOneWidget);
    expect(textOf(tester, const Key('control_loss')), 'لم تخسر سلطة بعد');

    c.state.investigations = 2;
    c.state.authorityLossKind = 'rebellion';
    c.state.authorityLossRegion = 'amavi';
    c.selectRegion(null);
    await tester.pump();
    expect(textOf(tester, const Key('control_type')), isNot(contains('مجهول')));
    expect(textOf(tester, const Key('control_loss')), startsWith('عصيان في'));
    c.state.authorityLossKind = 'panic_attention';
    c.selectRegion(null);
    await tester.pump();
    expect(textOf(tester, const Key('control_loss')), startsWith('ذعر'));
  });

  testWidgets('isolate tab: a continent cut turns on every country of it, costs per day, and cancelling brings it back', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(c, tab: 1));
    await tester.pump();
    // G11j: seven big cards, one per real continent, three switches in each
    final continents = (GameRepository.instance.regionsRaw['continents'] as List).cast<Map<String, dynamic>>();
    expect(continents.length, 7);
    for (final k in continents) {
      expect(find.byKey(Key('continent_${k['id']}')), findsOneWidget, reason: k['id'] as String);
      for (final ch in ['fibre', 'cable', 'sat']) {
        expect(find.byKey(Key('cut_${k['id']}_$ch')), findsOneWidget, reason: '${k['id']} $ch');
      }
    }
    final continent = c.state.regions['amavi']!.continent;
    final inside = c.state.regions.values.where((r) => r.continent == continent).map((r) => r.id).toList();
    expect(textOf(tester, const Key('isolation_upkeep')), 'لا عزل نشط');
    c.state.globalVars.points = 500; // G12: an isolation is paid once, when it is switched on
    final quote = c.isolationQuote(continent: continent, channel: 'cable');
    expect(quote.payment, greaterThan(0));

    await tester.tap(find.byKey(Key('cut_${continent}_cable')));
    await tester.pump();
    expect(c.activeIsolationCount, inside.length);
    expect(c.state.isolations.keys.toSet(), inside.toSet());
    expect(textOf(tester, const Key('isolation_upkeep')), contains('العزل النشط'));
    expect(c.state.globalVars.points, closeTo(500 - quote.payment, 1e-9), reason: 'the payment was taken once');
    expect(textOf(tester, Key('cut_state_${continent}_cable')), contains('كل البلدان'), reason: 'the card says the whole continent is cut');
    // a cut continent is tinted on the map with its own colour (an ARGB value above the three status indexes)
    for (final id in inside) {
      expect(c.regionStatusIndex[id]!, greaterThan(2), reason: id);
    }
    expect(c.regionStatusIndex.entries.where((e) => !inside.contains(e.key)).every((e) => e.value <= 2), isTrue);
    final before = c.state.globalVars.points;

    await tester.tap(find.byKey(Key('cut_${continent}_fibre')));
    await tester.pump();
    expect(c.activeIsolationCount, inside.length * 2);
    expect(c.state.globalVars.points, lessThan(before), reason: 'the second switch was paid too');
    // G11o: a cut is committed for a week: the card says so and a tap cannot cancel it
    expect(textOf(tester, Key('cut_state_${continent}_cable')), contains('7'));
    await tester.tap(find.byKey(Key('cut_${continent}_cable')));
    await tester.pump();
    expect(c.activeIsolationCount, inside.length * 2, reason: 'still committed');
    c.state.day += 7;
    await tester.pumpWidget(host(c, tab: 1)); // a week later the cards are built again: the cut is free
    await tester.pump();
    await tester.tap(find.byKey(Key('cut_${continent}_cable'))); // all on -> off
    await tester.pump();
    await tester.tap(find.byKey(Key('cut_${continent}_fibre')));
    await tester.pump();
    expect(c.activeIsolationCount, 0);
    expect(textOf(tester, const Key('isolation_upkeep')), 'لا عزل نشط');
    expect(c.regionStatusIndex.values.every((v) => v <= 2), isTrue, reason: 'cancelled: the tint goes away');
  });

  testWidgets('operations tab: two idle teams; sending one shows its trip; a third trip waits for a free team', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    await tester.pumpWidget(host(c, tab: 3));
    await tester.pump();
    expect(find.byKey(const Key('team_0')), findsOneWidget);
    expect(find.byKey(const Key('team_1')), findsOneWidget);
    expect(find.byKey(const Key('team_2')), findsNothing);
    expect(textOf(tester, const Key('team_0_state')), 'جاهز');

    final unknown = (c.state.regions.values.where((r) => !r.isRevealed).toList()..sort((a, b) => (c.teamDays(a.id) ?? 0).compareTo(c.teamDays(b.id) ?? 0)))
        .map((r) => r.id)
        .toList(); // the order of the list on screen: nearest first
    expect(unknown, isNotEmpty);
    await tester.ensureVisible(find.byKey(Key('send_${unknown[0]}')));
    await tester.tap(find.byKey(Key('send_${unknown[0]}')));
    await tester.pump();
    expect(c.teams[0].phase, TeamState.travel);
    expect(textOf(tester, const Key('team_0_state')), contains('في الطريق'));
    await tester.ensureVisible(find.byKey(Key('send_${unknown[1]}')));
    await tester.tap(find.byKey(Key('send_${unknown[1]}')));
    await tester.pump();
    expect(c.teams[1].phase, TeamState.travel);
    expect(textOf(tester, const Key('ops_unknown_title')), 'لا فريق جاهز الآن');
    final button = tester.widget<FilledButton>(find.byKey(Key('send_${unknown[2]}')));
    expect(button.onPressed, isNull, reason: 'no idle team left');
  });

  testWidgets('English and Turkish render the control screen', (tester) async {
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    for (final lang in ['en', 'tr']) {
      for (final tab in [0, 1, 2, 3]) {
        await tester.pumpWidget(host(c, tab: tab, lang: lang));
        await tester.pump();
        expect(find.byKey(const Key('ai_screen')), findsOneWidget, reason: '$lang tab $tab');
        expect(tester.takeException(), isNull, reason: '$lang tab $tab');
      }
    }
  });

  group('inside the match', () {
    Widget app(MatchController c) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MatchScreen(scenarioId: 'free_rescuer', difficulty: 'normal', controller: c, startSequence: false, introZoom: false),
        );

    testWidgets('the rescuer top bar shows authority and points, not the two progress bars; the bottom bar has its own counters', (tester) async {
      phone(tester);
      final c = rescuer();
      addTearDown(c.dispose);
      await icons(tester);
      await tester.pumpWidget(app(c));
      await tester.pump();
      expect(find.byKey(const Key('topbar_authority')), findsOneWidget);
      expect(textOf(tester, const Key('topbar_authority_value')), '110');
      expect(find.byKey(const Key('topbar_points')), findsOneWidget);
      expect(find.byKey(const Key('topbar_adversary')), findsNothing);
      expect(find.byKey(const Key('topbar_containment')), findsNothing);
      expect(find.byKey(const Key('cell_investigated')), findsOneWidget);
      expect(find.byKey(const Key('cell_isolated')), findsOneWidget);
      expect(find.byKey(const Key('cell_breached')), findsNothing);
      expect(find.byKey(const Key('btn_ai')), findsOneWidget);
    });

    testWidgets('the control button opens the control screen; an unknown country reads "???"; the country sheet cuts channels', (tester) async {
      phone(tester);
      final c = rescuer();
      addTearDown(c.dispose);
      await icons(tester);
      await tester.pumpWidget(app(c));
      await tester.pump();

      final unknown = c.state.regions.values.firstWhere((r) => !r.isRevealed);
      tester.widget<WorldMapWidget>(find.byType(WorldMapWidget)).onRegionSelected!(unknown);
      await settle(tester);
      expect(find.byKey(const Key('country_cuts_${'x'}')), findsNothing);
      expect(find.byKey(Key('country_cuts_${unknown.id}')), findsOneWidget, reason: 'the sheet of a country carries its three cuts');
      await tester.tap(find.byKey(const Key('country_cut_sat')));
      await tester.pump();
      expect(c.isolationsOf(unknown.id), {'sat'});
      expect(find.text('1'), findsWidgets);
      c.selectRegion(null);
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await settle(tester);

      await tester.tap(find.byKey(const Key('btn_ai')));
      await settle(tester);
      expect(find.byKey(const Key('ai_screen')), findsOneWidget);
      expect(find.byKey(const Key('ai_tab_3')), findsOneWidget);
      expect(find.byKey(const Key('rescuer_bars')), findsOneWidget);
      await tester.tap(find.byKey(const Key('ai_close')));
      await settle(tester);
      expect(find.byKey(const Key('ai_screen')), findsNothing);
    });
  });

  testWidgets('Golden picture: the control screen in Arabic (docs/ref/g11_control_screen_ar.png)', (tester) async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) {
      markTestSkipped('no Arabic-capable system font found');
      return;
    }
    await (FontLoader('G11CtlArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final iconFont = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (iconFont.existsSync()) await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(iconFont.readAsBytesSync())))).load();
    phone(tester);
    final c = rescuer();
    addTearDown(c.dispose);
    await icons(tester);
    c.state.globalVars.points = 300;
    for (final id in ['r_res_1', 'r_res_2', 'r_gov_1']) {
      c.buyAbility(id);
    }
    c.state.globalVars.points = 41;
    c.state.investigations = 2; // the type is known
    c.state.regions['mitlan']!.isRevealed = true;
    c.state.regions['mitlan']!.aiPresence = 35;
    c.state.globalVars.attention = 55;
    c.state.globalVars.lossOfControl = 24;
    c.state.globalVars.authority = 96;
    c.state.authorityLossKind = 'panic_attention';
    c.setIsolation(regionId: 'mitlan', channel: 'cable', on: true);
    await tester.runAsync(() => WorldImage.load());
    final repo = GameRepository.instance;
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: host(c, font: 'G11CtlArabic', behind: WorldMapWidget(regions: c.state.regions.values.toList(), worldData: repo.regionsRaw, networkData: repo.networkRaw, role: 'rescuer', bubbles: const [], labelFontFamily: 'G11CtlArabic')),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: 2.0);
      File('docs/ref/g11_control_screen_ar.png').writeAsBytesSync((await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List());
    });
    expect(File('docs/ref/g11_control_screen_ar.png').lengthSync(), greaterThan(20000));
  });
}
