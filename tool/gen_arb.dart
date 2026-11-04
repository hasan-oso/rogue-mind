// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

String toCamelCase(String key) {
  final parts = key.split(RegExp(r'[^a-zA-Z0-9]')).where((p) => p.isNotEmpty).toList();
  if (parts.isEmpty) return key;

  final first = parts.first.toLowerCase();
  final rest = parts.skip(1).map((p) {
    if (p.isEmpty) return '';
    return p[0].toUpperCase() + p.substring(1).toLowerCase();
  }).join('');

  return '$first$rest';
}

void main() {
  final uiStringsFile = File('data/ui_strings.json');
  if (!uiStringsFile.existsSync()) {
    stderr.writeln('data/ui_strings.json not found!');
    exit(1);
  }

  final json = jsonDecode(uiStringsFile.readAsStringSync()) as Map<String, dynamic>;
  final keys = Map<String, dynamic>.from(json['keys'] as Map<String, dynamic>? ?? {});

  // data/ui_strings.json is frozen (data/ rules); later strings live in tool/ui_strings_extra.json
  // and in per-area shards tool/strings/*.json (same {"keys": {...}} shape).
  final extraFiles = <File>[
    File('tool/ui_strings_extra.json'),
    ...(Directory('tool/strings').existsSync()
        ? (Directory('tool/strings').listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList()
          ..sort((a, b) => a.path.compareTo(b.path)))
        : <File>[]),
  ];
  for (final extraFile in extraFiles) {
    if (!extraFile.existsSync()) continue;
    final extra = jsonDecode(extraFile.readAsStringSync()) as Map<String, dynamic>;
    for (final e in (extra['keys'] as Map<String, dynamic>? ?? {}).entries) {
      if (keys.containsKey(e.key)) {
        stderr.writeln('Duplicate key ${e.key} (in ${extraFile.path})');
        exit(1);
      }
      keys[e.key] = e.value;
    }
  }

  // Owner wording decisions that replace a frozen string (D75: "data center"): tool/strings_overrides.json
  // {"overrides": {key: {ar, tr, en}}}; an override of an unknown key is an error.
  final overridesFile = File('tool/strings_overrides.json');
  if (overridesFile.existsSync()) {
    final ov = jsonDecode(overridesFile.readAsStringSync()) as Map<String, dynamic>;
    for (final e in (ov['overrides'] as Map<String, dynamic>? ?? {}).entries) {
      if (!keys.containsKey(e.key)) {
        stderr.writeln('Override of unknown key ${e.key}');
        exit(1);
      }
      keys[e.key] = e.value;
    }
  }

  final l10nDir = Directory('lib/l10n');
  if (!l10nDir.existsSync()) {
    l10nDir.createSync(recursive: true);
  }

  final arMap = <String, dynamic>{'@@locale': 'ar'};
  final trMap = <String, dynamic>{'@@locale': 'tr'};
  final enMap = <String, dynamic>{'@@locale': 'en'};

  final placeholderRegex = RegExp(r'\{([a-zA-Z0-9_]+)\}');

  for (final entry in keys.entries) {
    final rawKey = entry.key;
    final arbKey = toCamelCase(rawKey);
    final val = entry.value as Map<String, dynamic>;

    final arVal = val['ar'] as String? ?? '';
    final trVal = val['tr'] as String? ?? '';
    final enVal = val['en'] as String? ?? '';

    arMap[arbKey] = arVal;
    trMap[arbKey] = trVal;
    enMap[arbKey] = enVal;

    // Placeholders in enVal
    final matches = placeholderRegex.allMatches(enVal);
    if (matches.isNotEmpty) {
      final placeholders = <String, dynamic>{};
      for (final m in matches) {
        final phName = m.group(1)!;
        placeholders[phName] = {'type': 'Object'};
      }
      enMap['@$arbKey'] = {
        'description': rawKey,
        'placeholders': placeholders,
      };
    }
  }

  final encoder = const JsonEncoder.withIndent('  ');
  File('lib/l10n/app_ar.arb').writeAsStringSync('${encoder.convert(arMap)}\n');
  File('lib/l10n/app_tr.arb').writeAsStringSync('${encoder.convert(trMap)}\n');
  File('lib/l10n/app_en.arb').writeAsStringSync('${encoder.convert(enMap)}\n');

  print('Generated lib/l10n/app_*.arb (${keys.length} keys).');
}

