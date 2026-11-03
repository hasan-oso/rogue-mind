import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Locale-aware numbers: Arabic-Indic digits in `ar`, Latin elsewhere (A16 / D68).
/// Use for every number a player reads (points, days, costs, percentages).
class NumFmt {
  const NumFmt._(this._int, this._dec1, this._arabicDigits);

  factory NumFmt.of(BuildContext context) => NumFmt.forLocale(Localizations.localeOf(context).languageCode);

  // intl's `ar` data formats with Latin digits, so Arabic-Indic digits are mapped explicitly.
  factory NumFmt.forLocale(String languageCode) => NumFmt._(
        NumberFormat('#,##0', 'en'),
        NumberFormat('#,##0.0', 'en'),
        languageCode == 'ar',
      );

  final NumberFormat _int;
  final NumberFormat _dec1;
  final bool _arabicDigits;

  static const _arabicIndic = '٠١٢٣٤٥٦٧٨٩';

  String _loc(String s) {
    if (!_arabicDigits) return s;
    final b = StringBuffer();
    for (final r in s.runes) {
      final c = String.fromCharCode(r);
      if (r >= 0x30 && r <= 0x39) {
        b.write(_arabicIndic[r - 0x30]);
      } else if (c == ',') {
        b.write('٬');
      } else if (c == '.') {
        b.write('٫');
      } else if (c == '%') {
        b.write('٪');
      } else {
        b.write(c);
      }
    }
    return b.toString();
  }

  String n(num v) => _loc(_int.format(v.round()));
  String d1(num v) => _loc(_dec1.format(v));
  String pct(num v) => _loc('${_int.format(v.round())}%');
  /// Signed amount with a real minus sign, e.g. +5 / −3.
  String signed(num v) => _loc(v < 0 ? '−${_int.format(v.abs().round())}' : '+${_int.format(v.round())}');
}
