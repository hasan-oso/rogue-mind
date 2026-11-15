import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// docs/MATCH_WINDOWS.md: the places that can open a window during a match. Adding a new one must be a conscious decision:
/// update the list in the document and the numbers here.
void main() {
  int count(String file, String pattern) => RegExp(RegExp.escape(pattern)).allMatches(File(file).readAsStringSync()).length;

  test('match screen opens windows from exactly the documented places', () {
    const f = 'lib/ui/screens/match_screen.dart';
    expect(count(f, 'showDialog<void>('), 4, reason: 'decision dialog + the full-screen sheets helper + the resume card (G18) + the end-of-lesson window (G18)');
    expect(count(f, 'showModalBottomSheet<void>('), 1, reason: 'region sheet (user tap only)');
    expect(count(f, 'OverlayEntry('), 1, reason: 'the guided tour');
    expect(count(f, 'Navigator.of(context).push<bool>('), 1, reason: 'the result screen');
  });

  test('no other source in lib/ui or lib/services opens a window, snack bar or alert in a match', () {
    final offenders = <String>[];
    for (final dir in ['lib/ui', 'lib/services']) {
      for (final e in Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
        final p = e.path.replaceAll(r'\', '/');
        if (p.endsWith('match_screen.dart')) continue;
        final src = e.readAsStringSync();
        for (final w in ['showDialog', 'showModalBottomSheet', 'showSnackBar', 'AlertDialog(', 'showGeneralDialog']) {
          if (src.contains(w)) offenders.add('$p: $w');
        }
      }
    }
    // the settings screen has its own confirmation dialog (not a match screen)
    offenders.removeWhere((o) => o.contains('settings_screen.dart'));
    // the menu's pre-screen of the rewarded interstitial (D33, G11f) is shown on the menu after a match, never inside one
    offenders.removeWhere((o) => o.contains('home_screen.dart'));
    // G11n: the "The rescuer is open" window of the setup wizard (a menu screen, never inside a match)
    offenders.removeWhere((o) => o.contains('new_game_screen.dart'));
    // G18: the one-line glossary window (a touch on an indicator, held clock) and the first-seen bubble
    offenders.removeWhere((o) => o.contains('glossary.dart'));
    expect(offenders, isEmpty);
  });
}
