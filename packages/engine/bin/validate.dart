// ignore_for_file: avoid_print
import 'dart:io';
import 'package:engine/engine.dart';

void main(List<String> args) {
  final dataDirPath = args.isNotEmpty ? args.first : 'data';
  final dir = Directory(dataDirPath);

  if (!dir.existsSync()) {
    stderr.writeln('Data directory not found: $dataDirPath');
    exit(1);
  }

  final scenariosFile = File('${dir.path}/scenarios.json');
  String? scenariosRaw;
  if (scenariosFile.existsSync()) {
    scenariosRaw = scenariosFile.readAsStringSync();
  }

  final validator = DataValidator.fromDirectorySync(dir);
  final result = validator.validateAll(scenariosRawContent: scenariosRaw);

  print(result);

  if (!result.isValid) {
    stderr.writeln('DATA VALIDATION FAILED with ${result.errors.length} errors.');
    exit(1);
  }

  print('ALL DATA VALIDATION CHECKS PASSED.');
  exit(0);
}

