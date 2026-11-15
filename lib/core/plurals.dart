import '../l10n/gen/app_localizations.dart';

/// G18: ONE place that writes a count with its noun in the three languages (Latin digits): "1 point", "2 points" / "1 نقطة، 2 نقطتان،
/// 3–10 نقاط، 11 فما فوق نقطة" / "5 puan". Every text that has a number and a counted noun (points, days, countries, teams) gets its
/// phrase from here; the translations only hold the words around it.
class Plurals {
  const Plurals._();

  static String points(AppLocalizations l, num n) => _phrase(l.localeName, n, const _Noun(ar: ('نقطة', 'نقطتان', 'نقاط', 'نقطة'), en: ('point', 'points'), tr: 'puan'));
  static String days(AppLocalizations l, num n) => _phrase(l.localeName, n, const _Noun(ar: ('يوم', 'يومان', 'أيام', 'يوماً'), en: ('day', 'days'), tr: 'gün'));
  static String countries(AppLocalizations l, num n) => _phrase(l.localeName, n, const _Noun(ar: ('بلد', 'بلدان', 'بلدان', 'بلداً'), en: ('country', 'countries'), tr: 'ülke'));
  static String teams(AppLocalizations l, num n) => _phrase(l.localeName, n, const _Noun(ar: ('فريق', 'فريقان', 'فرق', 'فريقاً'), en: ('team', 'teams'), tr: 'ekip'));

  static String _phrase(String lang, num n, _Noun noun) {
    final v = n.round();
    final a = v.abs();
    switch (lang) {
      case 'ar':
        final (one, two, few, many) = noun.ar;
        if (a == 1) return '$v $one';
        if (a == 2) return '$v $two';
        if (a >= 3 && a <= 10) return '$v $few';
        return '$v $many';
      case 'tr':
        return '$v ${noun.tr}';
      default:
        return '$v ${a == 1 ? noun.en.$1 : noun.en.$2}';
    }
  }
}

class _Noun {
  const _Noun({required this.ar, required this.en, required this.tr});
  final (String, String, String, String) ar;
  final (String, String) en;
  final String tr;
}
