import 'dart:convert';
import 'dart:io';

Map<String, dynamic> loadTestData([String rootPath = '../../data']) {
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
    'ai_types',
    'free_play',
    'free_events',
    'free_strikes',
    'lab_slots',
    'network',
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

