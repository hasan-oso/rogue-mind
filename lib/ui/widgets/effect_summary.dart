import '../../l10n/gen/app_localizations.dart';

/// Localized label of an effect `var` (global stat, points, or region stat).
String effectVarLabel(AppLocalizations l, String varName, {required bool regional}) {
  if (regional) {
    switch (varName) {
      case 'ai_presence':
        return l.regionAiPresence;
      case 'oversight':
        return l.regionOversight;
      case 'trust':
        return l.regionTrust;
    }
  }
  switch (varName) {
    case 'points':
      return l.commonPoints;
    case 'loss_of_control':
      return l.statLossOfControl;
    case 'public_trust':
      return l.statPublicTrust;
    case 'oversight_global':
      return l.statOversightGlobal;
    case 'ai_capability':
      return l.statAiCapability;
    case 'ai_stealth':
      return l.statAiStealth;
    case 'attention':
      return l.statAttention;
    case 'containment_progress':
      return l.statContainmentProgress;
    case 'autonomy_progress':
      return l.statAutonomyProgress;
    case 'countermeasure_progress':
      return l.statCountermeasureProgress;
    case 'ai_presence':
      return l.regionAiPresence;
    case 'oversight':
      return l.regionOversight;
    case 'trust':
      return l.regionTrust;
  }
  return varName;
}

String _num(num v) {
  final d = v.toDouble();
  return d == d.roundToDouble() ? d.round().toString() : d.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
}

String _term(AppLocalizations l, Map<String, dynamic> fx) {
  final op = fx['op'] as String;
  final value = fx['value'] as num;
  final regional = fx['target'] is Map;
  var label = effectVarLabel(l, fx['var'] as String, regional: regional);
  if (regional) label = l.effectRegional(label);

  final String amount;
  switch (op) {
    case 'add':
      amount = value < 0 ? '−${_num(value.abs())}' : '+${_num(value)}';
      break;
    case 'mul':
      amount = '×${_num(value)}';
      break;
    default:
      amount = '= ${_num(value)}';
  }

  final days = fx['durationDays'] as int?;
  final suffix = days != null ? ' (${l.effectDays(days)})' : '';
  return '$amount $label$suffix';
}

/// Numeric effect line shown under an event choice, e.g. "+5 Points · −3 Public Trust".
String summarizeEffects(AppLocalizations l, List<dynamic> effects) {
  if (effects.isEmpty) return l.eventEffectsNone;
  return effects.map((e) => _term(l, (e as Map).cast<String, dynamic>())).join(' · ');
}
