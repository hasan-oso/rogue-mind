import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/points_scale.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/widgets/lab_board.dart';

/// G11k: small polish after the owner's screenshots - whole numbers in the isolation tab, a readable lit difficulty card, three
/// light lines under the role cards, the lab options beside their slot (never over it) and the lab texts on the role's points scale.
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

  Widget app(Widget home, {String lang = 'en'}) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  double luminance(Color c) {
    double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
    return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
  }

  double contrast(Color a, Color b) {
    final la = luminance(a), lb = luminance(b);
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  group('isolation numbers are whole numbers', () {
    for (final lang in ['ar', 'en', 'tr']) {
      testWidgets('no decimals in the costs or in the upkeep ($lang)', (tester) async {
        size(tester, 1140, 540);
        final c = MatchController(scenarioId: 'free_rescuer', difficulty: 'normal', seed: 4, config: NewGameConfig(role: 'rescuer', aiName: 'Agency-1'))..init();
        addTearDown(c.dispose);
        c.setSpeed(0);
        c.chooseStartRegion('amavi');
        c.setSpeed(0);
        c.state.globalVars.points = 600;
        await tester.pumpWidget(app(Scaffold(body: ListenableBuilder(listenable: c, builder: (context, _) => ControlScreen(controller: c, initialTab: 1, onClose: () {}))), lang: lang));
        await tester.pump();
        final decimal = RegExp(r'\d[.,]\d');
        final continents = (GameRepository.instance.regionsRaw['continents'] as List).cast<Map<String, dynamic>>();
        for (final k in continents) {
          for (final ch in ['fibre', 'cable', 'sat']) {
            final text = tester.widget<Text>(find.byKey(Key('cut_state_${k['id']}_$ch'))).data!;
            expect(decimal.hasMatch(text), isFalse, reason: '${k['id']} $ch: "$text"');
            expect(RegExp(r'\d').hasMatch(text), isTrue, reason: 'it still shows the cost');
          }
        }
        final continent = c.state.regions['amavi']!.continent;
        await tester.tap(find.byKey(Key('cut_${continent}_cable')));
        await tester.pump();
        final upkeep = tester.widget<Text>(find.byKey(const Key('isolation_upkeep'))).data!;
        expect(decimal.hasMatch(upkeep), isFalse, reason: upkeep);
        final shown = (c.isolationUpkeep * c.pointsScale).round();
        expect(upkeep, contains('$shown'), reason: 'the whole number of points a day: $upkeep');
        await tester.pumpWidget(const SizedBox());
      });
    }
  });

  group('the setup cards', () {
    Future<void> wizard(WidgetTester tester, {String lang = 'en'}) async {
      size(tester, 1280, 720);
      await tester.pumpWidget(app(const NewGameScreen(seed: 5), lang: lang));
      await tester.pump();
    }

    Future<void> next(WidgetTester tester) async {
      await tester.tap(find.byKey(const Key('setup_next')));
      await tester.pump();
    }

    for (final lang in ['ar', 'en', 'tr']) {
      testWidgets('each role card has three light lines: how you win, how you lose, your style ($lang)', (tester) async {
        await wizard(tester, lang: lang);
        final l = AppLocalizations.of(tester.element(find.byType(NewGameScreen)));
        final rogue = [l.setupRoleRogueL1, l.setupRoleRogueL2, l.setupRoleRogueL3];
        final rescuer = [l.setupRoleRescuerL1, l.setupRoleRescuerL2, l.setupRoleRescuerL3];
        for (final s in [...rogue, ...rescuer]) {
          expect(s.trim(), isNotEmpty);
        }
        expect(rogue.toSet().length, 3);
        expect(rescuer.toSet().length, 3);
        for (final s in rogue) {
          expect(find.descendant(of: find.byKey(const Key('role_rogue')), matching: find.text(s)), findsOneWidget, reason: s);
        }
        for (final s in rescuer) {
          expect(find.descendant(of: find.byKey(const Key('role_rescuer')), matching: find.text(s)), findsOneWidget, reason: s);
        }
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('the lit difficulty card keeps its three lines readable and its glow outside the card', (tester) async {
      await wizard(tester);
      await next(tester);
      await next(tester);
      final l = AppLocalizations.of(tester.element(find.byType(NewGameScreen)));
      await tester.tap(find.byKey(const Key('diff_hard')));
      await tester.pump();
      final lit = [l.setupDiffHardL1, l.setupDiffHardL2, l.setupDiffHardL3];
      // worst case behind the text: the deep blue ground with the lightest corner of a lit glass panel (12% white)
      final litGround = Color.alphaBlend(Colors.white.withValues(alpha: 0.12), AppColors.sea);
      final plainGround = Color.alphaBlend(Colors.white.withValues(alpha: 0.10), AppColors.sea);
      for (final s in lit) {
        final style = tester.widget<Text>(find.descendant(of: find.byKey(const Key('diff_hard')), matching: find.text(s))).style!;
        expect(contrast(style.color!, litGround), greaterThanOrEqualTo(7.0), reason: 'lit card line: $s');
      }
      for (final s in [l.setupDiffNormalL1, l.setupDiffExpertL1]) {
        final style = tester.widget<Text>(find.text(s)).style!;
        expect(contrast(style.color!, plainGround), greaterThanOrEqualTo(4.5), reason: 'plain card line: $s');
      }
      // the glow is outside only: a translucent panel lit from behind is what washed the lines out
      final containers = find.descendant(of: find.byKey(const Key('diff_hard')), matching: find.byType(Container)).evaluate().map((e) => e.widget as Container);
      final shadows = [for (final c in containers) if (c.decoration is BoxDecoration && (c.decoration as BoxDecoration).boxShadow != null) ...(c.decoration as BoxDecoration).boxShadow!];
      expect(shadows, isNotEmpty, reason: 'the selected card glows');
      for (final s in shadows) {
        expect(s.blurStyle, BlurStyle.outer);
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('the lab', () {
    Widget board({required String role, String lang = 'en', required double w, required double h}) => app(
          Scaffold(
            body: Center(
              child: SizedBox(
                width: w,
                height: h,
                child: LabBoard(
                  slots: GameRepository.instance.labSlots,
                  lang: lang,
                  role: role,
                  picks: const {},
                  isOwned: (_) => true,
                  costOf: (_) => 0,
                  borrowArmed: false,
                  onPick: (_, _) {},
                  discovered: 100,
                  borrowStrip: const SizedBox(),
                  startButton: const SizedBox(),
                ),
              ),
            ),
          ),
          lang: lang,
        );

    for (final (w, h) in [(1100.0, 560.0), (900.0, 420.0), (760.0, 330.0), (520.0, 330.0)]) {
      testWidgets('the options open beside the slot or below it, never over it, and inside the board: ${w.toInt()} x ${h.toInt()}', (tester) async {
        size(tester, 1200, 700);
        await tester.pumpWidget(board(role: 'rogue_ai', w: w, h: h));
        await tester.pump();
        final area = tester.getRect(find.byKey(const Key('lab_board')));
        for (final s in GameRepository.instance.labSlots) {
          final id = s['id'] as String;
          await tester.tap(find.byKey(Key('lab_slot_$id')));
          await tester.pump();
          final panel = tester.getRect(find.byKey(Key('lab_options_$id')));
          final slot = tester.getRect(find.byKey(Key('lab_slot_$id')));
          expect(panel.overlaps(slot), isFalse, reason: '$id: the panel covers its own slot at $w x $h');
          expect(panel.left, greaterThanOrEqualTo(area.left - 0.5), reason: '$id left');
          expect(panel.top, greaterThanOrEqualTo(area.top - 0.5), reason: '$id top');
          expect(panel.right, lessThanOrEqualTo(area.right + 0.5), reason: '$id right');
          expect(panel.bottom, lessThanOrEqualTo(area.bottom + 0.5), reason: '$id bottom');
          // the three options are all there and tappable
          for (final o in (s['options'] as List).cast<Map<String, dynamic>>()) {
            expect(find.byKey(Key('lab_opt_${o['id']}')), findsOneWidget);
          }
          await tester.tap(find.byKey(Key('lab_slot_$id'))); // the slot stays lit above the scrim: a second tap closes it
          await tester.pump();
          expect(find.byKey(Key('lab_options_$id')), findsNothing, reason: '$id closes');
        }
        await tester.pumpWidget(const SizedBox());
      });
    }

    testWidgets('the lab texts read on the role\'s points scale: +8 / +10 for the AI, +80 / +100 for the rescuer', (tester) async {
      size(tester, 1200, 700);
      final launch = GameRepository.instance.labSlots.firstWhere((s) => s['id'] == 'launch');
      final l1 = (launch['options'] as List).cast<Map<String, dynamic>>().firstWhere((o) => o['id'] == 'lab_l1');
      final second = GameRepository.instance.labOptions.firstWhere((o) => (o['effects'] as List).any((e) => (e as Map)['kind'] == 'second_chance_strength'));
      for (final (role, start, chance) in [('rogue_ai', '8', '10'), ('rescuer', '80', '100')]) {
        await tester.pumpWidget(board(role: role, w: 1100, h: 560));
        await tester.pump();
        await tester.tap(find.byKey(const Key('lab_slot_launch')));
        await tester.pump();
        expect(find.text('Start with $start extra points.'), findsOneWidget, reason: role);
        await tester.tap(find.byKey(const Key('lab_slot_launch')));
        await tester.pump();
        final secondSlot = GameRepository.instance.labSlots.firstWhere((s) => (s['options'] as List).any((o) => o['id'] == second['id']))['id'];
        await tester.tap(find.byKey(Key('lab_slot_$secondSlot')));
        await tester.pump();
        expect(find.text('The second chance gives $chance more points.'), findsOneWidget, reason: role);
        expect(l1['id'], 'lab_l1');
        await tester.pumpWidget(const SizedBox()); // a fresh board (and no open slot) for the next role
      }
      await tester.pumpWidget(const SizedBox());
    });

    test('PointsScale.fillLab: every marker is filled in every language, for both roles, in slots and in features', () {
      final repo = GameRepository.instance;
      var filled = 0;
      for (final o in [...repo.labOptions, ...repo.labFeatures]) {
        for (final lang in ['ar', 'en', 'tr']) {
          final raw = (o['description'] as Map)[lang] as String;
          for (final role in ['rogue_ai', 'rescuer']) {
            final text = PointsScale.fillLab(raw, o, role);
            expect(text.contains('{'), isFalse, reason: '${o['id']} $lang $role: $text');
            if (raw.contains('{pts}')) filled++;
          }
        }
      }
      expect(filled, greaterThanOrEqualTo(24), reason: 'four texts with a marker (two in slots, two in features) x 3 languages x 2 roles');
      Map<String, dynamic> feature(String id) => repo.labFeatures.firstWhere((o) => o['id'] == id);
      expect(PointsScale.fillLab('+{pts}', feature('lab_eco_1'), 'rogue_ai'), '+5');
      expect(PointsScale.fillLab('+{pts}', feature('lab_eco_1'), 'rescuer'), '+50');
      expect(PointsScale.fillLab('no marker', feature('lab_eco_1'), 'rescuer'), 'no marker');
    });
  });
}
