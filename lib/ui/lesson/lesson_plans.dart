import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../screens/ai_screen.dart';
import 'lesson.dart';
import '../../core/plurals.dart';

/// The two interactive lessons (G12a): their match scripts (what the engine forces on which day, see [TutorialScript]) and their
/// steps, in the order of the real screens. Ids and a few days only: every number a text shows (a price, an authority effect, the days
/// of a strike warning, the days a team needed) is read from the match at the moment the step is shown, never written here.
class LessonPlans {
  LessonPlans._();

  /// The fixed seeds of the two lesson matches.
  static const int aiSeed = 7;
  static const int rescuerSeed = 11;

  /// The country both lessons point at to start (large, central, always on screen at the fitted map).
  static const String startRegion = 'amavi'; // l10n-ok: region id

  /// The days the lessons pace: the bubble of the AI lesson appears on day 2, its strike hits on day 17 (announced five days before,
  /// by the ordinary strike rules), and both end in a win on day 60.
  static const int bubbleDay = 2;
  static const int strikeDay = 17;
  static const int lessonDays = 60;
  static const String bubbleId = 'lesson_first_bubble'; // l10n-ok: bubble id

  static int seedOf(LearnLesson k) => k == LearnLesson.ai ? aiSeed : rescuerSeed;

  /// The cheapest ability of [branches] the player can buy now (no prerequisite open, no conflict), by the engine's own price.
  static String? cheapestRoot(MatchController c, List<String> branches) {
    final owned = c.state.ownedAbilityIds;
    String? best;
    var bestCost = 1 << 30;
    for (final a in GameRepository.instance.abilitiesForRole(c.state.role)) {
      final id = a['id'] as String;
      if (!branches.contains(a['category']) || owned.contains(id)) continue;
      if (!(a['requires'] as List? ?? const []).every(owned.contains)) continue;
      if ((a['conflicts'] as List? ?? const []).any(owned.contains)) continue;
      final cost = c.abilityCost(id);
      if (cost < bestCost) {
        bestCost = cost;
        best = id;
      }
    }
    return best;
  }

  /// The same pick from the data alone (before a match exists): used for the points the lesson starts with.
  static String? _cheapestInData(String role, List<String> branches) {
    String? best;
    num bestCost = double.infinity;
    for (final a in GameRepository.instance.abilitiesForRole(role)) {
      if (!branches.contains(a['category']) || (a['requires'] as List? ?? const []).isNotEmpty) continue;
      if ((a['baseCost'] as num) < bestCost) {
        bestCost = a['baseCost'] as num;
        best = a['id'] as String;
      }
    }
    return best;
  }

  /// The match script of a lesson.
  static TutorialScript scriptOf(LearnLesson k) {
    if (k == LearnLesson.ai) {
      final node = _cheapestInData('rogue_ai', AiScreen.tabBranches[1]);
      return TutorialScript(
        finalDay: lessonDays,
        startFacts: [if (node != null) TutorialAffordAbility(node)],
        beats: const [TutorialBeat(bubbleDay, [TutorialBubble(id: bubbleId)])],
        strikeHitDay: strikeDay,
      );
    }
    final node = _cheapestInData('rescuer', _responseBranches);
    return TutorialScript(
      finalDay: lessonDays,
      startFacts: [if (node != null) TutorialAffordAbility(node)],
      maxTeamTravelDays: 2,
      maxInvestigateDays: 1,
    );
  }

  static const List<String> _responseBranches = ['infrastructure', 'society', 'response'];

  static LessonPlan of(LearnLesson k) => k == LearnLesson.ai ? _ai() : _rescuer();

  // ---------- the AI's lesson: 17 steps in 14 groups ----------

  static LessonPlan _ai() {
    Key nodeKey(LessonCtx x) => Key('node_${x.varS('node')}');
    return LessonPlan(kind: LearnLesson.ai, steps: [
      // 1  the map and the start country: tap it
      LessonStep(
        id: 'a_country', // l10n-ok: step id
        group: 1,
        text: (l, nf, x) => '${l.lessonAName(x.c.aiName)}\n${l.lessonACountry}', // l10n-ok: G17 the name of the AI first, so it is not taken for another AI
        lit: [RegionLit((_) => startRegion)],
        onlyRegion: (_) => startRegion,
        done: (x) => x.pendingBase == startRegion,
      ),
      // 2  "start here"
      LessonStep(
        id: 'a_start', // l10n-ok: step id
        group: 1,
        text: (l, nf, x) => l.lessonAStart,
        lit: const [KeyLit(Key('start_choice_confirm'))],
        done: (x) => x.c.baseRegionId != null,
      ),
      // 3  day and speed: tap x1
      LessonStep(
        id: 'a_speed', // l10n-ok: step id
        group: 2,
        text: (l, nf, x) => l.lessonASpeed,
        lit: const [KeyLit(Key('topbar_day')), KeyLit(Key('speed_1'))],
        done: (x) => x.c.speed == 1,
      ),
      // 4  points
      LessonStep(id: 'a_points', group: 3, text: (l, nf, x) => l.lessonAPoints, lit: const [KeyLit(Key('topbar_points'))]), // l10n-ok: step id
      // 5  the first bubble (the clock runs until it appears), tap it
      LessonStep(
        id: 'a_bubble', // l10n-ok: step id
        group: 4,
        text: (l, nf, x) => l.lessonABubble,
        runUntil: (x) => x.c.state.bubbles.any((b) => b.id == bubbleId),
        lit: [BubbleLit((_) => bubbleId)],
        done: (x) => !x.c.state.bubbles.any((b) => b.id == bubbleId),
      ),
      // 6  the news bar
      LessonStep(id: 'a_news', group: 5, text: (l, nf, x) => l.lessonANews, lit: const [KeyLit(Key('btn_newslog'))]), // l10n-ok: step id
      // 7  the three info cells: breached / the selected country / contained
      LessonStep(
        id: 'a_strip', // l10n-ok: step id
        group: 6,
        text: (l, nf, x) => l.lessonAStrip,
        lit: const [KeyLit(Key('info_strip'))],
        onEnter: (x) => x.c.selectRegion(x.c.baseRegionId),
      ),
      // 8  the AI button: tap
      LessonStep(
        id: 'a_ai_btn', // l10n-ok: step id
        group: 7,
        text: (l, nf, x) => l.lessonAAiButton,
        lit: const [KeyLit(Key('btn_ai'))],
        onEnter: (x) => x.c.selectRegion(null),
        done: (x) => x.screen == 'ai',
      ),
      // 9  the tabs
      LessonStep(id: 'a_tabs', group: 8, text: (l, nf, x) => l.lessonATabs, lit: const [KeyLit(Key('ai_tabs'))]), // l10n-ok: step id
      // 10  select a node: tap it
      LessonStep(
        id: 'a_node', // l10n-ok: step id
        group: 8,
        text: (l, nf, x) => l.lessonANode,
        lit: [KeyLit.of(nodeKey)],
        onEnter: (x) {
          x.selectedNode = null;
          x.tab.value = 1;
          final id = cheapestRoot(x.c, AiScreen.tabBranches[1]);
          x.vars['node'] = id;
          if (id != null) x.c.inject(TutorialAffordAbility(id));
        },
        done: (x) => x.selectedNode != null && x.selectedNode == x.vars['node'],
      ),
      // 11  the three bars and the price: upgrade
      LessonStep(
        id: 'a_upgrade', // l10n-ok: step id
        group: 9,
        text: (l, nf, x) => l.lessonAUpgrade(Plurals.points(l, x.c.abilityCost(x.varS('node')) * x.c.pointsScale)),
        lit: const [KeyLit(Key('ai_upgrade')), KeyLit(Key('ai_bars'))],
        done: (x) => x.c.state.ownedAbilityIds.contains(x.vars['node']),
      ),
      // 12  close
      LessonStep(
        id: 'a_close', // l10n-ok: step id
        group: 10,
        text: (l, nf, x) => l.lessonAClose,
        lit: const [KeyLit(Key('ai_close'))],
        done: (x) => x.screen == 'none',
      ),
      // 13  the World button: tap
      LessonStep(
        id: 'a_world_btn', // l10n-ok: step id
        group: 11,
        text: (l, nf, x) => l.lessonAWorldButton,
        lit: const [KeyLit(Key('btn_world'))],
        onEnter: (x) => x.tab.value = 0,
        done: (x) => x.screen == 'world',
      ),
      // 14  the circle
      LessonStep(id: 'a_circle', group: 12, text: (l, nf, x) => l.lessonACircle, lit: const [KeyLit(Key('aiworld_ring'))]), // l10n-ok: step id
      // 15  human containment
      LessonStep(
        id: 'a_contain', // l10n-ok: step id
        group: 12,
        text: (l, nf, x) => l.lessonAContain,
        lit: const [KeyLit(Key('aiworld_containment'))],
        onEnter: (x) => x.tab.value = 1,
      ),
      // 16  the big strike and its warning: the clock runs until the warning is on the news bar
      LessonStep(
        id: 'a_strike', // l10n-ok: step id
        group: 13,
        text: (l, nf, x) => l.lessonAStrike(Plurals.days(l, GameRepository.instance.strikeWarnDays)),
        onEnter: (x) => x.closeScreens(),
        runUntil: (x) => x.c.strikeWarned,
        lit: const [KeyLit(Key('btn_newslog'))],
      ),
      // 17  the end
      LessonStep(id: 'a_finish', group: 14, text: (l, nf, x) => l.lessonAFinish), // l10n-ok: step id
    ]);
  }

  // ---------- the rescuer's lesson: 17 steps in 13 groups ----------

  /// The unknown country the lesson sends the team to: the first of the list the Operations tab shows (the nearest one).
  static String nearestUnknown(MatchController c) {
    final unknown = c.state.regions.values.where((r) => !r.isRevealed).toList()..sort((a, b) => (c.teamDays(a.id) ?? 0).compareTo(c.teamDays(b.id) ?? 0));
    return unknown.first.id;
  }

  static LessonPlan _rescuer() {
    String target(LessonCtx x) => x.varS('target');
    String continent(LessonCtx x) => x.c.state.regions[target(x)]?.continent ?? '';
    Key cutKey(LessonCtx x) => Key('cut_${continent(x)}_fibre');
    return LessonPlan(kind: LearnLesson.rescuer, steps: [
      LessonStep(id: 'r_authority', group: 1, text: (l, nf, x) => l.lessonRAuthority, lit: const [KeyLit(Key('topbar_authority'))]), // l10n-ok: step id
      LessonStep(id: 'r_points', group: 2, text: (l, nf, x) => l.lessonRPoints, lit: const [KeyLit(Key('topbar_points'))]), // l10n-ok: step id
      // 3  the agency base: tap a country, then "start here"
      LessonStep(
        id: 'r_base', // l10n-ok: step id
        group: 3,
        text: (l, nf, x) => l.lessonRBase,
        lit: [RegionLit((_) => startRegion)],
        onlyRegion: (_) => startRegion,
        done: (x) => x.pendingBase == startRegion,
      ),
      LessonStep(
        id: 'r_confirm', // l10n-ok: step id
        group: 3,
        text: (l, nf, x) => l.lessonRConfirm,
        lit: const [KeyLit(Key('start_choice_confirm'))],
        done: (x) => x.c.baseRegionId != null,
      ),
      // 5  the unknown country "???"
      LessonStep(
        id: 'r_unknown', // l10n-ok: step id
        group: 4,
        text: (l, nf, x) => l.lessonRUnknown,
        lit: [RegionLit(target)],
        onEnter: (x) {
          final id = nearestUnknown(x.c);
          x.vars['target'] = id;
          x.c.inject(TutorialPresence(regionId: id)); // the AI really is there: the investigation will find it
          x.c.selectRegion(null);
        },
      ),
      // 6  the Control button, 7  the Operations tab
      LessonStep(
        id: 'r_control', // l10n-ok: step id
        group: 5,
        text: (l, nf, x) => l.lessonRControl,
        lit: const [KeyLit(Key('btn_ai'))],
        onEnter: (x) => x.tab.value = 0,
        done: (x) => x.screen == 'control',
      ),
      LessonStep(
        id: 'r_ops_tab', // l10n-ok: step id
        group: 5,
        text: (l, nf, x) => l.lessonROpsTab,
        lit: const [KeyLit(Key('ai_tab_3'))],
        done: (x) => x.screen == 'control' && x.tab.value == 3,
      ),
      // 8  drag the team onto the lit country
      LessonStep(
        id: 'r_drag', // l10n-ok: step id
        group: 6,
        text: (l, nf, x) => l.lessonRDrag(MatchController.regionNameFor(target(x), l.localeName)),
        lit: [KeyLit.of((x) => Key('drag_team_${x.c.teams.firstWhere((t) => t.isIdle, orElse: () => x.c.teams.first).id}')), KeyLit.of((x) => Key('drop_${target(x)}'))],
        done: (x) => x.c.teams.any((t) => !t.isIdle && t.targetId == target(x)) || (x.c.state.regions[target(x)]?.isRevealed ?? false),
      ),
      // 9  the result of the investigation, some days later (the clock runs until the country is known)
      LessonStep(
        id: 'r_result', // l10n-ok: step id
        group: 7,
        text: (l, nf, x) => l.lessonRResult(Plurals.days(l, x.c.state.day - (x.vars['sentDay'] as int? ?? x.c.state.day)), MatchController.regionNameFor(target(x), l.localeName)),
        onEnter: (x) {
          x.vars['sentDay'] = x.c.state.day;
          x.closeScreens();
        },
        runUntil: (x) => x.c.state.regions[target(x)]?.isRevealed ?? true,
        onReady: (x) => x.focusOn([target(x)]),
        lit: [RegionLit(target)],
      ),
      // 10  isolation: the Isolation tab opens by itself; isolate the lit continent and read the price
      LessonStep(
        id: 'r_isolate', // l10n-ok: step id
        group: 8,
        text: (l, nf, x) {
          final cont = continent(x);
          final inside = x.c.state.regions.values.where((r) => r.continent == cont).length;
          final q = x.c.isolationQuote(continent: cont, channel: 'fibre');
          return l.lessonRIsolate(Plurals.points(l, q.payment), nf.n(x.c.isolationAuthorityPer10Days('fibre', countries: inside, justified: q.justified)));
        },
        onEnter: (x) {
          x.c.inject(TutorialAffordIsolation(continent(x), 'fibre'));
          x.showScreen('control', tab: 1);
        },
        lit: [KeyLit.of(cutKey)],
        done: (x) => x.c.state.regions.values.where((r) => r.continent == continent(x)).every((r) => x.c.isolationsOf(r.id).contains('fibre')),
      ),
      // 11  the Response tab, 12  the lit ability, 13  buy it
      LessonStep(
        id: 'r_resp_tab', // l10n-ok: step id
        group: 9,
        text: (l, nf, x) => l.lessonRRespTab,
        lit: const [KeyLit(Key('ai_tab_2'))],
        done: (x) => x.screen == 'control' && x.tab.value == 2,
      ),
      LessonStep(
        id: 'r_node', // l10n-ok: step id
        group: 9,
        text: (l, nf, x) => l.lessonRNode,
        lit: [KeyLit.of((x) => Key('node_${x.varS('node')}'))],
        onEnter: (x) {
          x.selectedNode = null;
          final id = cheapestRoot(x.c, _responseBranches);
          x.vars['node'] = id;
          if (id != null) x.c.inject(TutorialAffordAbility(id));
        },
        done: (x) => x.selectedNode != null && x.selectedNode == x.vars['node'],
      ),
      LessonStep(
        id: 'r_buy', // l10n-ok: step id
        group: 9,
        text: (l, nf, x) => l.lessonRBuy(Plurals.points(l, x.c.abilityCost(x.varS('node')) * x.c.pointsScale)),
        lit: const [KeyLit(Key('ai_upgrade'))],
        done: (x) => x.c.state.ownedAbilityIds.contains(x.vars['node']),
      ),
      // 14  the World button, 15  intelligence, 16  what drains authority
      LessonStep(
        id: 'r_world_btn', // l10n-ok: step id
        group: 10,
        text: (l, nf, x) => l.lessonRWorldButton,
        lit: const [KeyLit(Key('btn_world'))],
        onEnter: (x) {
          x.closeScreens();
          x.tab.value = 1; // the World screen opens on its AI tab: the intelligence
        },
        done: (x) => x.screen == 'world',
      ),
      LessonStep(
        id: 'r_intel', // l10n-ok: step id
        group: 11,
        text: (l, nf, x) => l.lessonRIntel,
        lit: const [KeyLit(Key('rworld_ai_eta'), fallbacks: [Key('rworld_intel')])],
      ),
      LessonStep(
        id: 'r_drain', // l10n-ok: step id
        group: 12,
        text: (l, nf, x) => l.lessonRDrain,
        lit: const [KeyLit(Key('rworld_authority'))],
        onEnter: (x) => x.tab.value = 0,
      ),
      LessonStep(id: 'r_finish', group: 13, text: (l, nf, x) => l.lessonRFinish), // l10n-ok: step id
    ]);
  }
}
