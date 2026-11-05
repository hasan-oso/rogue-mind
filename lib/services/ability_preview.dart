import 'package:engine/engine.dart';

/// The AI screen's "ghost" preview (docs/G11_SPEC.md 4.1): how far an ability would move the three bars (spread,
/// visibility, capability) if it were bought now. Direct effects count as they are; percentage rates are turned into bar
/// points with the factors of data/free_play.json (aiScreen.previewFactors). It is an indication, not a promise.
class AbilityPreview {
  AbilityPreview._();

  /// {spread, visibility, capability}: bar points (positive grows the bar).
  static Map<String, double> of(Map<String, dynamic> ability, MatchState state, Map<String, dynamic> factors) {
    double f(String k) => (factors[k] as num).toDouble();
    var spread = 0.0, visibility = 0.0, capability = 0.0;
    final total = state.regions.length;

    int matched(dynamic target) {
      if (target is Map && target['tag'] != null) {
        return state.regions.values.where((r) => r.tags.contains(target['tag'])).length;
      }
      if (target == 'all') return total;
      return 1; // a single region (global / @region)
    }

    for (final e in (ability['effects'] as List? ?? const []).cast<Map<String, dynamic>>()) {
      if (e['op'] != 'add') continue;
      final v = (e['value'] as num).toDouble();
      switch (e['var']) {
        case 'ai_presence':
          spread += v * matched(e['target']) / total;
        case 'attention':
          visibility += v;
        case 'ai_capability':
          capability += v;
        case 'ai_stealth':
          visibility += v * f('stealthPointToVisibility');
      }
    }
    final action = ability['action'] as Map<String, dynamic>?;
    if (action != null && action['var'] == 'ai_presence') spread += (action['value'] as num).toDouble() / total;

    final rates = (ability['rates'] as Map?)?.cast<String, dynamic>() ?? const {};
    spread += ((rates['growth_pct'] as num?) ?? 0) * f('growthPctToSpread');
    visibility += ((rates['stealth_pct'] as num?) ?? 0) * f('stealthPctToVisibility');
    capability += ((rates['capability_pct'] as num?) ?? 0) * f('capabilityPctToCapability');
    return {'spread': spread, 'visibility': visibility, 'capability': capability};
  }
}
