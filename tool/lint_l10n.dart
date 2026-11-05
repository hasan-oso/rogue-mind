// ignore_for_file: avoid_print, prefer_interpolation_to_compose_strings
// A16 / D68: fails when an ARB key is missing in any language, or the UI code carries
// hard-coded player-visible text. Mark a justified exception with `// l10n-ok: <reason>` on the line.
//
//   dart run tool/lint_l10n.dart
import 'dart:convert';
import 'dart:io';

const _langs = ['ar', 'tr', 'en'];

final _placeholder = RegExp(r'\{([a-zA-Z0-9_]+)\}');
final _letters = RegExp(r'[A-Za-zÀ-ɏ؀-ۿ]');
const _lit = r'''(?:'(?:[^'\\]|\\.)*'|"(?:[^"\\]|\\.)*")''';

// Text('..') / Text("..") / adjacent literals, SelectableText, Tooltip(message:), TextSpan(text:)
final _textCall = RegExp(
  r'\b(?:Text|SelectableText)\s*\(\s*(?:const\s+)?(' + _lit + r'(?:\s*' + _lit + r')*)',
);
// named arguments that render text
final _namedArg = RegExp(
  r'\b(hintText|labelText|helperText|errorText|tooltip|semanticLabel|semanticsLabel|message|'
  r'counterText|prefixText|suffixText|title|label|subtitle|content|text)\s*:\s*(?:const\s+)?(' + _lit + r')',
);
// cond ? 'literal' : 'literal'  (language / state switching with literals)
final _ternaryLit = RegExp(r'\?\s*(?:const\s+)?' + _lit + r'\s*:\s*(?:const\s+)?' + _lit);
// language switching by hand instead of ARB
final _langBranch = RegExp(r'\bis(?:Arabic|Turkish|English)\b\s*\?|languageCode\s*==\s*[\x27"](?:ar|tr|en)[\x27"]\s*\?');

// Owner decision: Latin digits 0-9 only, in every language (no Arabic-Indic ٠-٩, no Persian ۰-۹).
final _easternDigits = RegExp('[٠-٩۰-۹٪-٬]');

bool _hasLetters(String literal) {
  final inner = literal
      .substring(1, literal.length - 1)
      .replaceAll(RegExp(r'\$\{[^}]*\}'), '')
      .replaceAll(RegExp(r'\$[A-Za-z_]\w*'), '')
      .replaceAll(RegExp(r'\\[nrt]'), ' ');
  return _letters.hasMatch(inner);
}

Map<String, Map<String, dynamic>> _loadArbs(String dir) {
  final out = <String, Map<String, dynamic>>{};
  for (final l in _langs) {
    final f = File('$dir/app_$l.arb');
    if (!f.existsSync()) {
      out[l] = {};
      continue;
    }
    out[l] = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  }
  return out;
}

/// ARB parity: identical keys, non-empty values, identical placeholders.
List<String> lintArbs({String dir = 'lib/l10n'}) {
  final errors = <String>[];
  final arbs = _loadArbs(dir);
  Set<String> keysOf(Map<String, dynamic> m) => m.keys.where((k) => !k.startsWith('@')).toSet();

  final all = <String>{for (final l in _langs) ...keysOf(arbs[l]!)};
  for (final l in _langs) {
    final have = keysOf(arbs[l]!);
    for (final k in all.difference(have)) {
      errors.add('ARB: key "$k" missing in app_$l.arb');
    }
  }
  for (final k in all) {
    Set<String>? ref;
    for (final l in _langs) {
      final v = arbs[l]![k];
      if (v == null) continue;
      if (v is! String || v.trim().isEmpty) {
        errors.add('ARB: key "$k" is empty in app_$l.arb');
        continue;
      }
      final ph = _placeholder.allMatches(v).map((m) => m.group(1)!).toSet();
      ref ??= ph;
      if (ph.length != ref.length || !ph.containsAll(ref)) {
        errors.add('ARB: key "$k" placeholders differ in app_$l.arb ($ph vs $ref)');
      }
    }
  }
  for (final l in _langs) {
    for (final e in arbs[l]!.entries) {
      if (e.key.startsWith('@')) continue;
      final v = e.value;
      if (v is String && _easternDigits.hasMatch(v)) {
        errors.add('ARB: key "${e.key}" in app_$l.arb contains an Arabic-Indic digit; use 0-9');
      }
    }
  }
  return errors;
}

/// Hard-coded visible text in lib/ (excluding generated localizations).
List<String> lintSources({String dir = 'lib'}) {
  final errors = <String>[];
  final root = Directory(dir);
  if (!root.existsSync()) return errors;

  final files = root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .where((f) => !f.path.replaceAll('\\', '/').contains('/l10n/gen/'))
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));

  for (final f in files) {
    final lines = f.readAsLinesSync();
    final rel = f.path.replaceAll('\\', '/');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final trimmed = line.trimLeft();
      if (trimmed.startsWith('//') || trimmed.startsWith('///') || trimmed.startsWith('import ')) continue;
      if (_easternDigits.hasMatch(line)) {
        errors.add('$rel:${i + 1}: Arabic-Indic digit in UI source; use 0-9');
        continue;
      }
      if (line.contains('l10n-ok')) continue;
      // G11c: the game's name lives only in tool/app_name.json (tool/gen_app_name.dart spreads it)
      for (final n in _appNames) {
        if (line.toLowerCase().contains(n)) errors.add('$rel:${i + 1}: the game name is spelled in code (use appName from ARB): ${line.trim()}');
      }
      // join with the next lines so `Text(\n 'x')` is caught
      final window = [line, if (i + 1 < lines.length) lines[i + 1]].join(' ');

      void flag(String why, String snippet) => errors.add('$rel:${i + 1}: $why: ${snippet.trim()}');

      for (final m in _textCall.allMatches(line.contains('Text') ? window : line)) {
        if (!window.startsWith(line) || !line.contains(m.group(0)!.split('(').first)) continue;
        if (_hasLetters(m.group(1)!)) flag('hard-coded text', m.group(0)!);
      }
      for (final m in _namedArg.allMatches(line)) {
        if (_hasLetters(m.group(2)!)) flag('hard-coded ${m.group(1)}', m.group(0)!);
      }
      for (final m in _ternaryLit.allMatches(line)) {
        if (_hasLetters(m.group(0)!)) flag('literal ternary', m.group(0)!);
      }
      if (_langBranch.hasMatch(line)) flag('manual language branch (use ARB)', line);
    }
  }
  return errors;
}

/// The game's names (lower case) from tool/app_name.json: they may not appear in lib/ code.
final List<String> _appNames = () {
  final f = File('tool/app_name.json');
  if (!f.existsSync()) return <String>[];
  final m = jsonDecode(f.readAsStringSync()) as Map<String, dynamic>;
  // only the three names (ar / tr / en); the store listing text beside them is not a name
  return [for (final l in ['ar', 'tr', 'en']) (m[l] as String).toLowerCase()];
}();

void main() {
  final errors = [...lintArbs(), ...lintSources()];
  if (errors.isEmpty) {
    print('lint_l10n: OK (ARB parity + no hard-coded UI text)');
    return;
  }
  for (final e in errors) {
    stderr.writeln(e);
  }
  stderr.writeln('lint_l10n: ${errors.length} problem(s)');
  exit(1);
}
