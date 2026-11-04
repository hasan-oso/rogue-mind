// ignore_for_file: avoid_print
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
  final double avgPoints;
  final double peakThreat;

  double get winRate => (wins + narrowWins) / matches;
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
  var totalPoints = 0.0;
  var peakThreatSum = 0.0;

  final sc = (data['scenarios']['scenarios'] as List)
      .firstWhere((s) => s['id'] == scenarioId) as Map<String, dynamic>;
  final role = sc['role'] as String;
  final abilitiesList = (data[role == 'rescuer' ? 'abilities_rescuer' : 'abilities_rogue']['abilities'] as List)
      .cast<Map<String, dynamic>>();

  for (var m = 0; m < matches; m++) {
    final currentSeed = startSeed + m * 997;
    final engine = Engine(
      data: data,
      scenarioId: scenarioId,
      difficulty: difficulty,
      seed: currentSeed,
    );

    var maxThreat = 0.0;
    final rnd = math.Random(currentSeed ^ 0x5eed);
    final cheapestFirst = [...abilitiesList]..sort((a, b) => (a['baseCost'] as int).compareTo(b['baseCost'] as int));

    while (!engine.state.ended && engine.state.day < 240) {
      if (bot == 'bot_none') {
        for (final b in engine.state.bubbles.map((b) => b.id).toList()) {
          if (rnd.nextDouble() < 0.6) engine.apply(CollectBubble(b));
        }
        final pending = engine.state.pendingEvent;
        if (pending != null) {
          final choices = pending['choices'] as List? ?? [];
          final r = rnd.nextDouble();
          var idx = r < 0.5 ? 0 : (r < 0.85 ? 1 : 2);
          if (idx >= choices.length) idx = choices.isEmpty ? 0 : choices.length - 1;
          final cost = choices.isEmpty ? 0 : (choices[idx]['costPoints'] as int? ?? 0);
          if (engine.state.globalVars.points < cost) idx = 0;
          engine.apply(ChooseEvent(pending['id'] as String, idx));
        }
        if (engine.state.day % 20 == 0) {
          for (final ab in cheapestFirst) {
            final id = ab['id'] as String;
            if (engine.state.ownedAbilityIds.contains(id)) continue;
            if (engine.state.globalVars.points < (ab['baseCost'] as int)) continue;
            final res = engine.apply(BuyAbility(id));
            if (res.every((e) => e is! CommandRejected)) break;
          }
        }
        engine.step();
        final t = role == 'rescuer' ? engine.state.globalVars.lossOfControl : engine.state.globalVars.countermeasureProgress;
        if (t > maxThreat) maxThreat = t;
        continue;
      }

      // 1. Collect bubbles if bot is greedy/smart
      if (bot != 'bot_idle' && engine.state.bubbles.isNotEmpty) {
        final bIds = engine.state.bubbles.map((b) => b.id).toList();
        for (final bId in bIds) {
          engine.apply(CollectBubble(bId));
        }
      }

      // 2. Event choice
      if (engine.state.pendingEvent != null) {
        final evId = engine.state.pendingEvent!['id'] as String;
        final choices = engine.state.pendingEvent!['choices'] as List? ?? [];
        if (bot == 'bot_idle' || choices.isEmpty) {
          engine.apply(ChooseEvent(evId, 0));
        } else {
          // Choose lowest cost or best effect
          var bestIdx = 0;
          for (var c = 0; c < choices.length; c++) {
            final cost = choices[c]['costPoints'] as int? ?? 0;
            if (engine.state.globalVars.points >= cost) {
              bestIdx = c;
              break;
            }
          }
          engine.apply(ChooseEvent(evId, bestIdx));
        }
      }

      // 3. Buy abilities if greedy or smart
      if (bot != 'bot_idle') {
        for (final ab in abilitiesList) {
          final id = ab['id'] as String;
          if (!engine.state.ownedAbilityIds.contains(id)) {
            final cost = ab['baseCost'] as int;
            if (engine.state.globalVars.points >= cost) {
              // Try buying
              final res = engine.apply(BuyAbility(id));
              if (res.every((e) => e is! CommandRejected)) {
                // Bought
                if (bot == 'bot_greedy') break;
              }
            }
          }
        }
      }

      engine.step();

      final currentThreat = role == 'rescuer'
          ? engine.state.globalVars.lossOfControl
          : engine.state.globalVars.countermeasureProgress;
      if (currentThreat > maxThreat) {
        maxThreat = currentThreat;
      }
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
    avgPoints: totalPoints / matches,
    peakThreat: peakThreatSum / matches,
  );
}

void main(List<String> args) {
  var bot = 'bot_greedy';
  var scenario = 's1_first_signal';
  var difficulty = 'normal';
  var seed = 20261102;
  var matches = 10;
  var runAll = false;
  var dataDir = 'data';

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--bot' && i + 1 < args.length) bot = args[i + 1];
    if (args[i] == '--scenario' && i + 1 < args.length) scenario = args[i + 1];
    if (args[i] == '--difficulty' && i + 1 < args.length) difficulty = args[i + 1];
    if (args[i] == '--seed' && i + 1 < args.length) seed = int.parse(args[i + 1]);
    if (args[i] == '--matches' && i + 1 < args.length) matches = int.parse(args[i + 1]);
    if (args[i] == '--all') runAll = true;
    if (args[i] == '--data' && i + 1 < args.length) dataDir = args[i + 1];
  }

  final data = loadData(dataDir);

  if (runAll) {
    print('========================================================================');
    print('  Zero Oversight Comprehensive Balance Suite (G5)');
    print('  Simulating all 6 Scenarios x 3 Difficulties (bot: $bot, $matches matches each)');
    print('========================================================================');

    final scenarios = [
      's1_first_signal',
      's2_open_weights',
      's3_brownout',
      's4_silent_partner',
      's5_broken_trust',
      's6_the_leap',
    ];

    final difficulties = ['normal', 'hard', 'expert'];
    final results = <SimResult>[];

    for (final scId in scenarios) {
      for (final diff in difficulties) {
        final res = runSimulation(
          data: data,
          scenarioId: scId,
          difficulty: diff,
          bot: bot,
          matches: matches,
          startSeed: seed,
        );
        results.add(res);

        final winRatePct = (res.winRate * 100).toStringAsFixed(1);
        print(
          '  ${res.scenarioId.padRight(18)} | ${res.difficulty.padRight(8)} | '
          'Win%: ${winRatePct.padLeft(5)}% | AvgDays: ${res.avgDays.toStringAsFixed(1).padLeft(5)} | '
          'PeakThreat: ${res.peakThreat.toStringAsFixed(1).padLeft(5)}',
        );
      }
    }

    print('========================================================================');
    print('BALANCE AUDIT COMPLETED: ${results.length} matrix cells simulated.');
    print('========================================================================');
  } else {
    print('========================================================');
    print('  Zero Oversight Simulation Runner');
    print('  Bot: $bot | Scenario: $scenario | Difficulty: $difficulty | Matches: $matches');
    print('========================================================');

    final res = runSimulation(
      data: data,
      scenarioId: scenario,
      difficulty: difficulty,
      bot: bot,
      matches: matches,
      startSeed: seed,
    );

    print(
      'Results: Win%: ${(res.winRate * 100).toStringAsFixed(1)}% '
      '(Wins: ${res.wins}, NarrowWins: ${res.narrowWins}, Losses: ${res.losses}, NarrowLosses: ${res.narrowLosses})',
    );
    print('Avg Days: ${res.avgDays.toStringAsFixed(1)} | Avg Points: ${res.avgPoints.toStringAsFixed(1)} | Peak Threat: ${res.peakThreat.toStringAsFixed(1)}');
    print('========================================================');
  }
}
