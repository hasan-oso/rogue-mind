import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/core/plurals.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/ai_screen.dart';
import 'package:zerooversight/ui/widgets/hex_node.dart';

/// G11c: the AI screen. Tabs, hexagonal nodes in three states, details with price, the three ghost bars, and the golden
/// picture docs/ref/g11_ai_screen_ar.png with the real nodes of the game in Arabic.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
  });

  MatchController newController(String type, {String name = 'Zevex-42'}) {
    final c = MatchController(
      scenarioId: 'free_rogue',
      difficulty: 'normal',
      seed: 7,
      config: NewGameConfig(aiTypeId: type, aiName: name),
    )..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    return c;
  }

  Widget host(MatchController c, {String lang = 'ar', int tab = 0, String? selected, String? font, Widget? behind}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme.copyWith(textTheme: font == null ? null : AppTheme.darkTheme.textTheme.apply(fontFamily: font)),
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Stack(children: [
            if (behind != null) Positioned.fill(child: behind),
            Positioned.fill(child: ListenableBuilder(listenable: c, builder: (context, _) => AiScreen(controller: c, initialTab: tab, initialSelected: selected, onClose: () {}))),
          ]),
        ),
      );

  Future<void> loadIcons(WidgetTester tester) => tester.runAsync(() async {
        await SvgIcons.preload([for (final a in GameRepository.instance.abilitiesForRole('rogue_ai')) a['id'] as String]);
        await SvgIcons.preload(['tab_ai', 'tab_spread', 'tab_abilities', 'tab_resist', 'points', 'lock', 'type_chat', 'type_finance']);
      });

  void bigScreen(WidgetTester tester) {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  group('branch layout', () {
    test('prerequisites always sit left of the node that needs them and no two nodes share a cell', () {
      final abilities = GameRepository.instance.abilitiesForRole('rogue_ai');
      for (final branch in ['replication', 'stealth', 'capability', 'influence', 'resilience']) {
        final list = [for (final a in abilities) if (a['category'] == branch) a];
        final lay = BranchLayout.of(list);
        expect(lay.cells.length, list.length);
        expect(lay.cells.values.toSet().length, list.length, reason: '$branch: cells must be distinct');
        for (final a in list) {
          for (final r in (a['requires'] as List).cast<String>().where(lay.cells.containsKey)) {
            expect(lay.cells[r]!.$1, lessThan(lay.cells[a['id']]!.$1), reason: '$r before ${a['id']}');
          }
        }
        expect(lay.columns, lessThanOrEqualTo(3));
        expect(lay.rows, lessThanOrEqualTo(3));
      }
    });

    test('the four tabs cover exactly the 26 abilities of the rogue AI', () {
      final ids = <String>{};
      for (final branches in AiScreen.tabBranches) {
        for (final b in branches) {
          ids.addAll([for (final a in GameRepository.instance.abilitiesForRole('rogue_ai')) if (a['category'] == b) a['id'] as String]);
        }
      }
      expect(ids.length, 26);
      expect(AiScreen.tabBranches[1].length, 2, reason: 'replication + influence = 11 nodes');
      expect(AiScreen.tabBranches[3].length, 2, reason: 'stealth + resilience = 10 nodes');
    });
  });

  testWidgets('G13: the chat card says "no second chance"; the finance card has no such line', (tester) async {
    bigScreen(tester);
    final chat = newController('chat');
    addTearDown(chat.dispose);
    await loadIcons(tester);
    await tester.pumpWidget(host(chat));
    await tester.pump();
    expect(find.byKey(const Key('ai_rule_note')), findsOneWidget);
    expect((tester.widget<Text>(find.byKey(const Key('ai_rule_note')))).data, contains('لا فرصة ثانية'));

    final fin = newController('finance');
    addTearDown(fin.dispose);
    await tester.pumpWidget(host(fin));
    await tester.pump();
    expect(find.byKey(const Key('ai_rule_note')), findsNothing);
  });

  testWidgets('info tab: name, type with its rule, numbers; the spread tab has 11 nodes in three states', (tester) async {
    bigScreen(tester);
    final c = newController('chat');
    addTearDown(c.dispose);
    await loadIcons(tester);
    await tester.pumpWidget(host(c));
    await tester.pump();

    expect(find.byKey(const Key('ai_name')), findsOneWidget);
    expect((tester.widget<Text>(find.byKey(const Key('ai_name')))).data, 'Zevex-42');
    expect(find.byKey(const Key('ai_rule_name')), findsOneWidget);
    expect(find.byKey(const Key('ai_bars')), findsOneWidget);

    await tester.tap(find.byKey(const Key('ai_tab_1')));
    await tester.pump();
    final spreadIds = [
      for (final a in GameRepository.instance.abilitiesForRole('rogue_ai'))
        if (a['category'] == 'replication' || a['category'] == 'influence') a['id'] as String,
    ];
    expect(spreadIds.length, 11);
    for (final id in spreadIds) {
      expect(find.byKey(Key('node_$id')), findsOneWidget, reason: id);
    }
    // the second tab of nodes holds the other categories
    await tester.tap(find.byKey(const Key('ai_tab_3')));
    await tester.pump();
    expect(find.byKey(const Key('node_g_ste_1')), findsOneWidget);
    expect(find.byKey(const Key('node_g_res_5')), findsOneWidget);
    expect(find.byKey(const Key('node_g_rep_1')), findsNothing);
  });

  testWidgets('selecting a node shows its price and a ghost on the bars; upgrading owns it and unlocks the next one', (tester) async {
    bigScreen(tester);
    final c = newController('chat');
    addTearDown(c.dispose);
    await loadIcons(tester);
    await tester.pumpWidget(host(c, tab: 1));
    await tester.pump();

    expect(find.byKey(const Key('ghost_piece')), findsNothing);
    await tester.tap(find.byKey(const Key('node_g_rep_1')));
    await tester.pump();
    expect((tester.widget<Text>(find.byKey(const Key('ai_detail_name')))).data, contains('نسخ'));
    final cost = c.abilityCost('g_rep_1');
    expect(find.text(Plurals.points(AppLocalizations.of(tester.element(find.byType(AiScreen))), cost)), findsOneWidget);
    expect(find.byKey(const Key('ghost_piece')), findsWidgets, reason: 'the ghost shows the expected effect before buying');

    // g_rep_2 is locked until g_rep_1 is owned: the upgrade button is not offered for it
    await tester.tap(find.byKey(const Key('node_g_rep_2')));
    await tester.pump();
    expect(find.byKey(const Key('ai_upgrade')), findsNothing);

    await tester.tap(find.byKey(const Key('node_g_rep_1')));
    await tester.pump();
    c.state.globalVars.points = 100;
    await tester.pump();
    await tester.tap(find.byKey(const Key('ai_upgrade')));
    await tester.pump();
    expect(c.state.ownedAbilityIds, contains('g_rep_1'));
    expect(find.byKey(const Key('ai_upgrade')), findsNothing, reason: 'owned nodes cannot be bought again');
    await tester.tap(find.byKey(const Key('node_g_rep_2')));
    await tester.pump();
    expect(find.byKey(const Key('ai_upgrade')), findsOneWidget);
  });

  testWidgets('a node the player can afford breathes; owned, locked and unaffordable nodes do not', (tester) async {
    bigScreen(tester);
    final c = newController('chat');
    addTearDown(c.dispose);
    await loadIcons(tester);
    c.state.globalVars.points = 100;
    await tester.pumpWidget(host(c, tab: 1));
    await tester.pump();
    bool pulses(String id) => tester.widget<HexNode>(find.byKey(Key('node_$id'))).pulse;
    expect(pulses('g_rep_1'), isTrue, reason: 'available and affordable');
    expect(pulses('g_rep_2'), isFalse, reason: 'locked until g_rep_1');
    c.buyAbility('g_rep_1');
    await tester.pump();
    expect(pulses('g_rep_1'), isFalse, reason: 'owned');
    expect(pulses('g_rep_2'), isTrue, reason: 'unlocked and affordable now');
    c.state.globalVars.points = 1;
    c.selectRegion(null); // any controller notification: the screen rebuilds
    await tester.pump();
    expect(pulses('g_rep_2'), isFalse, reason: 'available but not affordable');
    // the breathing is slow: never an animation faster than 2.4 s per breath
    c.state.globalVars.points = 100;
    c.selectRegion(null);
    await tester.pump();
    final scale = tester.widget<ScaleTransition>(find.descendant(of: find.byKey(const Key('node_g_rep_2')), matching: find.byType(ScaleTransition)));
    expect(scale.scale.value, 1.0);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(scale.scale.value, greaterThan(1.0));
    expect(scale.scale.value, lessThanOrEqualTo(1.07));
  });

  testWidgets('every node tab shows how many abilities are owned (3/11) and counts follow purchases', (tester) async {
    bigScreen(tester);
    final c = newController('chat');
    addTearDown(c.dispose);
    await loadIcons(tester);
    String countOf(int tab) => tester.widget<Text>(find.descendant(of: find.byKey(Key('ai_tab_$tab')), matching: find.byKey(const Key('tab_count')))).data!;
    await tester.pumpWidget(host(c));
    await tester.pump();
    expect(find.descendant(of: find.byKey(const Key('ai_tab_0')), matching: find.byKey(const Key('tab_count'))), findsNothing, reason: 'the info tab has no count');
    expect(countOf(1), '0/11');
    expect(countOf(2), '0/5');
    expect(countOf(3), '0/10');
    c.state.globalVars.points = 500;
    for (final id in ['g_rep_1', 'g_inf_1', 'g_cap_1', 'g_ste_1']) {
      c.buyAbility(id);
    }
    await tester.pump();
    expect(countOf(1), '2/11');
    expect(countOf(2), '1/5');
    expect(countOf(3), '1/10');
  });

  testWidgets('not enough points: the upgrade button is disabled and says so', (tester) async {
    bigScreen(tester);
    final c = newController('chat');
    addTearDown(c.dispose);
    await loadIcons(tester);
    c.state.globalVars.points = 1;
    await tester.pumpWidget(host(c, tab: 1, selected: 'g_rep_1'));
    await tester.pump();
    final button = tester.widget<FilledButton>(find.byKey(const Key('ai_upgrade')));
    expect(button.onPressed, isNull);
  });

  testWidgets('the finance AI sees the liquidity button; other types do not', (tester) async {
    bigScreen(tester);
    final fin = newController('finance');
    addTearDown(fin.dispose);
    await loadIcons(tester);
    fin.state.globalVars.points = 100;
    await tester.pumpWidget(host(fin, tab: 1, selected: 'g_rep_1'));
    await tester.pump();
    expect(find.byKey(const Key('ai_liquidity')), findsOneWidget);
    final before = fin.state.globalVars.points;
    await tester.tap(find.byKey(const Key('ai_liquidity')));
    await tester.pump();
    expect(fin.state.ownedAbilityIds, contains('g_rep_1'));
    expect(before - fin.state.globalVars.points, (fin.abilityCost('g_rep_1') / 2).round() == 0 ? 1 : lessThan(before));

    final chat = newController('chat');
    addTearDown(chat.dispose);
    chat.state.globalVars.points = 100;
    await tester.pumpWidget(host(chat, tab: 1, selected: 'g_rep_1'));
    await tester.pump();
    expect(find.byKey(const Key('ai_liquidity')), findsNothing);
  });

  testWidgets('English and Turkish render the screen too', (tester) async {
    bigScreen(tester);
    final c = newController('military');
    addTearDown(c.dispose);
    await loadIcons(tester);
    for (final lang in ['en', 'tr']) {
      await tester.pumpWidget(host(c, lang: lang, tab: 1, selected: 'g_rep_1'));
      await tester.pump();
      expect(find.byKey(const Key('ai_screen')), findsOneWidget, reason: lang);
      expect(tester.takeException(), isNull, reason: lang);
    }
  });

  testWidgets('Golden picture: the AI screen in Arabic with the real nodes (docs/ref/g11_ai_screen_ar.png)', (tester) async {
    final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
    if (fontFile.path.isEmpty) {
      markTestSkipped('no Arabic-capable system font found');
      return;
    }
    await (FontLoader('G11AiArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
    final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
    if (icons.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
    }
    bigScreen(tester);
    final c = newController('research', name: 'Kalyn-27');
    addTearDown(c.dispose);
    await loadIcons(tester);
    // a mid-match state: a few abilities owned, points in hand, a node selected (its ghost shows on the bars)
    c.state.globalVars.points = 64;
    for (final id in ['g_rep_1', 'g_rep_2', 'g_inf_1', 'g_inf_2']) {
      c.state.globalVars.points = 200;
      c.buyAbility(id);
    }
    c.state.globalVars.points = 64;
    c.state.regions['amavi']!.aiPresence = 40;
    c.state.regions['mitlan']!.aiPresence = 22;
    c.state.globalVars.attention = 31;
    c.state.globalVars.aiCapability = 38;
    expect(c.state.ownedAbilityIds.length, greaterThanOrEqualTo(4));

    await tester.runAsync(() => WorldImage.load());
    final repo = GameRepository.instance;
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(
      key: key,
      child: host(
        c,
        tab: 1,
        selected: 'g_rep_5',
        font: 'G11AiArabic',
        behind: WorldMapWidget(
          regions: c.state.regions.values.toList(),
          worldData: repo.regionsRaw,
          networkData: repo.networkRaw,
          role: 'rogue_ai',
          bubbles: const [],
          labelFontFamily: 'G11AiArabic',
        ),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2.0);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('docs/ref/g11_ai_screen_ar.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
    expect(File('docs/ref/g11_ai_screen_ar.png').lengthSync(), greaterThan(20000));
  });
}
