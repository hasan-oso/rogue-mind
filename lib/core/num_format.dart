import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

/// Numbers the player reads: Latin digits 0-9 in every language, no exceptions (owner decision, A16 / D68).
/// Use for every number a player reads (points, days, costs, percentages).
class NumFmt {
  const NumFmt._(this._int, this._dec1);

  /// The context is only needed to keep call sites uniform; the output never depends on the locale.
  // ignore: avoid_unused_constructor_parameters
  factory NumFmt.of(BuildContext context) => NumFmt.latin();

  factory NumFmt.forLocale(String languageCode) => NumFmt.latin();

  factory NumFmt.latin() => NumFmt._(NumberFormat('#,##0', 'en'), NumberFormat('#,##0.0', 'en'));

  final NumberFormat _int;
  final NumberFormat _dec1;

  String n(num v) => _int.format(v.round());
  String d1(num v) => _dec1.format(v);
  String pct(num v) => '${_int.format(v.round())}%';

  /// Signed amount with a real minus sign, e.g. +5 / −3.
  String signed(num v) => v < 0 ? '−${_int.format(v.abs().round())}' : '+${_int.format(v.round())}';
}

/// A countdown as h:mm:ss (or m:ss under an hour) in Latin digits.
String clockText(Duration d) {
  final total = d.inSeconds < 0 ? 0 : d.inSeconds;
  final h = total ~/ 3600, m = (total % 3600) ~/ 60, sec = total % 60;
  String two(int v) => v < 10 ? '0$v' : '$v';
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '$m:${two(sec)}';
}
