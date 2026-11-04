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

List<String> _smartCategoryOrder(Engine engine, String role) {
  final g = engine.state.globalVars;
  if (role == 'rescuer') {
    final order = ['research', 'governance', 'response', 'society', 'infrastructure'];
    final infected = engine.state.regions.values.where((r) => r.aiPresence > 0).length;
    if (infected > 3) {
      order.remove('response');
      order.insert(0, 'response');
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
  final abilities = (data[role == 'rescuer' ? 'abilities_rescuer' : 'abilities_rogue']['abilities'] as List).cast<Map<String, dynamic>>();
  final cheapestFirst = [...abilities]..sort((a, b) => (a['baseCost'] as int).compareTo(b['baseCost'] as int));

  for (var m = 0; m < matches; m++) {
    final seed = startSeed + m * 997;
    final engine = Engine(data: data, scenarioId: scenarioId, difficulty: difficulty, seed: seed);
    final rnd = math.Random(seed ^ 0x5eed);
    var maxThreat = 0.0;
    var guard = 0;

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
          for (final cat in _smartCategoryOrder(engine, role)) {
            var bought = false;
            var waiting = false;
            for (final ab in cheapestFirst.where((a) => a['category'] == cat)) {
              if (engine.state.ownedAbilityIds.contains(ab['id'])) continue;
              if (_ok(engine.apply(BuyAbility(ab['id'] as String)))) {
                bought = true;
                break;
              }
              waiting = true;
            }
            if (bought || waiting) break; // saves points for the preferred category instead of falling through
          }
        default: // bot_idle
          break;
      }

      engine.step();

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

  for (var i = 0; i < args.length; i++) {
    final hasNext = i + 1 < args.length;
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
  final consts = (data['balance'] as Map<String, dynamic>)['constants'] as Map<String, dynamic>;
  overrides.forEach((k, v) {
    if (!consts.containsKey(k)) throw ArgumentError('unknown balance constant $k');
    consts[k] = v;
  });

  if (csv) {
    // bot,scenario,difficulty,winPct,avgDays,avgWinDay,peakThreat,avgPoints
    for (final b in (bots.isEmpty ? [bot] : bots)) {
      for (final sc in _scenarioIds) {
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
