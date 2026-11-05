import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// G11g: the free-play simulator (tool/sim/free.dart) runs on the shipped data and keeps its basic promises.
void main() {
  test('three bots x two types x Normal: the CSV is well formed and the idle bot never wins', () async {
    final r = await Process.run(
      Platform.isWindows ? 'dart.bat' : 'dart',
      ['run', 'tool/sim/free.dart', '--role', 'rogue_ai', '--bots', 'bot_idle,bot_none,bot_smart', '--types', 'chat,swarm', '--difficulties', 'normal', '--matches', '6'],
      runInShell: true,
    );
    final out = (r.stdout as String);
    final text = out.substring(out.indexOf('role,bot,type'));
    final rows = text.trim().split('\n').skip(1).map((l) => l.trim().split(',')).toList();
    expect(rows.length, 6);
    for (final c in rows) {
      expect(c.length, greaterThanOrEqualTo(10));
      expect(double.parse(c[4]), inInclusiveRange(0, 100));
    }
    for (final c in rows.where((c) => c[1] == 'bot_idle')) {
      expect(c[4], '0.0', reason: 'the game is not automatic');
    }
  }, timeout: const Timeout(Duration(minutes: 3)));

  test('the rescuer matrix runs too, and the same seed gives the same numbers', () async {
    Future<String> run() async {
      final r = await Process.run(
        Platform.isWindows ? 'dart.bat' : 'dart',
        ['run', 'tool/sim/free.dart', '--role', 'rescuer', '--bots', 'bot_smart', '--types', 'military', '--difficulties', 'hard', '--matches', '4', '--seed', '77'],
        runInShell: true,
      );
      final out = r.stdout as String;
      return out.substring(out.indexOf('role,bot,type'));
    }

    final a = await run();
    final b = await run();
    expect(a, b);
    expect(a, contains('rescuer,bot_smart,military,hard'));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
