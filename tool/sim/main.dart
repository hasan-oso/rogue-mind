// ignore_for_file: avoid_print
// Headless balance simulator (G5). Bots follow docs/BALANCE_PLAN.md §2 where the plan defines them:
//   bot_idle  : buys nothing (lower baseline).
//   bot_none  : "ordinary player": buys the cheapest available ability whenever points allow, collects 60% of the
//               bubbles, picks choice 1/2/3 with 50/35/15%.  (plan: "كل 20 يوماً أو عند توافر النقاط")
//   bot_none20: same, but only checks the shop every 20 days (the stricter reading of the same sentence).
//   bot_smart : category priorities of the plan (rescuer research>governance>response>society>infrastructure with
//               "trust < 45 -> society first" and "more than 3 regions infected -> response first"; rogue AI
//               stealth first when attention >= 50, else resilience>capability>replication>influence).
//   bot_greedy: NOT in the plan; kept as an upper reference (first affordable ability in file order, every bubble).
// No lab features and no ads are simulated (the engine applies lab features only through a count).
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:engine/engine.dart';

Map<String, dynamic> loadData(String rootPath) {
  final files = [
    'scenarios',
    'balance',
    'regions',
    'abilities_rescuer',
    'abilities_rogue',
    'ads_config',
    'lab_features',
    'economy',
    'actions',
  ];

  final data = <String, dynamic>{};
  for (final f in files) {
    final file = File('$rootPath/$f.json');
    if (!file.existsSync()) {
      throw FileSystemException('Data file not found: ${file.path}');
    }
    data[f] = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
  }
  return data;
}

class SimResult {
  SimResult({
    required this.scenarioId,
    required this.difficulty,
    required this.bot,
    required this.matches,
    required this.wins,
    required this.losses,
    required this.narrowWins,
    required this.narrowLosses,
    required this.avgDays,
    required this.avgWinDay,
    required this.avgPoints,
    required this.peakThreat,
  });

  final String scenarioId;
  final String difficulty;
  final String bot;
  final int matches;
  final int wins;
  final int losses;
  final int narrowWins;
  final int narrowLosses;
  final double avgDays;
  final double avgWinDay; // average ending day of won matches (0 when none)
  final double avgPoints;
  final double peakThreat;

  double get winRate => (wins + narrowWins) / matches;
}

bool _ok(List<EngineEvent> r) => r.every((e) => e is! CommandRejected);

/// Resolves a pending event trying the choices in `order(n)` first, then any choice, so a match never stalls.
void _resolveEvent(Engine engine, List<int> Function(int n) order) {
  final pending = engine.state.pendingEvent;
  if (pending == null) return;
  final id = pending['id'] as String;
  final n = (pending['choices'] as List? ?? const []).length;
  for (final i in order(n)) {
    if (_ok(engine.apply(ChooseEvent(id, i)))) return;
  }
  for (var i = 0; i < n; i++) {
    if (_ok(engine.apply(ChooseEvent(id, i)))) return;
  }
}

/// Smart bot's use of abilities that carry an action: rescuer cuts the AI presence of the most infected region,
/// rogue AI adds presence in the highest-compute region it can reach. Keeps a small reserve for purchases.
void _smartActions(Engine engine, List<Map<String, dynamic>> abilities, String role) {
  for (final ab in abilities) {
    final act = ab['action'] as Map<String, dynamic>?;
    if (act == null || !engine.state.ownedAbilityIds.contains(ab['id'])) continue;
    if ((engine.state.cooldowns['action_${ab['id']}'] ?? 0) > 0) continue;
    if (engine.state.globalVars.points < (act['costPoints'] as int) + 6) continue;
    final regions = engine.state.regions.values.toList();
    if (role == 'rescuer') {
      regions.sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
      if (regions.first.aiPresence < 15) continue;
      engine.apply(UseAction(abilityId: ab['id'] as String, regionId: regions.first.id));
    } else {
      final cand = regions.where((r) => r.aiPresence < 60).toList()..sort((a, b) => b.compute.compareTo(a.compute));
      for (final r in cand.take(4)) {
        if (_ok(engine.apply(UseAction(abilityId: ab['id'] as String, regionId: r.id)))) break;
      }
    }
  }
}

List<String> _smartCategoryOrder(Engine engine, String role, double lossLimit) {
  final g = engine.state.globalVars;
  if (role == 'rescuer') {
    final order = ['research', 'governance', 'response', 'society', 'infrastructure'];
    final infected = engine.state.regions.values.where((r) => r.aiPresence > 0).length;
    if (infected > 3) {
      order.remove('response');
      order.insert(0, 'response');
    }
    // g9f "حسب الحاجة": when loss of control is already above 45% of the losing line, oversight comes first.
    if (smartOpts['loc'] == 1 && g.lossOfControl >= 0.45 * lossLimit) {
      order.remove('governance');
      order.insert(0, 'governance');
    }
    if (g.publicTrust < 45) {
      order.remove('society');
      order.insert(0, 'society');
    }
    return order;
  }
  final order = ['resilience', 'capability', 'replication', 'influence'];
  if (g.attention >= 50) {
    order.insert(0, 'stealth');
  } else {
    order.add('stealth');
  }
  return order;
}

/// Ablation switches for bot_smart (--smart actions=0,loc=0,score=0).
bool traceMatch = false;
double smartWaitPts = 10;
double smartRevealW = 0.1;
final Map<String, int> smartOpts = {'actions': 0, 'loc': 1, 'score': 1};

SimResult runSimulation({
  required Map<String, dynamic> data,
  required String scenarioId,
  required String difficulty,
  required String bot,
  required int matches,
  int startSeed = 20261102,
}) {
  var wins = 0;
  var narrowWins = 0;
  var losses = 0;
  var narrowLosses = 0;
  var totalDays = 0;
  var winDays = 0;
  var totalPoints = 0.0;
  var peakThreatSum = 0.0;

  final sc = (data['scenarios']['scenarios'] as List).firstWhere((s) => s['id'] == scenarioId) as Map<String, dynamic>;
  final role = sc['role'] as String;
  final lossLimit = ((sc['loseCondition'] as Map<String, dynamic>)['value'] as num?)?.toDouble() ?? 100.0;
  final abilities = (data[role == 'rescuer' ? 'abilities_rescuer' : 'abilities_rogue']['abilities'] as List).cast<Map<String, dynamic>>();
  final cheapestFirst = [...abilities]..sort((a, b) => (a['baseCost'] as int).compareTo(b['baseCost'] as int));

  for (var m = 0; m < matches; m++) {
    final seed = startSeed + m * 997;
    final engine = Engine(data: data, scenarioId: scenarioId, difficulty: difficulty, seed: seed);
    final rnd = math.Random(seed ^ 0x5eed);
    var maxThreat = 0.0;
    var guard = 0;

    // rescuer: the first base is chosen at day 0 (a random region for the ordinary player, the AI's start region for the
    // smart bot and the greedy reference; the idle bot plays nothing)
    if (role == 'rescuer' && bot != 'bot_idle') {
      final regionIds = engine.state.regions.keys.toList();
      final base = (bot == 'bot_none' || bot == 'bot_none20')
          ? regionIds[rnd.nextInt(regionIds.length)]
          : engine.state.startRegionIds.first;
      engine.apply(ChooseStartRegion(base));
    }

    while (!engine.state.ended && engine.state.day < 240 && guard++ < 1000) {
      // bubbles
      if (bot != 'bot_idle') {
        final ratio = (bot == 'bot_none' || bot == 'bot_none20') ? 0.6 : 1.0;
        for (final id in engine.state.bubbles.map((b) => b.id).toList()) {
          if (ratio >= 1.0 || rnd.nextDouble() < ratio) engine.apply(CollectBubble(id));
        }
      }

      // events
      if (engine.state.pendingEvent != null) {
        switch (bot) {
          case 'bot_none':
          case 'bot_none20':
            final r = rnd.nextDouble();
            final first = r < 0.5 ? 0 : (r < 0.85 ? 1 : 2);
            _resolveEvent(engine, (n) => [first >= n ? n - 1 : first, 0]);
          default:
            _resolveEvent(engine, (n) => [for (var i = 0; i < n; i++) i]);
        }
      }

      // purchases
      switch (bot) {
        case 'bot_greedy':
          for (final ab in abilities) {
            if (!engine.state.ownedAbilityIds.contains(ab['id'])) {
              if (_ok(engine.apply(BuyAbility(ab['id'] as String)))) break;
            }
          }
        case 'bot_none':
          for (final ab in cheapestFirst) {
            if (engine.state.ownedAbilityIds.contains(ab['id'])) continue;
            if (_ok(engine.apply(BuyAbility(ab['id'] as String)))) break;
          }
        case 'bot_none20':
          if (engine.state.day % 20 == 0) {
            for (final ab in cheapestFirst) {
              if (engine.state.ownedAbilityIds.contains(ab['id'])) continue;
              if (_ok(engine.apply(BuyAbility(ab['id'] as String)))) break;
            }
          }
        case 'bot_smart':
          // g9f: category priorities of the plan; inside the chosen category the ability with the best progress rate
          // per point among those that can actually be bought (prerequisites met, no conflict); points are saved
          // for it instead of being spent on a lower category. Bubbles: all; no ads, no lab features.
          if (smartOpts['actions'] == 1) _smartActions(engine, abilities, role);
          for (final cat in _smartCategoryOrder(engine, role, lossLimit)) {
            final owned = engine.state.ownedAbilityIds;
            final open = abilities.where((a) {
              if (a['category'] != cat || owned.contains(a['id'])) return false;
              final req = (a['requires'] as List? ?? const []).cast<String>();
              final conf = (a['conflicts'] as List? ?? const []).cast<String>();
              return req.every(owned.contains) && !conf.any(owned.contains);
            }).toList();
            if (open.isEmpty) continue;
            double score(Map<String, dynamic> a) {
              final rates = (a['rates'] as Map<String, dynamic>? ?? const {});
              final main = ((rates[role == 'rescuer' ? 'containment_progress' : 'autonomy'] ?? 0) as num).toDouble();
              final side = ((rates['loc_reduce_pct'] ?? rates['cm_reduce_pct'] ?? 0) as num).toDouble() / 100.0;
              final reveal = ((rates['reveal'] ?? 0) as num).toDouble() * smartRevealW;
              if (smartOpts['score'] != 1) return 0.0;
              return (main + side + reveal) / (a['baseCost'] as int);
            }
            open.sort((a, b) {
              final c = score(b).compareTo(score(a));
              return c != 0 ? c : (a['baseCost'] as int).compareTo(b['baseCost'] as int);
            });
            // Buy the best one of the category when affordable; wait for it only when it is almost affordable,
            // otherwise try the next category (saving for 25 days idles the whole economy).
            final res = engine.apply(BuyAbility(open.first['id'] as String));
            if (_ok(res)) break;
            final m = RegExp(r'need (\d+), have ([\d.]+)').firstMatch(res.whereType<CommandRejected>().first.reason);
            if (m != null && int.parse(m.group(1)!) - double.parse(m.group(2)!) <= smartWaitPts) break;
          }
        default: // bot_idle
          break;
      }

      engine.step();
      if (traceMatch && m == 0 && engine.state.day % 20 == 0) {
        final g = engine.state.globalVars;
        print('  d${engine.state.day} LoC=${g.lossOfControl.toStringAsFixed(1)} cont=${g.containmentProgress.toStringAsFixed(1)} aut=${g.autonomyProgress.toStringAsFixed(1)} cm=${g.countermeasureProgress.toStringAsFixed(1)} Og=${g.oversightGlobal.toStringAsFixed(0)} T=${g.publicTrust.toStringAsFixed(0)} C=${g.aiCapability.toStringAsFixed(0)} S=${g.aiStealth.toStringAsFixed(0)} A=${g.attention.toStringAsFixed(0)} pts=${g.points.toStringAsFixed(0)} own=${engine.state.ownedAbilityIds.length} rates=${engine.state.rates}');
      }

      final threat = role == 'rescuer' ? engine.state.globalVars.lossOfControl : engine.state.globalVars.countermeasureProgress;
      if (threat > maxThreat) maxThreat = threat;
    }

    final res = engine.state.endResult ?? 'unknown';
    if (res == 'win') {
      wins++;
    } else if (res == 'narrowWin') {
      narrowWins++;
    } else if (res == 'narrowLose') {
      narrowLosses++;
    } else {
      losses++;
    }
    if (res == 'win' || res == 'narrowWin') winDays += engine.state.day;

    totalDays += engine.state.day;
    totalPoints += engine.state.globalVars.points;
    peakThreatSum += maxThreat;
  }

  return SimResult(
    scenarioId: scenarioId,
    difficulty: difficulty,
    bot: bot,
    matches: matches,
    wins: wins,
    losses: losses,
    narrowWins: narrowWins,
    narrowLosses: narrowLosses,
    avgDays: totalDays / matches,
    avgWinDay: (wins + narrowWins) == 0 ? 0 : winDays / (wins + narrowWins),
    avgPoints: totalPoints / matches,
    peakThreat: peakThreatSum / matches,
  );
}

const _scenarioIds = [
  's1_first_signal',
  's2_open_weights',
  's3_brownout',
  's4_silent_partner',
  's5_broken_trust',
  's6_the_leap',
];
const _difficulties = ['normal', 'hard', 'expert'];

void main(List<String> args) {
  var bot = 'bot_greedy';
  var bots = <String>[];
  var scenario = 's1_first_signal';
  var difficulty = 'normal';
  var seed = 20261102;
  var matches = 10;
  var runAll = false;
  var csv = false;
  var dataDir = 'data';
  var diffs = _difficulties;
  final overrides = <String, num>{};
  String? scopeArg;
  String? periodsArg;
  String? costsArg;
  var only = <String>[];

  for (var i = 0; i < args.length; i++) {
    final hasNext = i + 1 < args.length;
    if (args[i] == '--trace') traceMatch = true;
    if (args[i] == '--scope' && hasNext) scopeArg = args[i + 1];
    if (args[i] == '--smart' && hasNext) {
      for (final kv in args[i + 1].split(',')) {
        final p = kv.split('=');
        if (p[0] == 'wait') {
          smartWaitPts = double.parse(p[1]);
        } else if (p[0] == 'reveal') {
          smartRevealW = double.parse(p[1]);
        } else {
          smartOpts[p[0]] = int.parse(p[1]);
        }
      }
    }
    if (args[i] == '--periods' && hasNext) periodsArg = args[i + 1];
    if (args[i] == '--costs' && hasNext) costsArg = args[i + 1];
    if (args[i] == '--only' && hasNext) only = args[i + 1].split(',');
    if (args[i] == '--bot' && hasNext) bot = args[i + 1];
    if (args[i] == '--bots' && hasNext) bots = args[i + 1].split(',');
    if (args[i] == '--scenario' && hasNext) scenario = args[i + 1];
    if (args[i] == '--difficulty' && hasNext) difficulty = args[i + 1];
    if (args[i] == '--seed' && hasNext) seed = int.parse(args[i + 1]);
    if (args[i] == '--matches' && hasNext) matches = int.parse(args[i + 1]);
    if (args[i] == '--data' && hasNext) dataDir = args[i + 1];
    if (args[i] == '--all') runAll = true;
    if (args[i] == '--csv') csv = true;
    if (args[i] == '--difficulties' && hasNext) diffs = args[i + 1].split(',');
    if (args[i] == '--set' && hasNext) {
      for (final kv in args[i + 1].split(',')) {
        final p = kv.split('=');
        overrides[p[0]] = num.parse(p[1]);
      }
    }
  }

  final data = loadData(dataDir);
  final balance = data['balance'] as Map<String, dynamic>;
  final consts = balance['constants'] as Map<String, dynamic>;
  // --set key=value : a constant, or a dotted path into balance.json (scenarioOverrides.s1_first_signal.locMult=0.9)
  overrides.forEach((k, v) {
    if (!k.contains('.')) {
      if (!consts.containsKey(k)) throw ArgumentError('unknown balance constant $k');
      consts[k] = v;
      return;
    }
    final parts = k.split('.');
    var node = balance;
    for (var i = 0; i < parts.length - 1; i++) {
      node = node[parts[i]] as Map<String, dynamic>;
    }
    if (!node.containsKey(parts.last)) throw ArgumentError('unknown balance key $k');
    node[parts.last] = v;
  });
  // --scope rescuer=a|b|c;rogue_ai=x|y : which opponent parameters the Hard/Expert multiplier scales
  if (scopeArg != null) {
    final scope = balance['difficultyScope'] as Map<String, dynamic>;
    for (final part in scopeArg.split(';')) {
      final kv = part.split('=');
      scope[kv[0]] = kv[1].isEmpty ? <String>[] : kv[1].split('|');
    }
  }
  if (costsArg != null) {
    consts['difficultyCostMult'] = costsArg.split(':').map(double.parse).toList();
  }
  if (periodsArg != null) {
    consts['opponentMovePeriodDays'] = periodsArg.split(':').map(int.parse).toList();
  }

  if (csv) {
    // bot,scenario,difficulty,winPct,avgDays,avgWinDay,peakThreat,avgPoints
    for (final b in (bots.isEmpty ? [bot] : bots)) {
      for (final sc in _scenarioIds) {
        if (only.isNotEmpty && !only.any(sc.startsWith)) continue;
        for (final d in diffs) {
          final r = runSimulation(data: data, scenarioId: sc, difficulty: d, bot: b, matches: matches, startSeed: seed);
          print('$b,$sc,$d,${(r.winRate * 100).toStringAsFixed(1)},${r.avgDays.toStringAsFixed(1)},'
              '${r.avgWinDay.toStringAsFixed(1)},${r.peakThreat.toStringAsFixed(1)},${r.avgPoints.toStringAsFixed(1)}');
        }
      }
    }
    return;
  }

  if (runAll) {
    print('Zero Oversight balance suite: bot $bot, $matches matches per cell');
    for (final sc in _scenarioIds) {
      for (final d in _difficulties) {
        final res = runSimulation(data: data, scenarioId: sc, difficulty: d, bot: bot, matches: matches, startSeed: seed);
        print('  ${res.scenarioId.padRight(18)} | ${res.difficulty.padRight(8)} | Win%: ${(res.winRate * 100).toStringAsFixed(1).padLeft(5)}% | '
            'AvgDays: ${res.avgDays.toStringAsFixed(1).padLeft(5)} | PeakThreat: ${res.peakThreat.toStringAsFixed(1).padLeft(5)}');
      }
    }
    return;
  }

  final res = runSimulation(data: data, scenarioId: scenario, difficulty: difficulty, bot: bot, matches: matches, startSeed: seed);
  print('Bot: $bot | Scenario: $scenario | Difficulty: $difficulty | Matches: $matches');
  print('Win%: ${(res.winRate * 100).toStringAsFixed(1)}% (Wins: ${res.wins}, NarrowWins: ${res.narrowWins}, '
      'Losses: ${res.losses}, NarrowLosses: ${res.narrowLosses})');
  print('Avg Days: ${res.avgDays.toStringAsFixed(1)} | Avg Win Day: ${res.avgWinDay.toStringAsFixed(1)} | '
      'Avg Points: ${res.avgPoints.toStringAsFixed(1)} | Peak Threat: ${res.peakThreat.toStringAsFixed(1)}');
}
