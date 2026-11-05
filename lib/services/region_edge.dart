import 'dart:math' as math;
import 'package:engine/engine.dart';

/// The four things a country is good or bad at for the AI player (docs/G11_SPEC.md 2, step 8: "its edge and its flaw in
/// one line").
enum EdgeMetric { infrastructure, connectivity, population, trust, quiet }

/// A country's best and worst metric, measured in standard deviations from the average country of the match.
class RegionEdge {
  const RegionEdge(this.pro, this.con, this.proScore);

  /// The metric it is best at / worst at.
  final EdgeMetric pro;
  final EdgeMetric con;

  /// How many standard deviations the pro metric lies above the average country. Under [neutralBelow] there is no real edge.
  final double proScore;

  static const double neutralBelow = 0.45;
  bool get isNeutral => proScore < neutralBelow;

  /// Computes the edge of [region] among [all] (oversight counts the other way round).
  static RegionEdge of(RegionState region, Iterable<RegionState> all) {
    final list = all.toList();
    double value(RegionState r, EdgeMetric m) => switch (m) {
          EdgeMetric.infrastructure => r.compute.toDouble(),
          EdgeMetric.connectivity => r.connectivity.toDouble(),
          EdgeMetric.population => r.pop.toDouble(),
          EdgeMetric.trust => r.trust,
          EdgeMetric.quiet => -r.oversight,
        };
    double z(EdgeMetric m) {
      final vs = [for (final r in list) value(r, m)];
      final mean = vs.fold(0.0, (a, b) => a + b) / vs.length;
      final sd = math.sqrt(vs.fold(0.0, (a, b) => a + (b - mean) * (b - mean)) / vs.length);
      return sd == 0 ? 0 : (value(region, m) - mean) / sd;
    }

    final scores = {for (final m in EdgeMetric.values) m: z(m)};
    final ordered = EdgeMetric.values.toList()..sort((a, b) => scores[b]!.compareTo(scores[a]!));
    return RegionEdge(ordered.first, ordered.last, scores[ordered.first]!);
  }
}
