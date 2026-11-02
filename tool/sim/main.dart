// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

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

void main(List<String> args) {
  var bot = 'bot_idle';
  var scenario = 's1_first_signal';
  var difficulty = 'normal';
  var seed = 20261102;
  var matches = 1;

  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--bot' && i + 1 < args.length) bot = args[i + 1];
    if (args[i] == '--scenario' && i + 1 < args.length) scenario = args[i + 1];
    if (args[i] == '--difficulty' && i + 1 < args.length) difficulty = args[i + 1];
    if (args[i] == '--seed' && i + 1 < args.length) seed = int.parse(args[i + 1]);
    if (args[i] == '--matches' && i + 1 < args.length) matches = int.parse(args[i + 1]);
  }

  final data = loadData('data');

  print('========================================================');
  print('  Zero Oversight Simulation Engine (G1)');
  print('  Bot: $bot | Scenario: $scenario | Difficulty: $difficulty | Matches: $matches');
  print('========================================================');

  var wins = 0;
  var losses = 0;
  var totalDays = 0;

  for (var m = 0; m < matches; m++) {
    final currentSeed = seed + m * 997;
    final engine = Engine(
      data: data,
      scenarioId: scenario,
      difficulty: difficulty,
      seed: currentSeed,
    );

    var maxLoC = 0.0;
    var maxCm = 0.0;

    while (!engine.state.ended && engine.state.day < 240) {
      // If an event choice is pending:
      if (engine.state.pendingEvent != null) {
        final evId = engine.state.pendingEvent!['id'] as String;
        // bot_idle chooses first choice
        engine.apply(ChooseEvent(evId, 0));
      }

      engine.step();

      if (engine.state.globalVars.lossOfControl > maxLoC) {
        maxLoC = engine.state.globalVars.lossOfControl;
      }
      if (engine.state.globalVars.countermeasureProgress > maxCm) {
        maxCm = engine.state.globalVars.countermeasureProgress;
      }
    }

    final res = engine.state.endResult ?? 'unknown';
    if (res == 'win' || res == 'narrowWin') {
      wins++;
    } else {
      losses++;
    }
    totalDays += engine.state.day;

    print(
      'Match #${m + 1} (seed: $currentSeed): Result: $res (${engine.state.endReason}) | '
      'Day: ${engine.state.day} | Points: ${engine.state.globalVars.points.toStringAsFixed(1)} | '
      'Containment: ${engine.state.globalVars.containmentProgress.toStringAsFixed(1)} | '
      'Autonomy: ${engine.state.globalVars.autonomyProgress.toStringAsFixed(1)} | '
      'Peak LoC: ${maxLoC.toStringAsFixed(1)} | Peak CM: ${maxCm.toStringAsFixed(1)}',
    );
  }

  print('--------------------------------------------------------');
  print('Summary: Total: $matches | Wins: $wins | Losses: $losses | Avg Days: ${(totalDays / matches).toStringAsFixed(1)}');
  print('========================================================');
}

