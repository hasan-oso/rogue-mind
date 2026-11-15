import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/num_format.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/match_save.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/lesson/lesson.dart';
import 'package:zerooversight/ui/lesson/lesson_plans.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/ai_screen.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';
import 'package:zerooversight/ui/widgets/world_sheet.dart';

import 'lesson_test_util.dart';

/// G12a: the two interactive spotlight lessons, walked step by step in a real (short, seeded) match with the real screens and the real
/// touches: the lit element exists, is on screen and is not covered; a touch outside it does nothing; an action step moves on only with
/// the real action; an explaining step only with "Got it"; the match is short, ends in a real win and a real result screen, and costs,
/// saves, shows and pays nothing. Arabic pictures of three steps of each lesson: docs/ref/g12a_learn_{ai,rescuer}_stepN_ar.png.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
    await GameRepository.instance.loadAll();
  });

  /// A snapshot of everything a stray touch could change.
  String snap(LessonDriver d) {
    final s = d.c.state;
    final g = s.globalVars;
    return '${d.lesson.index}|${d.lesson.pending}|${s.day}|${g.points}|${s.ownedAbilityIds.length}|${d.c.speed}|${d.c.selectedRegionId}|${d.c.baseRegionId}|'
        '${s.bubbles.length}|${s.teams.map((t) => t.phase).join(',')}|${d.c.activeIsolationCount}|${d.lesson.ctx.screen}|${d.lesson.ctx.tab.value}';
  }

  /// Walks every step of [kind]: checks the lit elements, the absorbed touches, the action / explain rule, the texts.
  Future<void> walk(WidgetTester tester, LearnLesson kind, {int expectedSteps = 17, int expectedGroups = 14}) async {
    final d = LessonDriver(tester, kind);
    await d.start();
    final plan = d.lesson.plan;
    expect(plan.steps.length, expectedSteps);
    expect(plan.groups, expectedGroups);
    expect(plan.groups, inInclusiveRange(12, 14), reason: 'the counter shows 12-14 things');
    final ids = <String>[];
    final l = await AppLocalizations.delegate.load(const Locale('en'));
    expect(d.c.state.globalVars.points, greaterThan(0));

    while (!d.lesson.closing) {
      await d.waitShown();
      final id = d.stepId;
      ids.add(id);
      final text = d.bubbleText;
      expect(text.trim(), isNotEmpty, reason: id);
      expect(RegExp(r'\{[a-zA-Z]+\}').hasMatch(text), isFalse, reason: 'no leftover placeholder in $id: $text');
      expect(find.byKey(const Key('lesson_skip')), findsOneWidget, reason: 'Skip is always there ($id)');
      expect(find.byKey(const Key('lesson_progress')), findsOneWidget);
      expect(find.text(l.lessonProgress(d.lesson.groupNumber, plan.groups)), findsOneWidget);
      if (d.step.lit.isNotEmpty) d.expectLitReachable();
      // G17: an element in the top band of the screen gets its bubble under it, never over the rest of the top row (the AI screen's tabs)
      if (d.step.lit.isNotEmpty && find.byKey(const Key('lesson_bubble')).evaluate().isNotEmpty) {
        final union = d.shapes().map((x) => x.bounds).reduce((a, b) => a.expandToInclude(b));
        if (union.center.dy < d.screen.height * 0.30) {
          expect(tester.getRect(find.byKey(const Key('lesson_bubble'))).top, greaterThanOrEqualTo(union.bottom - 1), reason: 'the bubble of $id sits under its element');
        }
      }
      if (id == 'a_country') expect(text, contains('Zevex-42'), reason: 'G17: the first step names the AI');

      // G17: the clock stands still while a step is showing; a window that closes and gives the old speed back is undone at once
      expect(d.c.speed, 0, reason: 'the clock stands still while $id shows');
      if (id != 'a_speed') {
        d.c.setSpeed(1);
        await d.frame();
        expect(d.c.speed, 0, reason: 'a speed given back by a closing window is taken away again ($id)');
        expect(d.stepId, id);
      }

      // a touch on a dark place does nothing
      final dark = d.darkPoint();
      expect(dark, isNotNull, reason: id);
      expect(d.absorbedAt(dark!), isTrue, reason: 'the dim layer absorbs a touch outside the lit element ($id)');
      final before = snap(d);
      await tester.tapAt(dark);
      await d.frame();
      if (id != 'a_bubble' && id != 'a_strike' && id != 'r_result') expect(snap(d), before, reason: 'a touch on the dark did nothing ($id)');
      expect(d.stepId, id);

      if (d.step.isAction) {
        expect(find.byKey(const Key('lesson_gotit')), findsNothing, reason: 'an action step has no Got it ($id)');
        // time passing alone does not move an action step on
        await tester.pump(const Duration(milliseconds: 100));
        expect(d.stepId, id);
        await d.act();
        expect(d.stepId, isNot(id), reason: 'the real action moved $id on');
      } else {
        expect(find.byKey(const Key('lesson_gotit')), findsOneWidget, reason: id);
        if (d.step.lit.isNotEmpty) {
          // an explaining step does not even let the lit element be touched: only the button goes on
          final b = snap(d);
          await tester.tapAt(d.pointIn(d.shapes().first));
          await d.frame();
          expect(snap(d), b, reason: 'the lit element of an explaining step ignores touches ($id)');
          expect(d.stepId, id);
        }
        await d.gotIt();
        if (!d.lesson.closing) expect(d.stepId, isNot(id), reason: 'Got it moved $id on');
      }
    }
    expect(ids.length, expectedSteps);
    expect(ids.toSet().length, expectedSteps, reason: 'every step once');
    expect(d.lesson.closing, isTrue);
    expect(find.byKey(const Key('lesson_bubble')), findsNothing, reason: 'the closing run only keeps Skip');
    expect(find.byKey(const Key('lesson_skip')), findsOneWidget);

    // the closing run: the match is played out to its eased win and a real result screen
    for (var i = 0; i < 400 && find.byType(MatchResultScreen).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      // G18: the window «the lesson is over, the rest of the days will be sped up» comes first; its button starts the closing run
      if (find.byKey(const Key('lesson_end_ok')).evaluate().isNotEmpty) await tester.tap(find.byKey(const Key('lesson_end_ok')));
    }
    expect(find.byType(MatchResultScreen), findsOneWidget, reason: 'a real result screen');
    expect(d.c.isFinished, isTrue);
    expect(d.c.endingId, anyOf('win', 'narrowWin'));
    expect(d.c.state.day, lessThanOrEqualTo(LessonPlans.lessonDays));
    expect(find.byKey(const Key('lesson_skip')), findsNothing, reason: 'the lesson ends with the match');
    expect(find.byKey(const Key('result_title')), findsOneWidget);
    expect(find.byKey(const Key('result_replay')), findsNothing, reason: 'no replay costing energy');
    expect(find.byKey(const Key('result_share')), findsNothing, reason: 'no share / rewards UI');
    expect(find.textContaining('${LessonPlans.lessonDays}'), findsWidgets, reason: 'the result counts the 60 days of the lesson, not 240');
    expect(find.textContaining('240'), findsNothing);
    await tester.tap(find.byKey(const Key('result_continue')));
    await d.frame();
    expect(find.byType(MatchResultScreen), findsNothing);
    await d.leave();
  }

  group('the AI lesson', () {
    testWidgets('every step: lit element reachable, dark touches absorbed, action / explain rule, a real win and result', (tester) async {
      await walk(tester, LearnLesson.ai);
    });

    testWidgets('the steps are in the real order of the screens', (tester) async {
      final plan = LessonPlans.of(LearnLesson.ai);
      expect(plan.steps.map((s) => s.id).toList(), [
        'a_country', 'a_start', 'a_speed', 'a_points', 'a_bubble', 'a_news', 'a_strip', 'a_ai_btn', 'a_tabs', 'a_node', 'a_upgrade', 'a_close', 'a_world_btn', 'a_circle', 'a_contain', 'a_strike', 'a_finish', //
      ]);
      final actions = plan.steps.where((s) => s.isAction).map((s) => s.id).toList();
      expect(actions, ['a_country', 'a_start', 'a_speed', 'a_bubble', 'a_ai_btn', 'a_node', 'a_upgrade', 'a_close', 'a_world_btn']);
    });

    testWidgets('the facts fall on the expected days: the first bubble, the strike warning five days ahead, the real screens open', (tester) async {
      final d = LessonDriver(tester, LearnLesson.ai);
      await d.start();
      expect(d.c.state.day, 0);
      expect(d.c.speed, 0, reason: 'the match waits while the lesson talks');
      await d.goTo('a_bubble');
      expect(d.c.state.day, LessonPlans.bubbleDay, reason: 'the bubble appears on the lesson\'s day');
      expect(d.c.state.bubbles.single.id, LessonPlans.bubbleId);
      expect(d.c.state.bubbles.single.regionId, LessonPlans.startRegion);
      expect(d.c.state.globalVars.points, greaterThan(0));
      await d.goTo('a_ai_btn');
      await d.act();
      expect(find.byType(AiScreen), findsOneWidget);
      expect(find.byKey(const Key('lesson_bubble')), findsOneWidget, reason: 'the lesson stays above the screen it opened');
      await d.goTo('a_node');
      expect(d.lesson.ctx.tab.value, 1);
      final node = d.lesson.ctx.varS('node');
      expect(node, isNotEmpty);
      expect(d.c.state.globalVars.points, greaterThanOrEqualTo(d.c.abilityCost(node)), reason: 'enough points for the lit node');
      await d.goTo('a_world_btn');
      await d.act();
      expect(find.byType(WorldSheet), findsOneWidget);
      await d.goTo('a_strike');
      expect(d.c.strikeWarned, isTrue);
      expect(d.c.state.day, LessonPlans.strikeDay - GameRepository.instance.strikeWarnDays, reason: 'the warning is on the news bar five days before the hit');
      expect(find.byType(WorldSheet), findsNothing, reason: 'the lesson closed the World screen');
      expect(d.bubbleText, contains('${GameRepository.instance.strikeWarnDays}'), reason: 'the days of the warning are read from the data');
      await d.leave();
    });

    testWidgets('the texts read their numbers from the match: the price of the lit ability is the one the screen shows', (tester) async {
      final d = LessonDriver(tester, LearnLesson.ai);
      await d.start();
      await d.goTo('a_upgrade');
      final price = (d.c.abilityCost(d.lesson.ctx.varS('node')) * d.c.pointsScale).round();
      expect(d.bubbleText, contains('$price'));
      expect(find.byKey(const Key('ai_detail_cost')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('ai_detail_cost'))).data, contains('$price'), reason: 'the node details show the same price');
      await d.leave();
    });
  });

  group('the rescuer lesson', () {
    testWidgets('every step: lit element reachable, dark touches absorbed, action / explain rule, a real win and result', (tester) async {
      await walk(tester, LearnLesson.rescuer, expectedGroups: 13);
    });

    testWidgets('the steps are in the real order of the screens', (tester) async {
      final plan = LessonPlans.of(LearnLesson.rescuer);
      expect(plan.steps.map((s) => s.id).toList(), [
        'r_authority', 'r_points', 'r_base', 'r_confirm', 'r_unknown', 'r_control', 'r_ops_tab', 'r_drag', 'r_result', 'r_isolate', 'r_resp_tab', 'r_node', 'r_buy', 'r_world_btn', 'r_intel', 'r_drain', 'r_finish', //
      ]);
    });

    testWidgets('the team, the investigation, the isolation and the ability are real: the days, the price and the authority come from the match', (tester) async {
      final d = LessonDriver(tester, LearnLesson.rescuer);
      await d.start();
      await d.goTo('r_unknown');
      final target = d.lesson.ctx.varS('target');
      expect(d.c.state.regions[target]!.isRevealed, isFalse);
      expect(d.c.state.regions[target]!.aiPresence, greaterThan(0), reason: 'the AI really is there: the injected fact');
      await d.goTo('r_drag');
      expect(find.byType(ControlScreen), findsOneWidget);
      expect(d.lesson.ctx.tab.value, 3);
      expect(d.shapes().length, 2, reason: 'the team and the country it is dragged onto');
      await d.act();
      expect(d.stepId, 'r_result');
      await d.waitShown();
      expect(d.c.state.regions[target]!.isRevealed, isTrue, reason: 'the investigation really finished');
      expect(find.byType(ControlScreen), findsNothing);
      final days = d.c.state.day - (d.lesson.ctx.vars['sentDay'] as int);
      expect(days, inInclusiveRange(1, 4), reason: 'a short mission (the lesson\'s script)');
      expect(d.bubbleText, contains('$days days'));
      expect(d.bubbleText, contains(MatchController.regionNameFor(target, 'en')));
      await d.gotIt();
      expect(d.stepId, 'r_isolate');
      final cont = d.c.state.regions[target]!.continent;
      final inside = d.c.state.regions.values.where((r) => r.continent == cont).length;
      final q = d.c.isolationQuote(continent: cont, channel: 'fibre');
      expect(q.justified, isTrue, reason: 'a known infected continent: the price is the justified one');
      final auth = d.c.isolationAuthorityPer10Days('fibre', countries: inside, justified: q.justified);
      expect(d.bubbleText, contains('${q.payment}'));
      expect(d.bubbleText, contains('$auth'));
      expect(d.bubbleText.contains('per day'), isFalse, reason: 'no per-day cost anywhere');
      final card = find.byKey(Key('cut_state_${cont}_fibre'));
      expect(tester.widget<Text>(card).data, contains('${q.payment}'), reason: 'the card shows the same one-time payment');
      expect(tester.widget<Text>(card).data, contains('$auth'), reason: 'and the same authority effect, on one line');
      final pointsBefore = d.c.state.globalVars.points;
      await d.act();
      expect(d.c.activeIsolationCount, inside);
      expect(d.c.state.globalVars.points, lessThan(pointsBefore), reason: 'the payment was made, once');
      await d.goTo('r_buy');
      final ability = d.lesson.ctx.varS('node');
      expect(d.c.state.globalVars.points, greaterThanOrEqualTo(d.c.abilityCost(ability)));
      await d.act();
      expect(d.c.state.ownedAbilityIds, contains(ability));
      await d.goTo('r_intel');
      expect(find.byType(RescuerWorldScreen), findsOneWidget);
      expect(d.lesson.ctx.tab.value, 1);
      await d.gotIt();
      expect(d.stepId, 'r_drain');
      expect(d.lesson.ctx.tab.value, 0);
      expect(find.byKey(const Key('rworld_authority')), findsOneWidget);
      await d.leave();
    });

    testWidgets('dropping the team on any other country does nothing: only the lit country takes it', (tester) async {
      final d = LessonDriver(tester, LearnLesson.rescuer);
      await d.start();
      await d.goTo('r_drag');
      final target = d.lesson.ctx.varS('target');
      final others = [for (final r in d.c.state.regions.values) if (!r.isRevealed && r.id != target && find.byKey(Key('drop_${r.id}')).evaluate().isNotEmpty) r.id];
      expect(others, isNotEmpty);
      final onOther = tester.getCenter(find.byKey(Key('drop_${others.first}')));
      final s = d.shapes();
      await d.drag(from: s[0], to: s[1], dropAt: onOther);
      expect(d.stepId, 'r_drag');
      expect(d.c.teams.every((t) => t.isIdle), isTrue, reason: 'no team was sent');
      await d.act();
      expect(d.stepId, 'r_result');
      await d.leave();
    });

    testWidgets('the Send button inside the lit country also counts: it is the same real action', (tester) async {
      final d = LessonDriver(tester, LearnLesson.rescuer);
      await d.start();
      await d.goTo('r_drag');
      final target = d.lesson.ctx.varS('target');
      await tester.tap(find.byKey(Key('send_$target')));
      await d.frame();
      expect(d.stepId, 'r_result');
      await d.leave();
    });
  });

  group('both lessons', () {
    testWidgets('only the lit country takes a touch on the map; the others are ignored', (tester) async {
      final d = LessonDriver(tester, LearnLesson.ai);
      await d.start();
      expect(d.stepId, 'a_country');
      final good = d.pointIn(d.shapes().first);
      // a point on the map well away from the lit country and from the bubble: absorbed, nothing selected
      final far = Offset(good.dx < d.screen.width / 2 ? d.screen.width * 0.85 : d.screen.width * 0.15, d.screen.height * 0.45);
      expect(d.absorbedAt(far), isTrue);
      await tester.tapAt(far);
      await d.frame();
      expect(d.c.selectedRegionId, isNull);
      expect(d.stepId, 'a_country');
      await tester.tapAt(good);
      await d.frame();
      expect(d.c.selectedRegionId, LessonPlans.startRegion);
      expect(d.stepId, 'a_start');
      await d.leave();
    });

    testWidgets('Skip leaves at once: nothing is saved, paid or changed, from any step', (tester) async {
      final p = ProgressService.instance..resetForTests();
      final before = (p.research, p.totalWins, p.rescuerUnlocked, p.unlockedAiTypes.length, p.unlockedScenarios.length, p.rescuerIntroShown);
      for (final kind in LearnLesson.values) {
        final d = LessonDriver(tester, kind);
        await d.start();
        await d.goTo(kind == LearnLesson.ai ? 'a_ai_btn' : 'r_control');
        await d.act(); // a screen is open: Skip still works over it
        await tester.tap(find.byKey(const Key('lesson_skip')));
        await d.frame();
        expect(find.byKey(const Key('lesson_skip')), findsNothing);
        expect(find.byKey(const Key('lesson_bubble')), findsNothing);
        expect(d.c.speed, 0, reason: 'the clock stopped');
        await d.c.saveNow();
        expect(await MatchSaveStore.load(), isNull, reason: 'a lesson is never saved');
        final after = (p.research, p.totalWins, p.rescuerUnlocked, p.unlockedAiTypes.length, p.unlockedScenarios.length, p.rescuerIntroShown);
        expect(after, before);
        await d.leave();
      }
    });

    testWidgets('no ad of any kind: no banner, no rewarded button, no x2/x4 offer, no ad hook', (tester) async {
      final d = LessonDriver(tester, LearnLesson.ai);
      await d.start();
      expect(find.byKey(const Key('speed_2')), findsNothing, reason: 'x2 and x4 open with an ad');
      expect(find.byKey(const Key('speed_4')), findsNothing);
      for (final hook in const ['intel_report', 'research_boost', 'quick_response', 'delay_opponent', 'extra_team', 'reveal_region', 'undo_half', 'speed_x2', 'double_reward', 'second_chance']) {
        expect(d.c.adBlock(hook), isNotNull, reason: 'no ad hook in a lesson: $hook');
      }
      await d.goTo('a_tabs');
      expect(find.byType(AiScreen), findsOneWidget);
      expect(find.byKey(const Key('ad_research_boost')), findsNothing, reason: 'no "+points for an ad" button on the AI screen');
      await d.leave();
      final r = LessonDriver(tester, LearnLesson.rescuer);
      await r.start();
      await r.goTo('r_ops_tab');
      await r.act();
      expect(find.byKey(const Key('ad_extra_team')), findsNothing);
      await r.goTo('r_intel');
      expect(find.byKey(const Key('ad_intel_report')), findsNothing, reason: 'no intelligence-report ad button');
      await r.leave();
    });

    testWidgets('a lesson never changes the energy, the research or the unlocks, even through to its result', (tester) async {
      final p = ProgressService.instance..resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      final before = (p.research, p.totalWins, p.rescuerUnlocked, p.unlockedAiTypes.length, p.unlockedScenarios.length, p.energy.current(DateTime.now()));
      final d = LessonDriver(tester, LearnLesson.ai);
      await d.start();
      await d.goTo('a_finish');
      await d.gotIt();
      for (var i = 0; i < 400 && find.byType(MatchResultScreen).evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        // G18: the window «the lesson is over, the rest of the days will be sped up» comes first; its button starts the closing run
        if (find.byKey(const Key('lesson_end_ok')).evaluate().isNotEmpty) await tester.tap(find.byKey(const Key('lesson_end_ok')));
      }
      expect(find.byType(MatchResultScreen), findsOneWidget);
      final after = (p.research, p.totalWins, p.rescuerUnlocked, p.unlockedAiTypes.length, p.unlockedScenarios.length, p.energy.current(DateTime.now()));
      expect(after, before);
      expect(await MatchSaveStore.load(), isNull);
      await d.leave();
    });

    for (final (code, gotIt, skip) in [('ar', 'فهمت', 'تخطي الدرس'), ('tr', 'Anladım', 'Dersi geç'), ('en', 'Got it', 'Skip lesson')]) {
      testWidgets('$code: every text of both lessons is translated, in Latin digits, and the buttons say $gotIt / $skip', (tester) async {
        final l = await AppLocalizations.delegate.load(Locale(code));
        final en = await AppLocalizations.delegate.load(const Locale('en'));
        expect(l.lessonGotIt, gotIt);
        expect(l.lessonSkip, skip);
        for (final kind in LearnLesson.values) {
          final d = LessonDriver(tester, kind);
          await d.start(locale: code);
          expect(find.text(skip), findsOneWidget);
          var guard = 0;
          while (!d.lesson.closing && guard++ < 40) {
            await d.waitShown();
            final text = d.bubbleText;
            expect(text.trim(), isNotEmpty);
            expect(RegExp(r'\{[a-zA-Z]+\}').hasMatch(text), isFalse, reason: '$code ${d.stepId}: $text');
            expect(RegExp('[٠-٩۰-۹]').hasMatch(text), isFalse, reason: '$code uses Latin digits: $text');
            if (code != 'en') {
              final enText = d.step.text(en, NumFmt.latin(), d.lesson.ctx);
              expect(text, isNot(enText), reason: '$code ${d.stepId} is translated');
            }
            if (!d.step.isAction) expect(find.text(d.lesson.isLast ? l.lessonFinish : gotIt), findsOneWidget, reason: '$code ${d.stepId}');
            if (d.step.isAction) {
              await d.act();
            } else {
              await d.gotIt();
            }
          }
          await d.leave();
        }
      });
    }
  });

  group('golden pictures (Arabic)', () {
    Future<bool> loadFonts() async {
      final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
      if (fontFile.path.isEmpty) return false;
      await (FontLoader('G12aArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
      final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
      if (icons.existsSync()) {
        await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
      }
      return true;
    }

    Future<void> capture(WidgetTester tester, GlobalKey key, String file) async {
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2.0);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      expect(File(file).lengthSync(), greaterThan(15000));
    }

    Future<void> picture(WidgetTester tester, LearnLesson kind, List<String> stepIds, String name) async {
      final d = LessonDriver(tester, kind);
      final key = GlobalKey();
      await tester.runAsync(() => SvgIcons.preload(['tab_control', 'tab_isolate', 'tab_response', 'tab_ops', 'tab_ai', 'tab_spread', 'tab_abilities', 'tab_resist', 'cable', 'satellite', 'authority', 'globe', 'points', 'research']));
      await d.start(locale: 'ar', fontFamily: 'G12aArabic', wrap: (child) => RepaintBoundary(key: key, child: child));
      for (final id in stepIds) {
        await d.goTo(id);
        await tester.pump(const Duration(milliseconds: 300));
        await capture(tester, key, 'docs/ref/g12a_learn_${name}_step${d.lesson.index + 1}_ar.png');
      }
      await d.leave();
    }

    testWidgets('four steps of the AI lesson: the country on the map, the first bubble (twice as big, G12b), the three cells, the upgrade with its bars', (tester) async {
      if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
      await picture(tester, LearnLesson.ai, ['a_country', 'a_bubble', 'a_strip', 'a_upgrade'], 'ai');
    });

    testWidgets('three steps of the rescuer lesson: authority, dragging the team, the isolation price', (tester) async {
      if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
      await picture(tester, LearnLesson.rescuer, ['r_authority', 'r_drag', 'r_isolate'], 'rescuer');
    });
  });
}
