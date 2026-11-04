import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/lint_l10n.dart';

/// A16 / D68: the same checks `tool/build_release.ps1` runs, so `flutter test` fails first.
void main() {
  test('ARB files have identical keys and placeholders in ar/tr/en', () {
    expect(lintArbs(), isEmpty);
  });

  test('no hard-coded player-visible text in lib/', () {
    final problems = lintSources();
    expect(problems, isEmpty, reason: problems.take(40).join('\n'));
  });

  test('Arabic-Indic digits are rejected in UI sources and ARB values', () {
    final dir = Directory.systemTemp.createTempSync('lint_digits');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/screen.dart').writeAsStringSync("final x = '٣';\n");
    expect(lintSources(dir: dir.path), isNotEmpty);

    File('${dir.path}/app_ar.arb').writeAsStringSync('{"k": "١٢"}');
    File('${dir.path}/app_tr.arb').writeAsStringSync('{"k": "12"}');
    File('${dir.path}/app_en.arb').writeAsStringSync('{"k": "12"}');
    expect(lintArbs(dir: dir.path).any((e) => e.contains('Arabic-Indic')), isTrue);
  });
}
