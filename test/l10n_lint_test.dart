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
}
