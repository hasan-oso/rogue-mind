// ignore_for_file: avoid_print
// G11c: the game's name lives in ONE place, tool/app_name.json ({ar, tr, en}). This generator writes it to:
//   - tool/strings_overrides.json (keys app.name and home.title, read by tool/gen_arb.dart -> ARB appName / homeTitle,
//     which the loading screen, the menu, the system title and the share card use),
//   - android/app/src/main/res/values{,-ar,-tr}/strings.xml (the launcher name).
// No other file may spell the name (tool/lint_l10n.dart checks lib/). Run: dart run tool/gen_app_name.dart
// tool/gen_l10n.ps1 runs it before the ARB generator.
import 'dart:convert';
import 'dart:io';

String _upper(String s, String lang) {
  if (lang == 'tr') s = s.replaceAll('i', 'İ').replaceAll('ı', 'I');
  return s.toUpperCase();
}

void main() {
  final nameFile = File('tool/app_name.json');
  final names = (jsonDecode(nameFile.readAsStringSync()) as Map<String, dynamic>).cast<String, dynamic>();
  for (final l in ['ar', 'tr', 'en']) {
    final v = names[l];
    if (v is! String || v.trim().isEmpty || v.length > 24) {
      stderr.writeln('tool/app_name.json: "$l" must be a non-empty name of at most 24 characters');
      exit(1);
    }
  }

  // The store listing text lives beside the name (G11h): title <= 30, short description <= 80 (Google Play limits).
  for (final e in {'storeTitle': 30, 'shortDescription': 80}.entries) {
    final m = names[e.key] as Map<String, dynamic>?;
    for (final l in ['ar', 'tr', 'en']) {
      final v = m?[l];
      if (v is! String || v.trim().isEmpty || v.length > e.value) {
        stderr.writeln('tool/app_name.json: ${e.key}.$l must be non-empty and at most ${e.value} characters');
        exit(1);
      }
    }
  }

  // 1. string overrides (merged; every other override is kept)
  final ovFile = File('tool/strings_overrides.json');
  final ov = jsonDecode(ovFile.readAsStringSync()) as Map<String, dynamic>;
  final overrides = (ov['overrides'] as Map<String, dynamic>);
  overrides['app.name'] = {'ar': names['ar'], 'tr': names['tr'], 'en': names['en']};
  overrides['home.title'] = {
    'ar': names['ar'],
    'tr': _upper(names['tr'] as String, 'tr'),
    'en': _upper(names['en'] as String, 'en'),
  };
  ovFile.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(ov)}\n');

  // 2. launcher names (default = English)
  const dirs = {'values': 'en', 'values-ar': 'ar', 'values-tr': 'tr'};
  for (final e in dirs.entries) {
    final f = File('android/app/src/main/res/${e.key}/strings.xml');
    final xml = '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <string name="app_name">${names[e.value]}</string>\n</resources>\n';
    if (!f.existsSync() || f.readAsStringSync() != xml) f.writeAsStringSync(xml);
  }
  print('gen_app_name: ${names['en']} / ${names['tr']} / ${names['ar']}');
}
