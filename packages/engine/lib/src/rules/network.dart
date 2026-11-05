import '../model/match_state.dart';
import '../model/region_state.dart';
import 'ai_types.dart';

/// The three spread channels of data/network.json (docs/G11_SPEC.md 3.5) as the engine uses them in free play:
/// land fibre between neighbours, sea cables between landing regions, and the slow satellite channel to every region.
/// The rescuer can cut fibre and cables and jam satellites per region (MatchState.isolations).
class NetworkChannels {
  NetworkChannels({
    required this.fibre,
    required this.cables,
    required this.fibreSpeed,
    required this.cableSpeed,
    required this.satelliteSpeed,
    required this.jamFactor,
    required this.crossThreshold,
    required this.fibreDays,
    required this.cableDays,
    required this.warnFrom,
  });

  /// Pairs of region ids joined by land fibre / by a sea cable.
  final List<(String, String)> fibre;
  final List<(String, String)> cables;
  final double fibreSpeed;
  final double cableSpeed;
  final double satelliteSpeed;

  /// How much of the satellite channel a jamming removes (0.7 = 70%); the network AI type takes only part of it.
  final double jamFactor;

  /// G11o: the AI crosses a link only from a source whose presence has been at or above [crossThreshold] for [fibreDays] days in a
  /// row (land fibre) or [cableDays] (sea cables); a country at [warnFrom] or more is announced (to the rescuer that knows it).
  final double crossThreshold;
  final int fibreDays;
  final int cableDays;
  final double warnFrom;

  /// Channel ids used by [MatchState.isolations].
  static const String chFibre = 'fibre';
  static const String chCable = 'cable';
  static const String chSat = 'sat';
  static const List<String> channels = [chFibre, chCable, chSat];

  factory NetworkChannels.fromData(Map<String, dynamic> network) {
    final ch = network['channels'] as Map<String, dynamic>;
    return NetworkChannels(
      fibre: [for (final f in (network['fibre'] as List).cast<List>()) (f[0] as String, f[1] as String)],
      cables: [for (final c in (network['cables'] as List).cast<Map<String, dynamic>>()) (c['a'] as String, c['b'] as String)],
      fibreSpeed: ((ch['fibre'] as Map)['speed'] as num).toDouble(),
      cableSpeed: ((ch['cable'] as Map)['speed'] as num).toDouble(),
      satelliteSpeed: ((ch['satellite'] as Map)['speed'] as num).toDouble(),
      jamFactor: ((ch['satellite'] as Map)['jamFactor'] as num).toDouble(),
      crossThreshold: ((network['crossing'] as Map)['threshold'] as num).toDouble(),
      fibreDays: ((network['crossing'] as Map)['fibreDays'] as num).toInt(),
      cableDays: ((network['crossing'] as Map)['cableDays'] as num).toInt(),
      warnFrom: ((network['crossing'] as Map)['warnFrom'] as num).toDouble(),
    );
  }

  late final Map<String, List<String>> _fibreOf = _index(fibre);
  late final Map<String, List<String>> _cableOf = _index(cables);

  static Map<String, List<String>> _index(List<(String, String)> pairs) {
    final m = <String, List<String>>{};
    for (final (a, b) in pairs) {
      m.putIfAbsent(a, () => []).add(b);
      m.putIfAbsent(b, () => []).add(a);
    }
    return m;
  }

  /// Rescuer's isolation delay in days (rescuerRules.isolationDelayDays): switched on the day d, it carries nothing from day d + 1 + delay.
  int isolationDelay = 1;

  /// Is [channel] of [regionId] cut today? A cut works only after its delay (G11o); one that was only just switched on still carries.
  bool _cut(MatchState s, String regionId, String channel) {
    if (!(s.isolations[regionId]?.contains(channel) ?? false)) return false;
    final since = s.isolationSince[regionId]?[channel];
    return since == null || s.day - since > isolationDelay;
  }

  /// Days in a row a region has held the crossing threshold (the source of a link).
  bool _open(MatchState s, String sourceId, int days) => (s.sourceAge[sourceId] ?? 0) >= days;

  /// Called once a day after the spread: counts the days each region keeps its presence at or above the crossing threshold.
  void ageSources(MatchState s) {
    for (final r in s.regions.values) {
      if (r.aiPresence >= crossThreshold) {
        s.sourceAge[r.id] = (s.sourceAge[r.id] ?? 0) + 1;
      } else {
        s.sourceAge.remove(r.id);
      }
    }
  }

  /// Presence flowing into [r] today, in "presence share" units (the same scale as the hex-graph inflow of
  /// SpreadSimulator): sum over fibre neighbours, cable partners and the satellite channel. A cut channel of either end
  /// carries nothing; a jammed region receives the satellite channel at a fraction of its speed.
  double inflowInto(RegionState r, MatchState state, AiTypeRules type, Map<String, double> linkMult) {
    var sum = 0.0;
    final regions = state.regions;
    final mine = linkMult[r.id] ?? 1.0;

    for (final j in _fibreOf[r.id] ?? const <String>[]) {
      if (_cut(state, r.id, chFibre) || _cut(state, j, chFibre) || !_open(state, j, fibreDays)) continue;
      final n = regions[j]!;
      sum += fibreSpeed * type.linkMult(sea: false) * ((r.connectivity + n.connectivity) / 200.0) * mine * (linkMult[j] ?? 1.0) * (n.aiPresence / 100.0);
    }
    for (final j in _cableOf[r.id] ?? const <String>[]) {
      if (_cut(state, r.id, chCable) || _cut(state, j, chCable) || !_open(state, j, cableDays)) continue;
      final n = regions[j]!;
      sum += cableSpeed * type.linkMult(sea: true) * ((r.connectivity + n.connectivity) / 200.0) * mine * (linkMult[j] ?? 1.0) * (n.aiPresence / 100.0);
    }
    // the satellite reaches every region from the world's average presence; jamming slows it, it never stops it
    var mean = 0.0;
    for (final x in regions.values) {
      mean += x.aiPresence;
    }
    mean = regions.isEmpty ? 0.0 : mean / regions.length / 100.0;
    final jam = _cut(state, r.id, chSat) ? (1.0 - jamFactor * type.satelliteJamFactor) : 1.0;
    sum += satelliteSpeed * (r.connectivity / 100.0) * jam * mine * mean;
    return sum;
  }
}
