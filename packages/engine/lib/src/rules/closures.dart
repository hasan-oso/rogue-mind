import '../model/match_state.dart';
import '../model/region_state.dart';

/// Closures of airports, seaports and borders (D75): derived from the global situation and the region's oversight,
/// with thresholds in data/actions.json `rules`. A closed link carries no spread (SpreadSimulator), and the same
/// predicates feed the news bar and the region sheet, so what the player reads is what the simulation does.
class Closures {
  Closures(this.rules);

  /// data/actions.json `rules`.
  final Map<String, dynamic> rules;

  double _n(String k) => (rules[k] as num).toDouble();

  bool airportClosed(MatchState s, RegionState r) =>
      s.globalVars.attention > _n('closeAirAttention') ||
      s.globalVars.containmentProgress > _n('closeAirContainment') ||
      r.oversight > _n('closeAirOversight');

  bool seaportClosed(MatchState s, RegionState r) =>
      s.globalVars.attention > _n('closeSeaAttention') ||
      s.globalVars.containmentProgress > _n('closeSeaContainment') ||
      r.oversight > _n('closeSeaOversight');

  bool borderClosed(MatchState s, RegionState r) =>
      r.oversight > _n('closeBorderOversight') || s.globalVars.containmentProgress > _n('closeBorderContainment');

  /// A sea/air link works while the airport or the seaport at both ends is open; a land link while the border is.
  bool linkClosed(MatchState s, RegionState a, RegionState b, {required bool sea}) {
    if (sea) {
      bool dead(RegionState r) => airportClosed(s, r) && seaportClosed(s, r);
      return dead(a) || dead(b);
    }
    return borderClosed(s, a) || borderClosed(s, b);
  }

  /// calm / alert / closed: what the player sees on the region (colour and text).
  String status(MatchState s, RegionState r) {
    if ((airportClosed(s, r) && seaportClosed(s, r)) || borderClosed(s, r)) return 'closed';
    if (r.oversight >= _n('statusAlertOversight')) return 'alert';
    return 'calm';
  }
}
