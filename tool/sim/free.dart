// ignore_for_file: avoid_print
// G11g: the headless simulator of the FREE-PLAY mode - five bots that use the abilities, the actions, the AI types, the
// rescuer's teams and isolation, over the matrix bots x 6 types x 3 difficulties, for both roles.
//
//   dart run tool/sim/free.dart --role rogue_ai --bots bot_none,bot_smart --types chat,finance --matches 100 [--csv]
//
// Bots (the definitions of docs/BALANCE_PLAN.md section 2, now with the new mechanics):
//   bot_idle   : plays nothing (the lower baseline).
//   bot_none   : the BEGINNER (G11m): looks at the shop every third day and picks at random among the six best-looking abilities,
//                75% of the bubbles, answers a decision well half the time, the good player's choice of actions every sixth day,
//                rescuer: nearest-first teams and an isolation round every tenth day. (The naive cheapest-first bot is gone, G11n.)
//   bot_smart  : the reference, a person who plays well (G11m): the best value per point in the shop, every bubble, every decision
//                weighed, the best action for the moment every third day, rescuer: teams to the nearest unknown countries,
//                isolation of the fibre and the cables of infected countries.
//   bot_greedy : an upper reference: first affordable ability in file order, every bubble, every action as soon as it is open.
// No lab features and no ads are simulated (like the plan: they are measured separately).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine/engine.dart';

const _types = ['chat', 'finance', 'swarm', 'military', 'research', 'network'];
const _difficulties = ['normal', 'hard', 'expert'];
/// Ablation switches of bot_smart: --smart actions=0,ability_actions=0 ...
Set<String> adHooks = {'research_boost', 'delay_opponent', 'intel_report', 'reveal_region', 'extra_team', 'second_chance'};
int adBoostCap = 3;
bool simAds = false; // --ads: the bots also use the in-match rewarded buttons (+10 points, delay the opponent, intelligence report)

/// G11o: the beginner is one person with two habits: as the AI he picks a good country to start in and looks at the shop every day, as
/// the rescuer he looks at the shop every third day, answers fewer things well and isolates a country on 50% of the days. Options
/// `--smart anb_top=..` (AI) / `rnb_top=..` (rescuer) override these.
const Map<String, int> _nbAi = {'top': 3, 'every': 1, 'best': 50, 'bubbles': 75, 'act_every': 3, 'start': 1};
const Map<String, int> _nbRescuer = {'top': 6, 'every': 3, 'best': 50, 'bubbles': 75, 'act_every': 6, 'start': 0, 'ops_every': 3, 'iso': 50};
int _nb(String role, String k) => smartOpts['${role == 'rescuer' ? 'r' : 'a'}nb_$k'] ?? (role == 'rescuer' ? _nbRescuer : _nbAi)[k] ?? 0;

final Map<String, int> smartOpts = {'actions': 1, 'ability_actions': 0, 'ops': 1, 'value': 1, 'order': 0, 'no_hack_datacenter': 1}; // hacking a data centre costs more than it gives; targeted ability actions raise attention more than they give

const _allBots = ['bot_idle', 'bot_none', 'bot_smart', 'bot_greedy'];

Map<String, dynamic> loadData(String root) {
  final files = [
    'scenarios', 'balance', 'regions', 'abilities_rescuer', 'abilities_rogue', 'ads_config', 'lab_features', 'economy',
    'actions', 'ai_types', 'free_play', 'free_events', 'free_strikes', 'lab_slots', 'network',
  ];
  return {for (final f in files) f: jsonDecode(File('$root/$f.json').readAsStringSync()) as Map<String, dynamic>};
}

int _cost(Engine e, String id) => e.abilityCostOf(id) ?? 9999;

bool _ok(List<EngineEvent> r) => r.every((e) => e is! CommandRejected);

/// G11m: the price of the cheapest ability the player could buy now if the points allowed (requirements met, no conflict); null when none is left.
int? _cheapestOpen(Engine e, List<Map<String, dynamic>> abilities) {
  final owned = e.state.ownedAbilityIds;
  int? best;
  for (final a in abilities) {
    if (owned.contains(a['id'])) continue;
    final req = (a['requires'] as List? ?? const []).cast<String>();
    final conf = (a['conflicts'] as List? ?? const []).cast<String>();
    if (!req.every(owned.contains) || conf.any(owned.contains)) continue;
    final c = _cost(e, a['id'] as String);
    if (best == null || c < best) best = c;
  }
  return best;
}

/// G11m: what a good player reads in a decision: the value of a choice for [role] (points and what helps it, minus what the
/// choice costs, minus what helps the opponent). A rough, honest weighing - the same for every choice of every event.
double _choiceScore(Map<String, dynamic> choice, String role) {
  const good = {
    'rogue_ai': {'points': 1.0, 'ai_capability': 1.0, 'ai_stealth': 1.2, 'public_trust': 0.6, 'autonomy_progress': 4.0, 'ai_presence': 0.5, 'trust': 0.2},
    'rescuer': {'points': 1.0, 'containment_progress': 4.0, 'public_trust': 0.6, 'authority': 0.5, 'oversight_global': 0.8, 'oversight': 0.3, 'trust': 0.3},
  };
  const bad = {
    'rogue_ai': {'attention': 1.2, 'countermeasure_progress': 4.0, 'oversight_global': 1.0, 'oversight': 0.3},
    'rescuer': {'loss_of_control': 4.0, 'ai_presence': 0.5, 'attention': 0.0},
  };
  var s = -((choice['costPoints'] as num?) ?? 0).toDouble();
  for (final f in (choice['effects'] as List? ?? const []).cast<Map<String, dynamic>>()) {
    final v = f['var'] as String;
    final value = (f['value'] as num).toDouble();
    if (f['op'] == 'mul') continue;
    s += value * (good[role]![v] ?? 0.0) - value * (bad[role]![v] ?? 0.0);
  }
  return s;
}

void _resolveEvent(Engine e, List<int> Function(int n) order) {
  final pending = e.state.pendingEvent;
  if (pending == null) return;
  final id = pending['id'] as String;
  final n = (pending['choices'] as List? ?? const []).length;
  for (final i in order(n)) {
    if (_ok(e.apply(ChooseEvent(id, i)))) return;
  }
  for (var i = 0; i < n; i++) {
    if (_ok(e.apply(ChooseEvent(id, i)))) return;
  }
}

class Cell {
  Cell(this.role, this.bot, this.type, this.difficulty, this.matches);
  final String role;
  final String bot;
  final String type;
  final String difficulty;
  final int matches;
  int wins = 0;
  int narrowWins = 0;
  int losses = 0;
  int narrowLosses = 0;
  double days = 0;
  double winDays = 0;
  double points = 0;
  int shortDays = 0; // G11m: days on which the points were below the cheapest ability that could be bought
  int countedDays = 0;
  final Map<String, int> reasons = {};
  double get winRate => 100.0 * (wins + narrowWins) / matches;
  double get strictWinRate => 100.0 * wins / matches;
  double get shortPct => countedDays == 0 ? 0 : 100.0 * shortDays / countedDays;
}

List<String> _categoryOrder(Engine e, String role) {
  final g = e.state.globalVars;
  if (role == 'rescuer') {
    final order = ['research', 'governance', 'response', 'society', 'infrastructure'];
    final infected = e.state.regions.values.where((r) => r.aiPresence > 0).length;
    if (infected > 3) {
      order.remove('response');
      order.insert(0, 'response');
    }
    if (g.lossOfControl >= 36) {
      order.remove('governance');
      order.insert(0, 'governance');
    }
    if (g.publicTrust < 45) {
      order.remove('society');
      order.insert(0, 'society');
    }
    return order;
  }
  // G11g: in free play the AI needs a presence everywhere before autonomy counts, so spreading comes first; stealth when the
  // world starts to look (attention), resilience and capability after.
  final mode = smartOpts['order'] ?? 1;
  final order = mode == 0 ? ['resilience', 'capability', 'replication', 'influence'] : ['replication', 'influence', 'capability', 'resilience'];
  if (g.attention >= (smartOpts['att'] ?? (mode == 0 ? 50 : 40))) {
    order.insert(0, 'stealth');
  } else {
    order.add('stealth');
  }
  return order;
}

String _mainRate(String role) => role == 'rescuer' ? 'containment_progress' : 'autonomy';

/// bot_smart, rogue AI, "value=2": the ordinary player's cheapest-first shop, but quiet abilities first while the world looks.
void _smartCheapest(Engine e, List<Map<String, dynamic>> abilities) {
  final owned = e.state.ownedAbilityIds;
  final looking = e.state.globalVars.attention >= (smartOpts['att'] ?? 40);
  double q(Map<String, dynamic> a) {
    final r = (a['rates'] as Map<String, dynamic>? ?? const {});
    return ((r['stealth_pct'] ?? 0) as num).toDouble() + ((r['attention_decay_pct'] ?? 0) as num).toDouble() + ((r['cm_reduce_pct'] ?? 0) as num).toDouble();
  }

  final list = [...abilities]..sort((a, b) {
      if (looking) {
        final c = (q(b) > 0 ? 1 : 0).compareTo(q(a) > 0 ? 1 : 0);
        if (c != 0) return c;
      }
      return _cost(e, a['id'] as String).compareTo(_cost(e, b['id'] as String));
    });
  for (final a in list) {
    if (!owned.contains(a['id']) && _ok(e.apply(BuyAbility(a['id'] as String)))) return;
  }
}

/// The smart bot's purchase (G11g, rogue AI): over ALL open abilities the best value per point, where value counts what the
/// free-play AI needs - spread (growth), autonomy, less visibility, fewer countermeasures, income; when the world is looking
/// (attention) the quiet abilities count triple. The rescuer keeps the category priorities of the plan.
void _smartBuy(Engine e, List<Map<String, dynamic>> abilities, String role) {
  if (role == 'rescuer' && (smartOpts['rcat'] ?? 0) == 0) {
    _beginnerBuy(e, abilities, role, math.Random(e.state.day), best: true); // G11o: the rescuer shops by value too (the category order lost to it)
    return;
  }
  if (role == 'rescuer' || (smartOpts['value'] ?? 1) == 0) {
    _smartBuyByCategory(e, abilities, role);
    return;
  }
  if ((smartOpts['value'] ?? 1) == 2) {
    _smartCheapest(e, abilities);
    return;
  }
  final owned = e.state.ownedAbilityIds;
  final g = e.state.globalVars;
  final quiet = g.attention >= (smartOpts['att'] ?? 40) ? 3.0 : 1.0;
  final open = abilities.where((a) {
    if (owned.contains(a['id'])) return false;
    final req = (a['requires'] as List? ?? const []).cast<String>();
    final conf = (a['conflicts'] as List? ?? const []).cast<String>();
    return req.every(owned.contains) && !conf.any(owned.contains);
  }).toList();
  double v(Map<String, dynamic> a, String k) => ((a['rates'] as Map<String, dynamic>? ?? const {})[k] as num? ?? 0).toDouble();
  double score(Map<String, dynamic> a) {
    final value = v(a, 'autonomy') * 1.0 +
        v(a, 'growth_pct') * 0.03 +
        v(a, 'capability_pct') * 0.01 +
        v(a, 'points_pct') * 0.01 +
        quiet * (v(a, 'stealth_pct') * 0.015 + v(a, 'attention_decay_pct') * 0.015 + v(a, 'cm_reduce_pct') * 0.02);
    return value / _cost(e, a['id'] as String);
  }

  open.sort((a, b) => score(b).compareTo(score(a)));
  for (final a in open.take(smartOpts['top'] ?? 4)) {
    final res = e.apply(BuyAbility(a['id'] as String));
    if (_ok(res)) return;
    final m = RegExp(r'need (\d+), have ([\d.]+)').firstMatch(res.whereType<CommandRejected>().first.reason);
    if (m != null && int.parse(m.group(1)!) - double.parse(m.group(2)!) <= 10) return;
  }
}

void _smartBuyByCategory(Engine e, List<Map<String, dynamic>> abilities, String role) {
  for (final cat in _categoryOrder(e, role)) {
    final owned = e.state.ownedAbilityIds;
    final open = abilities.where((a) {
      if (a['category'] != cat || owned.contains(a['id'])) return false;
      final req = (a['requires'] as List? ?? const []).cast<String>();
      final conf = (a['conflicts'] as List? ?? const []).cast<String>();
      return req.every(owned.contains) && !conf.any(owned.contains);
    }).toList();
    if (open.isEmpty) continue;
    double score(Map<String, dynamic> a) {
      final rates = (a['rates'] as Map<String, dynamic>? ?? const {});
      final main = ((rates[_mainRate(role)] ?? 0) as num).toDouble();
      final side = ((rates['loc_reduce_pct'] ?? rates['cm_reduce_pct'] ?? 0) as num).toDouble() / 100.0;
      final reveal = ((rates['reveal'] ?? 0) as num).toDouble() * 0.1;
      return (main + side + reveal) / _cost(e, a['id'] as String);
    }

    open.sort((a, b) {
      final c = score(b).compareTo(score(a));
      return c != 0 ? c : _cost(e, a['id'] as String).compareTo(_cost(e, b['id'] as String));
    });
    final res = e.apply(BuyAbility(open.first['id'] as String));
    if (_ok(res)) return;
    final m = RegExp(r'need (\d+), have ([\d.]+)').firstMatch(res.whereType<CommandRejected>().first.reason);
    if (m != null && int.parse(m.group(1)!) - double.parse(m.group(2)!) <= 10) return;
  }
}

/// G11m: the BEGINNER (bot_none): looks at the shop every few days, reads what an ability does and
/// picks one of the four best-looking ones at random (not always the best), takes 80% of the bubbles, answers a decision well
/// 6 times out of 10.
void _beginnerBuy(Engine e, List<Map<String, dynamic>> abilities, String role, math.Random rnd, {bool best = false}) {
  if (role == 'rescuer' && (smartOpts['nb_cat'] ?? 0) == 1) {
    _smartBuyByCategory(e, abilities, role); // the rescuer's tree has an order that a beginner follows when he reads it
    return;
  }
  final owned = e.state.ownedAbilityIds;
  final g = e.state.globalVars;
  final open = abilities.where((a) {
    if (owned.contains(a['id'])) return false;
    final req = (a['requires'] as List? ?? const []).cast<String>();
    final conf = (a['conflicts'] as List? ?? const []).cast<String>();
    return req.every(owned.contains) && !conf.any(owned.contains);
  }).toList();
  double v(Map<String, dynamic> a, String k) => ((a['rates'] as Map<String, dynamic>? ?? const {})[k] as num? ?? 0).toDouble();
  double score(Map<String, dynamic> a) {
    final value = role == 'rescuer'
        ? v(a, 'containment_progress') + v(a, 'loc_reduce_pct') / 100.0 + v(a, 'cm_reduce_pct') / 100.0 + v(a, 'reveal') * 0.1
        : v(a, 'autonomy') + v(a, 'growth_pct') * 0.03 + v(a, 'capability_pct') * 0.01 + v(a, 'points_pct') * 0.01 + (v(a, 'stealth_pct') * 0.015 + v(a, 'attention_decay_pct') * 0.015 + v(a, 'cm_reduce_pct') * 0.02) * (g.attention >= 40 ? 3.0 : 1.0);
    return value / _cost(e, a['id'] as String);
  }

  open.sort((a, b) => score(b).compareTo(score(a)));
  // the good player (best: true) takes the best-looking affordable one of the first four; the beginner picks at random among the first few
  final top = best ? open.take(4).toList() : (open.take(_nb(role, 'top')).toList()..shuffle(rnd));
  for (final a in top) {
    if (_ok(e.apply(BuyAbility(a['id'] as String)))) return;
  }
}

/// Finance type: "liquidity" - the next affordable-at-half-price ability, once per period.
/// G11p: the beginner sees the half-price offer too: he takes one of the open abilities at random (the good player takes the dearest).
void _liquidity(Engine e, List<Map<String, dynamic>> abilities, {required bool bestFirst, math.Random? rnd}) {
  if (e.liquidityDaysLeft != 0) return;
  final owned = e.state.ownedAbilityIds;
  final open = abilities.where((a) {
    if (owned.contains(a['id'])) return false;
    final req = (a['requires'] as List? ?? const []).cast<String>();
    final conf = (a['conflicts'] as List? ?? const []).cast<String>();
    return req.every(owned.contains) && !conf.any(owned.contains);
  }).toList();
  open.sort((a, b) => (bestFirst || rnd != null) ? _cost(e, b['id'] as String).compareTo(_cost(e, a['id'] as String)) : _cost(e, a['id'] as String).compareTo(_cost(e, b['id'] as String)));
  if (rnd != null && open.length > 1) {
    final k = rnd.nextInt(open.length);
    open.insert(0, open.removeAt(k));
  }
  for (final a in open) {
    if (_ok(e.apply(UseLiquidity(a['id'] as String)))) return;
  }
}

/// Abilities that carry a targeted action (D27).
void _abilityActions(Engine e, List<Map<String, dynamic>> abilities, String role, {required bool smart}) {
  for (final ab in abilities) {
    final act = ab['action'] as Map<String, dynamic>?;
    if (act == null || !e.state.ownedAbilityIds.contains(ab['id'])) continue;
    if ((e.state.cooldowns['action_${ab['id']}'] ?? 0) > 0) continue;
    if (e.state.globalVars.points < (act['costPoints'] as num) + (smart ? 6 : 0)) continue;
    final regions = e.state.regions.values.toList();
    if (role == 'rescuer') {
      regions.sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
      if (regions.first.aiPresence < 15) continue;
      e.apply(UseAction(abilityId: ab['id'] as String, regionId: regions.first.id));
    } else {
      final cand = regions.where((r) => r.aiPresence < 60).toList()..sort((a, b) => b.compute.compareTo(a.compute));
      for (final r in cand.take(4)) {
        if (_ok(e.apply(UseAction(abilityId: ab['id'] as String, regionId: r.id)))) break;
      }
    }
  }
}

/// The actions of data/actions.json for the role: the smart bot picks them by the situation, the ordinary bot tries the
/// cheapest open one, the greedy bot tries everything.
void _actions(Engine e, String role, String bot, math.Random rnd) {
  final defs = e.actionDefs.where((a) => a['role'] == role).toList();
  final regions = e.state.regions.values.toList();
  final g = e.state.globalVars;
  bool go(String id, [String? region]) {
    if (bot == 'bot_smart' && smartOpts['no_$id'] == 1) return false;
    return e.actionBlock(id, region) == null && _ok(e.apply(PerformAction(id, region)));
  }

  if (bot == 'bot_smart') {
    if (role == 'rogue_ai') {
      // a careful player: loud actions only while the world is not looking, quiet ones when it is
      if (g.attention >= 45) {
        final loud = regions.where((r) => r.aiPresence >= 20).toList();
        go('go_quiet', _best(loud, (r) => r.aiPresence));
        go('earn_trust');
      }
      if (g.publicTrust < 55) go('earn_trust');
      go('shell_companies');
      if (g.countermeasureProgress >= 40) go('sabotage_countermeasures');
      if (g.attention < 30) {
        final hubs = regions.where((r) => r.aiPresence < 55).toList()..sort((a, b) => b.compute.compareTo(a.compute));
        for (final r in hubs.take(3)) {
          if (go('hack_datacenter', r.id)) break;
        }
        go('buy_compute_time');
      }
      if (g.attention < 35) {
        final weak = regions.where((r) => r.oversight > 40).toList()..sort((a, b) => b.oversight.compareTo(a.oversight));
        for (final r in weak.take(2)) {
          if (go('recruit_insider', r.id)) break;
        }
      }
    } else {
      final known = regions.where((r) => r.isRevealed).toList();
      final sick = known.where((r) => r.aiPresence >= 10).toList()..sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
      for (final r in sick.take(3)) {
        if (r.trust >= 30) {
          for (final id in ['audit_models', 'freeze_cloud', 'close_datacenter']) {
            if (go(id, r.id)) break;
          }
        }
      }
      final lowTrust = known.where((r) => r.trust < 40).toList()..sort((a, b) => a.trust.compareTo(b.trust));
      for (final r in lowTrust.take(2)) {
        if (go('awareness_campaign', r.id)) break;
      }
      for (final d in defs.where((a) => a['scope'] == 'global' && a['id'] != 'kill_switch')) {
        if (g.points > (d['costPoints'] as num) + 12) go(d['id'] as String);
      }
    }
    return;
  }
  if (bot == 'bot_greedy') {
    for (final d in defs) {
      if (d['scope'] == 'global') {
        go(d['id'] as String);
      } else {
        final r = regions[rnd.nextInt(regions.length)];
        go(d['id'] as String, r.id);
      }
    }
    return;
  }
}

String? _best(List<RegionState> rs, double Function(RegionState) f) {
  if (rs.isEmpty) return null;
  var best = rs.first;
  for (final r in rs) {
    if (f(r) > f(best)) best = r;
  }
  return best.id;
}

/// G12: the payment (fibre + cable of one country) of the cut the good player wants to make now; 0 when none is wanted.
int _isoWanted(Engine e) {
  if ((smartOpts['iso_max'] ?? 1) == 0 || e.state.globalVars.authority <= 60) return 0;
  final known = e.state.regions.values.where((r) => r.isRevealed).toList()..sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
  final cutNow = known.where((r) => (e.state.isolations[r.id] ?? const <String>{}).isNotEmpty).length;
  if (cutNow >= (smartOpts['iso_max'] ?? 1)) return 0;
  for (final r in known) {
    if ((e.state.isolations[r.id] ?? const <String>{}).isEmpty && r.aiPresence >= (smartOpts['iso_at'] ?? 12)) {
      var pay = e.isolationQuote(regionId: r.id, channel: 'fibre').payment;
      if ((smartOpts['iso_cable'] ?? 1) == 1) pay += e.isolationQuote(regionId: r.id, channel: 'cable').payment;
      return pay;
    }
  }
  return 0;
}

/// Rescuer: teams to unknown countries; isolation of infected, known countries by the smart bot.
void _rescuerOps(Engine e, String bot, math.Random rnd) {
  final unknown = e.state.regions.values.where((r) => !r.isRevealed).toList();
  final targeted = {for (final t in e.state.teams) if (t.targetId != null) t.targetId};
  for (final t in e.state.teams.where((t) => t.isIdle)) {
    final cand = unknown.where((r) => !targeted.contains(r.id)).toList();
    if (cand.isEmpty) break;
    final pick = bot == 'bot_smart' || bot == 'bot_greedy' || (bot == 'bot_none' && (smartOpts['nb_near'] ?? 1) == 1)
        ? (cand..sort((a, b) => (e.teamTravelDays(a.id) ?? 99).compareTo(e.teamTravelDays(b.id) ?? 99))).first
        : cand[rnd.nextInt(cand.length)];
    if (_ok(e.apply(SendTeam(t.id, pick.id)))) targeted.add(pick.id);
  }
  // G11m: the beginner also cuts the fibre and the cables of the countries he knows are infected, but only every tenth day
  // G11n: the beginner looks at the isolation of a country on a given day with the chance `nb_iso` percent (a person who is watching, not a clock)
  if (bot != 'bot_smart' && !(bot == 'bot_none' && rnd.nextDouble() * 100 < _nb('rescuer', 'iso'))) return;
  // G11o: an isolation is a decision (a day to start, a week before it can be cancelled): the good player decides every few days
  if (bot == 'bot_smart' && e.state.day % (smartOpts['iso_every'] ?? 3) != 0) return;
  final authority = e.state.globalVars.authority;
  // G11o: at most `iso_max` countries are cut at once (a cut costs points, economy and panic every day, for at least a week): the
  // strongest known ones that have not been cut yet come first
  final known = e.state.regions.values.where((r) => r.isRevealed).toList()..sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
  var cutNow = known.where((r) => (e.state.isolations[r.id] ?? const <String>{}).isNotEmpty).length;
  // G11p: the good player cuts a country the moment it is known to be infected enough for the cut to be justified (`iso_at`, 12% by
  // default) and keeps one cut at a time (`iso_max`): every cut costs points all the time, and a second one starves the shop.
  // The beginner keeps his old habit: only a strongly infected country (35%), up to four at a time.
  final isoAt = bot == 'bot_smart' ? (smartOpts['iso_at'] ?? 12) : (smartOpts['rnb_iso_at'] ?? 35);
  final isoMax = bot == 'bot_smart' ? (smartOpts['iso_max'] ?? 1) : (smartOpts['rnb_iso_max'] ?? 4);
  for (final r in known) {
    final cut = e.state.isolations[r.id] ?? const <String>{};
    if (cut.isEmpty && r.aiPresence >= isoAt && authority > 60 && cutNow < isoMax) {
      e.apply(SetIsolation(regionId: r.id, channel: 'fibre', on: true));
      if ((smartOpts['iso_cable'] ?? 1) == 1) e.apply(SetIsolation(regionId: r.id, channel: 'cable', on: true));
      cutNow++;
    } else if (r.aiPresence < (smartOpts['iso_off'] ?? 6) && cut.isNotEmpty) {
      for (final ch in cut.toList()) {
        e.apply(SetIsolation(regionId: r.id, channel: ch, on: false));
      }
    }
  }
}

Cell runCell({
  required Map<String, dynamic> data,
  required String role,
  required String bot,
  required String type,
  required String difficulty,
  required int matches,
  required int startSeed,
}) {
  final cell = Cell(role, bot, type, difficulty, matches);
  final scenarioId = role == 'rescuer' ? 'free_rescuer' : 'free_rogue';
  final abilities =
      (data[role == 'rescuer' ? 'abilities_rescuer' : 'abilities_rogue']['abilities'] as List).cast<Map<String, dynamic>>();

  for (var m = 0; m < matches; m++) {
    final seed = startSeed + m * 997;
    final e = Engine(data: data, scenarioId: scenarioId, difficulty: difficulty, seed: seed, aiTypeId: type);
    final rnd = math.Random(seed ^ 0x5eed);

    if (bot != 'bot_idle') {
      final ids = e.state.regions.keys.toList();
      final pick = bot == 'bot_none' && _nb(role, 'start') == 0
          ? ids[rnd.nextInt(ids.length)]
          : (e.state.startRegionIds.isNotEmpty ? e.state.startRegionIds.first : _best(e.state.regions.values.toList(), (r) => r.compute.toDouble())!);
      e.apply(ChooseStartRegion(pick));
    }

    final adUse = <String, int>{};
    final adLast = <String, int>{};
    void play() {
    var guard = 0;
    while (!e.state.ended && e.state.day < 240 && guard++ < 1000) {
      if (bot != 'bot_idle') {
        final ratio = bot == 'bot_none' ? _nb(role, 'bubbles') / 100.0 : 1.0;
        for (final id in e.state.bubbles.map((b) => b.id).toList()) {
          if (ratio >= 1.0 || rnd.nextDouble() < ratio) e.apply(CollectBubble(id));
        }
      }
      if (e.state.pendingEvent != null) {
        if (bot == 'bot_none' && rnd.nextDouble() < _nb(role, 'best') / 100.0) {
          final choices = (e.state.pendingEvent!['choices'] as List? ?? const []).cast<Map<String, dynamic>>();
          final order = [for (var i = 0; i < choices.length; i++) i]..sort((a, b) => _choiceScore(choices[b], role).compareTo(_choiceScore(choices[a], role)));
          _resolveEvent(e, (n) => order);
        } else if (bot == 'bot_none') {
          final r = rnd.nextDouble();
          final first = r < 0.5 ? 0 : (r < 0.85 ? 1 : 2);
          _resolveEvent(e, (n) => [first >= n ? n - 1 : first, 0]);
        } else if (bot == 'bot_smart') {
          final choices = (e.state.pendingEvent!['choices'] as List? ?? const []).cast<Map<String, dynamic>>();
          final order = [for (var i = 0; i < choices.length; i++) i]..sort((a, b) => _choiceScore(choices[b], role).compareTo(_choiceScore(choices[a], role)));
          _resolveEvent(e, (n) => order);
        } else {
          _resolveEvent(e, (n) => [for (var i = 0; i < n; i++) i]);
        }
      }
      final day = e.state.day;
      switch (bot) {
        case 'bot_greedy':
          for (final ab in abilities) {
            if (!e.state.ownedAbilityIds.contains(ab['id']) && _ok(e.apply(BuyAbility(ab['id'] as String)))) break;
          }
          _abilityActions(e, abilities, role, smart: false);
          _actions(e, role, bot, rnd);
          if (role == 'rescuer') _rescuerOps(e, bot, rnd);
        case 'bot_none':
          // G12: an alarmed beginner looks at the map before he shops (a cut is paid once, from whatever he has), then buys with the rest
          if (role == 'rescuer' && day % _nb(role, 'ops_every') == 0) _rescuerOps(e, bot, rnd);
          if (day % _nb(role, 'every') == 0) _beginnerBuy(e, abilities, role, rnd);
          // the beginner reads the situation like the good player (the same choice of actions) but only every few days
          if (day % _nb(role, 'act_every') == 0) _actions(e, role, 'bot_smart', rnd);
          if (type == 'finance' && role == 'rogue_ai') _liquidity(e, abilities, bestFirst: false, rnd: rnd);
        case 'bot_smart':
          if (smartOpts['ability_actions'] == 1) _abilityActions(e, abilities, role, smart: true);
          if (type == 'finance' && role == 'rogue_ai') _liquidity(e, abilities, bestFirst: true);
          // G12: an isolation is paid once, at the switch: the good player decides first, and when a cut is wanted but not affordable
          // yet he saves for it (no shopping) instead of spending the points on the shop
          if (role == 'rescuer' && smartOpts['ops'] == 1) _rescuerOps(e, bot, rnd);
          if (role != 'rescuer' || _isoWanted(e) == 0) _smartBuy(e, abilities, role);
          if (smartOpts['actions'] == 1 && day % (smartOpts['act_every'] ?? 3) == 0) _actions(e, role, bot, rnd);
        default:
          break;
      }
      if (simAds && bot != 'bot_idle') {
        // G12b: "watches every available ad": every hook that touches the balance, up to the caps of data/ads_config.json
        // (maxPerMatch per hook, rewardedPerMatch overall). Not simulated: speed, double reward, lab borrow (no balance effect).
        final used = adUse;
        int cap(String h) => ((((data['ads_config'] as Map)['rewarded'] as Map)[h] as Map?)?['maxPerMatch'] as num?)?.toInt() ?? 0;
        // the real pacing: one ad at a time (caps.globalCooldownSec) and each hook's own cooldownSec, in game days at x1 (balance dayDurationSec)
        final caps = (data['ads_config'] as Map)['caps'] as Map;
        final dayLen = (((data['balance'] as Map)['constants'] as Map)['dayDurationSec'] as num).toDouble(); // seconds per day at x1 (5)
        int days(num sec) => (sec / dayLen).ceil();
        bool watch(String h, [Map<String, dynamic>? payload]) {
          if (!adHooks.contains(h) || (used[h] ?? 0) >= cap(h)) return false;
          final cd = days((((data['ads_config'] as Map)['rewarded'] as Map)[h] as Map)['cooldownSec'] as num);
          final minDay = ((((data['ads_config'] as Map)['rewarded'] as Map)[h] as Map)['minDay'] as num?)?.toInt() ?? 30; // null: the scenario's adHooksStartDay (30)
          if (day < minDay) return false;
          if (adLast.containsKey(h) && day < adLast[h]! + cd) return false;
          if (adLast.containsKey('*') && day < adLast['*']! + days(caps['globalCooldownSec'] as num)) return false;
          if (!_ok(e.apply(ApplyAdReward(h, payload)))) return false;
          used[h] = (used[h] ?? 0) + 1;
          adLast[h] = day;
          adLast['*'] = day;
          return true;
        }

        if (day % 10 == 0) watch('research_boost');
        final opp = role == 'rescuer' ? e.state.globalVars.lossOfControl : e.state.globalVars.countermeasureProgress;
        if (opp >= 50) watch('delay_opponent');
        if (role == 'rescuer') {
          if (day % 30 == 0) watch('intel_report');
          final unknown = e.state.regions.values.where((r) => !r.isRevealed).toList();
          if (day % 20 == 0 && unknown.isNotEmpty) watch('reveal_region', {'regionId': unknown.first.id});
          if (e.state.teams.every((x) => !x.isIdle)) watch('extra_team');
        }
      }
      if (bot != 'bot_idle') {
        final cheapest = _cheapestOpen(e, abilities);
        if (cheapest != null) {
          cell.countedDays++;
          if (e.state.globalVars.points < cheapest) cell.shortDays++;
        }
      }
      if (m == 0 && role == 'rescuer' && Platform.environment['SIM_TRACE'] == '1' && day % 10 == 0) {
        final b = e.authorityBreakdown;
        final cuts = e.state.isolations.values.fold(0, (n, s) => n + s.length);
        print('trace d$day auth=${e.state.globalVars.authority.toStringAsFixed(1)} pts=${e.state.globalVars.points.toStringAsFixed(1)} loc=${e.state.globalVars.lossOfControl.toStringAsFixed(1)} cont=${e.state.globalVars.containmentProgress.toStringAsFixed(1)} cuts=$cuts known=${e.state.regions.values.where((r) => r.isRevealed).length} panic(att/spr/iso)=${b?.attention.toStringAsFixed(2)}/${b?.spread.toStringAsFixed(2)}/${b?.isolation.toStringAsFixed(2)}');
      }
      e.step();
    }
    }

    play();
    // G12b: the player who watches every ad also takes the second chance after a loss (once, never after a time-out)
    if (simAds && bot != 'bot_idle' && adHooks.contains('second_chance') && e.state.ended && _ok(e.apply(const ApplyAdReward('second_chance')))) play();

    final res = e.state.endResult ?? 'unknown';
    switch (res) {
      case 'win':
        cell.wins++;
      case 'narrowWin':
        cell.narrowWins++;
      case 'narrowLose':
        cell.narrowLosses++;
      default:
        cell.losses++;
    }
    if (res == 'win' || res == 'narrowWin') cell.winDays += e.state.day;
    cell.days += e.state.day;
    cell.points += e.state.globalVars.points;
    final why = e.state.endReason ?? 'none';
    cell.reasons[why] = (cell.reasons[why] ?? 0) + 1;
  }
  return cell;
}

void main(List<String> args) {
  var role = 'rogue_ai';
  var bots = <String>[..._allBots];
  var types = <String>[..._types];
  var diffs = <String>[..._difficulties];
  var matches = 100;
  var seed = 20261105;
  var dataDir = 'data';
  final sets = <String, dynamic>{};
  for (var i = 0; i < args.length; i++) {
    final hasNext = i + 1 < args.length;
    if (args[i] == '--role' && hasNext) role = args[i + 1];
    if (args[i] == '--bots' && hasNext) bots = args[i + 1].split(',');
    if (args[i] == '--types' && hasNext) types = args[i + 1].split(',');
    if (args[i] == '--difficulties' && hasNext) diffs = args[i + 1].split(',');
    if (args[i] == '--matches' && hasNext) matches = int.parse(args[i + 1]);
    if (args[i] == '--seed' && hasNext) seed = int.parse(args[i + 1]);
    if (args[i] == '--data' && hasNext) dataDir = args[i + 1];
    if (args[i] == '--ads') simAds = true;
    if (args[i] == '--ads-cap' && hasNext) adBoostCap = int.parse(args[i + 1]);
    if (args[i] == '--ads-hooks' && hasNext) adHooks = args[i + 1].split('/').toSet();
    if (args[i] == '--smart' && hasNext) {
      for (final kv in args[i + 1].split(',')) {
        final p = kv.split('=');
        smartOpts[p[0]] = int.parse(p[1]);
      }
    }
    if (args[i] == '--set' && hasNext) {
      for (final kv in args[i + 1].split(',')) {
        final p = kv.split('=');
        sets[p[0]] = num.tryParse(p[1]) ?? p[1].split('/'); // a list is written a/b/c
      }
    }
  }
  final data = loadData(dataDir);
  // --set a.b.c=value : a dotted path into balance.json (for example scenarioOverrides.free_rogue.locMult=1.2)
  sets.forEach((k, v) {
    final parts = k.split('.');
    if (parts[0] == 'type') {
      // type.<id>.<param> : a parameter of data/ai_types.json
      final t = ((data['ai_types'] as Map<String, dynamic>)['types'] as List).cast<Map<String, dynamic>>().firstWhere((x) => x['id'] == parts[1]);
      final params = t['params'] as Map<String, dynamic>;
      params[parts[2]] = v; // a new key is allowed (the optional autonomyMult of any type)
      return;
    }
    if (parts[0] == 'ads') {
      // ads.<a>.<b>... : a dotted path into data/ads_config.json (ads.rewarded.research_boost.maxPerMatch=1, ads.rewarded.research_boost.effect.value=8)
      var node = data['ads_config'] as Map<String, dynamic>;
      for (var i = 1; i < parts.length - 1; i++) {
        node = node[parts[i]] as Map<String, dynamic>;
      }
      node[parts.last] = v;
      return;
    }
    if (parts[0] == 'rr') {
      // rr.<a>.<b> : a dotted path into data/free_play.json rescuerRules (rr.normalEase.panicMult=0.5)
      var node = (data['free_play'] as Map<String, dynamic>)['rescuerRules'] as Map<String, dynamic>;
      for (var i = 1; i < parts.length - 1; i++) {
        node = node[parts[i]] as Map<String, dynamic>;
      }
      node[parts.last] = v;
      return;
    }
    if (parts[0] == 'strikes') {
      // strikes.<a>.<b>... : a dotted path into data/free_strikes.json (strikes.scale.expert=1.5, strikes.schedule.count.hard=4)
      var node = data['free_strikes'] as Map<String, dynamic>;
      for (var i = 1; i < parts.length - 1; i++) {
        node = node[parts[i]] as Map<String, dynamic>;
      }
      node[parts.last] = v;
      return;
    }
    if (parts[0] == 'sk') {
      // sk.<strike id>.<effect index>.<global|regions>=value : the value of the n-th effect of one strike
      final s = ((data['free_strikes'] as Map<String, dynamic>)['strikes'] as List).cast<Map<String, dynamic>>().firstWhere((x) => x['id'] == parts[1]);
      final list = (parts[3] == 'global' ? s['global'] : (s['regions'] as Map<String, dynamic>)['effects']) as List;
      (list[int.parse(parts[2])] as Map<String, dynamic>)['value'] = v;
      return;
    }
    if (parts[0] == 'ads') {
      // ads.<hook>.<effect value> : the value of a rewarded hook of data/ads_config.json
      final hook = ((data['ads_config'] as Map<String, dynamic>)['rewarded'] as Map<String, dynamic>)[parts[1]] as Map<String, dynamic>;
      (hook['effect'] as Map<String, dynamic>)['value'] = v;
      return;
    }
    if (parts[0] == 'fp') {
      // fp.<scenario>.<opponent key> : the opponent block of a free-play scenario of data/free_play.json
      final sc = ((data['free_play'] as Map<String, dynamic>)['scenarios'] as List).cast<Map<String, dynamic>>().firstWhere((x) => x['id'] == parts[1]);
      final opp = sc['opponent'] as Map<String, dynamic>;
      if (!opp.containsKey(parts[2])) throw ArgumentError('unknown opponent key $k');
      opp[parts[2]] = v;
      return;
    }
    // a.b.c : a dotted path into balance.json (scenarioOverrides.free_rogue.locMult)
    var node = data['balance'] as Map<String, dynamic>;
    for (var i = 0; i < parts.length - 1; i++) {
      node = node[parts[i]] as Map<String, dynamic>;
    }
    if (!node.containsKey(parts.last)) {
      if (parts.last == 'difficultyScope') {
        node[parts.last] = v; // a per-scenario scope list (a/b/c)
        return;
      }
      throw ArgumentError('unknown balance key $k');
    }
    node[parts.last] = v;
  });
  print('role,bot,type,difficulty,winPct,strictWinPct,avgDays,avgWinDay,avgPoints,reasons,shortPct');
  for (final b in bots) {
    for (final t in types) {
      for (final d in diffs) {
        final c = runCell(data: data, role: role, bot: b, type: t, difficulty: d, matches: matches, startSeed: seed);
        final reasons = c.reasons.entries.map((e) => '${e.key}:${e.value}').join('|');
        final wins = c.wins + c.narrowWins;
        print('$role,$b,$t,$d,${c.winRate.toStringAsFixed(1)},${c.strictWinRate.toStringAsFixed(1)},${(c.days / matches).toStringAsFixed(1)},'
            '${wins == 0 ? 0 : (c.winDays / wins).toStringAsFixed(1)},${(c.points / matches).toStringAsFixed(1)},$reasons,${c.shortPct.toStringAsFixed(1)}');
      }
    }
  }
}
