import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:engine/engine.dart' show RegionState;
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/ads/fake_ad_service.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/core/plurals.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/containment_notes.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';
import 'package:zerooversight/ui/widgets/world_sheet.dart';
import 'package:zerooversight/ui/widgets/world_tabs_kit.dart';

/// G11m: the three-tab World screens. The AI's: World / Containment / Data. The rescuer's: World (with the authority) / AI / Data.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() => AdsHub.service = FakeAdService(grantsReward: true));
  tearDown(() => AdsHub.service = FakeAdService());

  /// A clock that moves three minutes on every look: the pacing cooldowns never get in the way of a test.
  DateTime Function() fastClock() {
    var t = DateTime(2026, 5, 1, 9);
    return () => t = t.add(const Duration(minutes: 3));
  }

  MatchController rogue() {
    final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'), adClock: fastClock())..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  MatchController rescuer() {
    final c = MatchController(scenarioId: 'free_rescuer', difficulty: 'normal', seed: 4, config: NewGameConfig(role: 'rescuer', aiName: 'X'), adClock: fastClock())..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  Widget app(Widget home, {String lang = 'en'}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: home),
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> icons(WidgetTester tester) => tester.runAsync(() => SvgIcons.preload(['globe', 'tab_isolate', 'research', 'tab_ai', 'authority', 'intel']));

  void days(MatchController c, int n) {
    for (var i = 0; i < n; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
  }

  Widget aiSheet(MatchController c, {int tab = 0, String lang = 'en'}) => app(WorldSheet(controller: c, initialTab: tab), lang: lang);
  Widget rescuerScreen(MatchController c, {int tab = 0, String lang = 'en'}) =>
      app(ListenableBuilder(listenable: c, builder: (context, _) => RescuerWorldScreen(controller: c, initialTab: tab, onClose: () {})), lang: lang);

  AppLocalizations loc(WidgetTester tester, Type of) => AppLocalizations.of(tester.element(find.byType(of)));
  String textOf(WidgetTester tester, Key k) => tester.widget<Text>(find.byKey(k)).data!;

  group('the AI role', () {
    testWidgets('three tabs, the close button, and each tab shows its own page', (tester) async {
      phone(tester);
      final c = rogue();
      await icons(tester);
      await tester.pumpWidget(aiSheet(c));
      await tester.pump();
      for (final i in [0, 1, 2]) {
        expect(find.byKey(Key('aiworld_tab_$i')), findsOneWidget, reason: 'tab $i');
      }
      expect(find.byKey(const Key('aiworld_close')), findsOneWidget);
      expect(find.byKey(const Key('aiworld_world')), findsOneWidget, reason: 'it opens on the World tab');
      expect(find.byKey(const Key('aiworld_contain')), findsNothing);
      await tester.tap(find.byKey(const Key('aiworld_tab_1')));
      await tester.pump();
      expect(find.byKey(const Key('aiworld_contain')), findsOneWidget);
      expect(find.byKey(const Key('aiworld_world')), findsNothing);
      await tester.tap(find.byKey(const Key('aiworld_tab_2')));
      await tester.pump();
      expect(find.byKey(const Key('aiworld_data')), findsOneWidget);
      expect(find.byKey(const Key('aiworld_contain')), findsNothing);
      await tester.tap(find.byKey(const Key('aiworld_tab_0')));
      await tester.pump();
      for (final k in ['aiworld_healthy', 'aiworld_breached', 'aiworld_contained', 'aiworld_days']) {
        expect(find.byKey(Key(k)), findsOneWidget, reason: k);
      }
    });

    testWidgets('all three tabs render in the three languages', (tester) async {
      phone(tester);
      final c = rogue();
      days(c, 5);
      await icons(tester);
      for (final lang in ['ar', 'tr', 'en']) {
        for (final tab in [0, 1, 2]) {
          await tester.pumpWidget(aiSheet(c, tab: tab, lang: lang));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$lang tab $tab');
        }
      }
    });

    group('the Containment tab: the four states of the expected time', () {
      testWidgets('not discovered yet while the world does not know', (tester) async {
        phone(tester);
        final c = rogue();
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        expect(textOf(tester, const Key('aiworld_containment_status')), loc(tester, WorldSheet).aiworldContainNone);
      });

      testWidgets('being prepared: discovered, but the humans advance at a tiny rate (the line is read from data)', (tester) async {
        phone(tester);
        final ws = (GameRepository.instance.balanceConstants['worldScreen'] as Map).cast<String, dynamic>();
        final old = ws['preparingBelowRate'];
        ws['preparingBelowRate'] = 50.0;
        addTearDown(() => ws['preparingBelowRate'] = old);
        final c = rogue();
        c.state.globalVars.countermeasureProgress = 30;
        c.state.day = 25; // G17: the AI player is discovered from day 20 on a quiet match (normal)
        days(c, 14);
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        expect(textOf(tester, const Key('aiworld_containment_status')), loc(tester, WorldSheet).aiworldContainPreparing);
      });

      testWidgets('the expected time in days, when the humans advance fast', (tester) async {
        phone(tester);
        final c = rogue();
        for (var i = 0; i < 14; i++) {
          c.state.globalVars.countermeasureProgress = 20.0 + i;
          c.state.day = 25; // G17: the AI player is discovered from day 20 on a quiet match (normal)
          days(c, 1);
        }
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        final l = loc(tester, WorldSheet);
        final status = textOf(tester, const Key('aiworld_containment_status'));
        expect(status, matches(RegExp(r'\d')), reason: 'the days are in the text');
        expect(status, isNot(l.aiworldContainPreparing));
        expect(status, isNot(l.aiworldContainNone));
        expect(status, isNot(l.aiworldContainFar));
      });

      testWidgets('"> 10 years" when the expected time passes the horizon (the horizon is read from data)', (tester) async {
        phone(tester);
        final ws = (GameRepository.instance.balanceConstants['worldScreen'] as Map).cast<String, dynamic>();
        final old = ws['farHorizonDays'];
        ws['farHorizonDays'] = 20;
        addTearDown(() => ws['farHorizonDays'] = old);
        final c = rogue();
        for (var i = 0; i < 14; i++) {
          c.state.globalVars.countermeasureProgress = 5.0 + 0.1 * i;
          c.state.day = 25; // G17: the AI player is discovered from day 20 on a quiet match (normal)
          days(c, 1);
        }
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        expect(textOf(tester, const Key('aiworld_containment_status')), loc(tester, WorldSheet).aiworldContainFar);
      });
    });

    testWidgets('the map lights the countries that work against the AI (campaign targets and high-oversight countries)', (tester) async {
      phone(tester);
      final c = rogue();
      final regions = c.state.regions.values.toList();
      for (final r in regions) {
        r.aiPresence = 0;
        r.oversight = 5;
      }
      regions[0].aiPresence = 90; // exposed: a human campaign target
      regions[1].oversight = 80; // high oversight
      c.state.globalVars.aiStealth = 0;
      await icons(tester);
      await tester.pumpWidget(aiSheet(c, tab: 1));
      await tester.pump();
      final painter = tester.widget<CustomPaint>(find.byKey(const Key('aiworld_contain_map'))).painter! as ContributionMapPainter;
      expect(painter.contributions[regions[0].id], Contribution.campaign);
      expect(painter.contributions[regions[1].id], Contribution.oversight);
      expect(painter.contributions[regions[2].id], Contribution.none);
      expect(find.byKey(const Key('aiworld_contain_legend')), findsOneWidget);
    });

    testWidgets('the two lines follow the state: attention speeds it up, a delay slows it down', (tester) async {
      phone(tester);
      final c = rogue();
      await icons(tester);
      await tester.pumpWidget(aiSheet(c, tab: 1));
      await tester.pump();
      final l = loc(tester, WorldSheet);
      expect(find.text(l.worldtabsUpNothing), findsOneWidget);
      c.state.globalVars.attention = 90;
      c.state.cooldowns['opponent_paused_days'] = 5;
      c.state.globalVars.aiStealth = 0;
      await tester.pumpWidget(aiSheet(c, tab: 1));
      await tester.pump();
      expect(find.text(l.worldtabsUpAttention), findsOneWidget);
      expect(find.text(l.worldtabsDownDelay(Plurals.days(l, 5))), findsOneWidget);
    });

    group('the "delay the opponent" button', () {
      testWidgets('disabled with the reason until the opponent is halfway', (tester) async {
        phone(tester);
        final c = rogue();
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        final button = tester.widget<OutlinedButton>(find.byKey(const Key('ad_delay_opponent')));
        expect(button.onPressed, isNull);
        expect(textOf(tester, const Key('world_delay_reason')), loc(tester, WorldSheet).worldtabsDelayNotOffered);
        await tester.tap(find.byKey(const Key('ad_delay_opponent')), warnIfMissed: false);
        await tester.pump();
        expect(c.state.cooldowns['opponent_paused_days'] ?? 0, 0);
      });

      testWidgets('offered at 50%: watching the ad pauses the opponent for the days of data/ads_config.json', (tester) async {
        phone(tester);
        final c = rogue();
        c.state.globalVars.countermeasureProgress = 60;
        c.state.day = 130; // G12b: the delay button opens on day 30
        expect(c.opponentDelayOffered, isTrue);
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        expect(tester.widget<OutlinedButton>(find.byKey(const Key('ad_delay_opponent'))).onPressed, isNotNull);
        final value = (((GameRepository.instance.adsConfig['rewarded'] as Map)['delay_opponent'] as Map)['effect'] as Map)['value'] as num;
        await tester.runAsync(() async {
          await c.watchAdFor('delay_opponent');
        });
        await tester.pump();
        expect(c.state.cooldowns['opponent_paused_days'], value.toInt());
      });

      testWidgets('an ad that is not watched to the end pays nothing', (tester) async {
        phone(tester);
        AdsHub.service = FakeAdService(grantsReward: false);
        final c = rogue();
        c.state.globalVars.countermeasureProgress = 60;
        c.state.day = 130; // G12b: the delay button opens on day 30
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        await tester.runAsync(() async {
          await c.watchAdFor('delay_opponent');
        });
        expect(c.state.cooldowns['opponent_paused_days'] ?? 0, 0);
      });

      testWidgets('the pacing gate names its reason (no ad loaded)', (tester) async {
        phone(tester);
        AdsHub.service = FakeAdService(available: false);
        final c = rogue();
        c.state.globalVars.countermeasureProgress = 60;
        c.state.day = 130; // G12b: the delay button opens on day 30
        await icons(tester);
        await tester.pumpWidget(aiSheet(c, tab: 1));
        await tester.pump();
        final l = loc(tester, WorldSheet);
        expect(c.adBlock('delay_opponent'), isNotNull);
        expect(textOf(tester, const Key('world_delay_reason')), DelayOpponentSection.reasonOf(l, c));
        expect(textOf(tester, const Key('world_delay_reason')), isNot(l.worldtabsDelayHint));
        expect(tester.widget<OutlinedButton>(find.byKey(const Key('ad_delay_opponent'))).onPressed, isNull);
      });
    });

    testWidgets('the Data tab: the countries sorted by AI presence, with the breached and contained marks', (tester) async {
      phone(tester);
      final c = rogue();
      final regions = c.state.regions.values.toList();
      for (final r in regions) {
        r.aiPresence = 0;
      }
      regions[5].aiPresence = 70;
      regions[9].aiPresence = 40;
      regions[3].aiPresence = 12;
      regions[7].aiPresence = 0;
      c.state.breachedRegionIds.addAll([regions[5].id, regions[9].id, regions[3].id, regions[7].id]);
      await icons(tester);
      await tester.pumpWidget(aiSheet(c, tab: 2));
      await tester.pump();
      double top(String id) => tester.getTopLeft(find.byKey(Key('aiworld_row_$id'))).dy;
      expect(top(regions[5].id), lessThan(top(regions[9].id)));
      expect(top(regions[9].id), lessThan(top(regions[3].id)));
      expect(top(regions[3].id), lessThan(top(regions[7].id)), reason: 'a contained country (0%) is after every country the AI holds');
      final l = loc(tester, WorldSheet);
      String statusOf(String id) => tester.widgetList<Text>(find.descendant(of: find.byKey(Key('aiworld_row_$id')), matching: find.byType(Text))).last.data!;
      expect(statusOf(regions[5].id), l.worldtabsStatusBreached);
      expect(statusOf(regions[7].id), l.worldtabsStatusContained);
      final presence = tester.widgetList<Text>(find.descendant(of: find.byKey(Key('aiworld_row_${regions[5].id}')), matching: find.byType(Text))).map((t) => t.data).toList();
      expect(presence, contains('70%'));
    });

    testWidgets('the chart has one point per day played, and never more than the cap of data/free_play.json', (tester) async {
      phone(tester);
      final c = rogue();
      expect(c.presenceHistory.length, 1, reason: 'day 0');
      days(c, 20);
      expect(c.presenceHistory.length, c.state.day + 1);
      expect([for (final p in c.presenceHistory) p.day], [for (var d = 0; d <= c.state.day; d++) d]);
      await icons(tester);
      await tester.pumpWidget(aiSheet(c, tab: 2));
      await tester.pump();
      final chart = tester.widget<PresenceChart>(find.byKey(const Key('aiworld_chart')));
      expect(chart.points.length, c.presenceHistory.length);
      expect(chart.points.last.$1, c.state.day);
      expect(chart.totalDays, 240);
      // a whole match never goes over the cap
      final cap = ((GameRepository.instance.freePlayRaw['worldTabs'] as Map)['historyMaxPoints'] as num).toInt();
      days(c, 260);
      expect(c.presenceHistory.length, lessThanOrEqualTo(cap));
    });

    testWidgets('a scenario match of the rescuer keeps the single page with the AI progress strip', (tester) async {
      phone(tester);
      final c = MatchController(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 5, adClock: fastClock())..init();
      c.setSpeed(0);
      addTearDown(c.dispose);
      await icons(tester);
      await tester.pumpWidget(aiSheet(c));
      await tester.pump();
      expect(find.byKey(const Key('aiworld_tab_1')), findsNothing);
      expect(find.byKey(const Key('aiworld_containment')), findsOneWidget);
    });
  });

  group('the rescuer', () {
    testWidgets('three tabs: World (with the authority), AI, Data', (tester) async {
      phone(tester);
      final c = rescuer();
      await icons(tester);
      await tester.pumpWidget(rescuerScreen(c));
      await tester.pump();
      for (final i in [0, 1, 2]) {
        expect(find.byKey(Key('rworld_tab_$i')), findsOneWidget, reason: 'tab $i');
      }
      expect(find.byKey(const Key('rworld_tab_3')), findsNothing);
      expect(find.byKey(const Key('rworld_world')), findsOneWidget);
      for (final k in ['rworld_authority', 'rworld_authority_value', 'rworld_loss', 'rworld_drain_title', 'drain_attention', 'drain_spread', 'drain_isolation', 'rworld_known']) {
        expect(find.byKey(Key(k)), findsOneWidget, reason: 'the authority is part of the World tab: $k');
      }
      await tester.tap(find.byKey(const Key('rworld_tab_1')));
      await tester.pump();
      expect(find.byKey(const Key('rworld_intel')), findsOneWidget);
      expect(find.byKey(const Key('rworld_world')), findsNothing);
      await tester.tap(find.byKey(const Key('rworld_tab_2')));
      await tester.pump();
      expect(find.byKey(const Key('rworld_data')), findsOneWidget);
    });

    testWidgets('the AI tab: countries investigated, the expected time, the two lines, and no state is invented for the unknown', (tester) async {
      phone(tester);
      final c = rescuer();
      for (final r in c.state.regions.values.skip(6)) {
        r.isRevealed = false;
      }
      final known = c.state.regions.values.where((r) => r.isRevealed).length;
      c.state.globalVars.aiStealth = 10;
      await icons(tester);
      await tester.pumpWidget(rescuerScreen(c, tab: 1));
      await tester.pump();
      expect(textOf(tester, const Key('rworld_known_count')), '$known/${c.state.regions.length}');
      expect(find.byKey(const Key('rworld_ai_eta')), findsOneWidget);
      expect(find.byKey(const Key('world_speeds_up')), findsOneWidget);
      expect(find.byKey(const Key('world_slows_down')), findsOneWidget);
      expect(find.byKey(Key('intel_map_${IntelFilter.presence.name}')), findsOneWidget, reason: 'the map keeps its five filters');
      expect(find.byKey(const Key('intel_gray_note')), findsOneWidget);
      final l = loc(tester, RescuerWorldScreen);
      expect(find.text(l.worldtabsDownUnknown), findsOneWidget, reason: 'most countries are still unknown at the start');
      // the expected time reads the rescuer's own containment progress
      expect(textOf(tester, const Key('rworld_ai_eta_status')), anyOf(l.aiworldContainPreparing, l.aiworldContainFar, matches(RegExp(r'\d'))));
    });

    testWidgets('the AI tab: the "delay the opponent" button works the same way (the hook applies to the rescuer too)', (tester) async {
      phone(tester);
      final c = rescuer();
      await icons(tester);
      await tester.pumpWidget(rescuerScreen(c, tab: 1));
      await tester.pump();
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('ad_delay_opponent'))).onPressed, isNull);
      expect(textOf(tester, const Key('world_delay_reason')), loc(tester, RescuerWorldScreen).worldtabsDelayNotOffered);
      c.state.globalVars.lossOfControl = 60;
      c.state.day = 130; // G12b: the delay button opens on day 30
      c.selectRegion(null); // notifies the screen
      await tester.pump();
      expect(tester.widget<OutlinedButton>(find.byKey(const Key('ad_delay_opponent'))).onPressed, isNotNull);
      await tester.runAsync(() async {
        await c.watchAdFor('delay_opponent');
      });
      await tester.pump();
      expect(c.state.cooldowns['opponent_paused_days'], greaterThan(0));
      expect(find.text(loc(tester, RescuerWorldScreen).worldtabsDownDelay(Plurals.days(loc(tester, RescuerWorldScreen), c.state.cooldowns['opponent_paused_days']!))), findsOneWidget);
    });

    testWidgets('the Data tab: known countries by presence, the unknown ones last, and the chart of the known presence', (tester) async {
      phone(tester);
      final c = rescuer();
      final known = c.state.regions.values.where((r) => r.isRevealed).toList();
      expect(known.length, greaterThanOrEqualTo(2));
      days(c, 12);
      known[0].aiPresence = 10;
      known[1].aiPresence = 60;
      c.selectRegion(null); // notifies the screen
      await icons(tester);
      await tester.pumpWidget(rescuerScreen(c, tab: 2));
      await tester.pump();
      double top(String key) => tester.getTopLeft(find.byKey(Key(key))).dy;
      expect(top('data_${known[1].id}'), lessThan(top('data_${known[0].id}')), reason: 'sorted by known presence');
      final hidden = (c.state.regions.values.where((r) => !r.isRevealed).toList()..sort((a, b) => a.id.compareTo(b.id))).last;
      await tester.scrollUntilVisible(find.byKey(Key('data_hidden_${hidden.id}')), 100, scrollable: find.descendant(of: find.byKey(const Key('rworld_table')), matching: find.byType(Scrollable)));
      expect(find.byKey(Key('data_${known[1].id}')), findsNothing, reason: 'the unknown ones come last: the strongest known country is far above them');
      final chart = tester.widget<PresenceChart>(find.byKey(const Key('rworld_chart')));
      expect(chart.points.length, c.presenceHistory.length);
      expect(chart.points.length, c.state.day + 1);
      expect(chart.points.last.$2, closeTo(c.presenceHistory.last.visible, 1e-9), reason: 'only what is known is drawn');
      expect(c.presenceHistory.last.visible, lessThanOrEqualTo(c.presenceHistory.last.presence));
    });

    testWidgets('all three tabs render in the three languages', (tester) async {
      phone(tester);
      final c = rescuer();
      await icons(tester);
      for (final lang in ['ar', 'tr', 'en']) {
        for (final tab in [0, 1, 2]) {
          await tester.pumpWidget(rescuerScreen(c, tab: tab, lang: lang));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: '$lang tab $tab');
        }
      }
    });
  });

  group('the rules behind the texts', () {
    final th = {'attentionHigh': 50, 'attentionLow': 15, 'manyBreaches': 8, 'oversightHigh': 40, 'oversightLow': 20, 'stealthHigh': 60, 'knownShareLow': 0.4};

    test('contributing countries: campaign targets (presence the AI cannot hide), then countries at alert oversight', () {
      RegionState r(double presence, double oversight) =>
          RegionState(id: 'x', continent: 'c', tags: const [], compute: 1, connectivity: 1, pop: 1, col: 0, row: 0, aiPresence: presence, oversight: oversight);
      Contribution of(RegionState region, {double stealth = 0}) => contributionOf(region, stealth: stealth, exposedThreshold: 15, alertOversight: 40);
      expect(of(r(20, 5)), Contribution.campaign);
      expect(of(r(20, 90)), Contribution.campaign, reason: 'a campaign target wins over high oversight');
      expect(of(r(2, 40)), Contribution.oversight);
      expect(of(r(2, 39)), Contribution.none);
      expect(of(r(20, 5), stealth: 50), Contribution.none, reason: '20 x (1 - 0.5) = 10 is under the threshold: the AI hides there');
    });

    test('the AI role: the first matching rule gives each line', () {
      ContainmentNotes n({double attention = 20, int breached = 1, double oversight = 10, double stealth = 20, int delay = 0}) =>
          rogueNotes(attention: attention, breached: breached, oversightGlobal: oversight, stealth: stealth, delayDays: delay, th: th);
      expect(n().up, SpeedUp.nothing);
      expect(n().down, SlowDown.nothing);
      expect(n(attention: 60).up, SpeedUp.attentionHigh);
      expect(n(breached: 9).up, SpeedUp.manyBreaches);
      expect(n(oversight: 45).up, SpeedUp.oversightHigh);
      expect(n(attention: 60, breached: 9).up, SpeedUp.attentionHigh, reason: 'attention comes first');
      expect(n(delay: 3).down, SlowDown.delayActive);
      expect(n(delay: 3).delayDays, 3);
      expect(n(stealth: 70).down, SlowDown.stealthHigh);
      expect(n(attention: 10).down, SlowDown.worldCalm);
      expect(n(delay: 3, stealth: 70).down, SlowDown.delayActive, reason: 'an active delay comes first');
    });

    test('the rescuer: the first matching rule gives each line', () {
      ContainmentNotes n({double oversight = 30, double stealth = 20, double known = 0.9, double rate = 0, int delay = 0}) =>
          rescuerNotes(oversightGlobal: oversight, stealth: stealth, knownShare: known, measureRate: rate, delayDays: delay, th: th);
      expect(n().up, SpeedUp.nothing);
      expect(n().down, SlowDown.nothing);
      expect(n(rate: 0.5).up, SpeedUp.measuresActive);
      expect(n(oversight: 50, rate: 0.5).up, SpeedUp.oversightHigh);
      expect(n(known: 0.2).down, SlowDown.manyUnknown);
      expect(n(stealth: 80, known: 0.2).down, SlowDown.stealthHigh);
      expect(n(oversight: 10).down, SlowDown.oversightLow);
      expect(n(delay: 2).down, SlowDown.delayActive);
    });
  });
}
