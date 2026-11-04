import 'dart:math' as math;
import 'dart:ui';
import 'world_geometry.dart';

/// A land fibre link between two regions (straight line between their label anchors).
class WorldFibre {
  const WorldFibre(this.a, this.b, this.from, this.to);
  final String a;
  final String b;
  final Offset from;
  final Offset to;

  Offset pointAt(double p) => Offset.lerp(from, to, p)!;
}

/// A sea cable: an arc between two coastal landing points. A cable that crosses the date line is drawn as two pieces
/// (one leaves the west edge of the map, the other enters at the east edge) and the data pulses travel across both.
class WorldCable {
  WorldCable._(this.id, this.a, this.b, this.landA, this.landB, this.segments, this.path)
      : metrics = [for (final s in segments) s.computeMetrics().first],
        total = segments.fold(0.0, (n, s) => n + s.computeMetrics().first.length);

  final String id;
  final String a;
  final String b;
  final Offset landA;
  final Offset landB;

  /// The arc(s), in order from [landA] to [landB].
  final List<Path> segments;

  /// All pieces as one path (what is stroked).
  final Path path;
  final List<PathMetric> metrics;
  final double total;

  /// Point at progress [p] (0..1) from [landA] to [landB].
  Offset pointAt(double p) {
    var d = (p % 1.0) * total;
    for (final m in metrics) {
      if (d <= m.length) return m.getTangentForOffset(d)!.position;
      d -= m.length;
    }
    return landB;
  }

  static Path _arc(Offset a, Offset b, double bow) {
    final mid = Offset.lerp(a, b, 0.5)!;
    final d = b - a;
    final len = d.distance;
    // control point pushed to the north (screen up) so that the cables look like great-circle arcs
    final ctrl = len == 0 ? mid : mid + Offset(0, -len * bow);
    return Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo(ctrl.dx, ctrl.dy, b.dx, b.dy);
  }
}

/// The orbiting relay (G11 3.5): satellites on a sine ground track around the world, slow and never cut.
class WorldSatellites {
  const WorldSatellites({required this.count, required this.periodSec, required this.amplitudeDeg});
  final int count;
  final double periodSec;
  final double amplitudeDeg;

  /// Map position and heading-free ground track point of satellite [i] at [seconds].
  Offset positionAt(int i, double seconds, {double lead = 0.0}) {
    final frac = ((seconds / periodSec) + i / count + lead) % 1.0;
    final lon = -180.0 + 360.0 * frac;
    final lat = amplitudeDeg * math.sin(2 * math.pi * (frac + i / count));
    return WorldGeometry.project(lon, lat);
  }
}

/// Spread channels of data/network.json drawn on the map (fibre, cables, satellites). Built once per data object.
class WorldNetwork {
  WorldNetwork._(this.fibre, this.cables, this.satellites, this.fibreLines, this.cableLines, this.landings);

  final List<WorldFibre> fibre;
  final List<WorldCable> cables;
  final WorldSatellites satellites;

  /// All fibre lines and all cables as one path each (drawn in a single call), plus the landing points.
  final Path fibreLines;
  final Path cableLines;
  final List<Offset> landings;

  static final Expando<WorldNetwork> _cache = Expando<WorldNetwork>('WorldNetwork');

  factory WorldNetwork.fromJson(Map<String, dynamic> json, WorldGeometry geo) {
    final cached = _cache[json];
    if (cached != null) return cached;

    final fibre = <WorldFibre>[];
    final fibreLines = Path();
    for (final f in (json['fibre'] as List).cast<List>()) {
      final a = geo.regions[f[0] as String], b = geo.regions[f[1] as String];
      if (a == null || b == null) continue;
      fibre.add(WorldFibre(a.id, b.id, a.centroid, b.centroid));
      fibreLines
        ..moveTo(a.centroid.dx, a.centroid.dy)
        ..lineTo(b.centroid.dx, b.centroid.dy);
    }

    final w = WorldGeometry.size.width;
    final cables = <WorldCable>[];
    final cableLines = Path();
    final landings = <Offset>[];
    for (final c in (json['cables'] as List).cast<Map<String, dynamic>>()) {
      final la = (c['landA'] as List).cast<num>(), lb = (c['landB'] as List).cast<num>();
      final a = WorldGeometry.project(la[0].toDouble(), la[1].toDouble());
      final b = WorldGeometry.project(lb[0].toDouble(), lb[1].toDouble());
      // G11c: a cable never crosses land; `via` are sea waypoints (tool/geo/build_network.py) between the landing points
      final via = [
        for (final v in (c['via'] as List? ?? const []).cast<List>())
          WorldGeometry.project((v[0] as num).toDouble(), (v[1] as num).toDouble()),
      ];
      final stops = [a, ...via, b];
      final bow = via.isEmpty ? 0.14 : 0.02;
      final segs = <Path>[];
      for (var i = 0; i < stops.length - 1; i++) {
        final p = stops[i], q = stops[i + 1];
        if ((p.dx - q.dx).abs() > w / 2) {
          // across the date line: leave the map at the nearer edge, come in at the opposite edge
          final pIsWest = p.dx < q.dx;
          final dP = pIsWest ? p.dx : w - p.dx;
          final dQ = pIsWest ? w - q.dx : q.dx;
          final yEdge = p.dy + (q.dy - p.dy) * dP / (dP + dQ);
          segs
            ..add(WorldCable._arc(p, Offset(pIsWest ? 0 : w, yEdge), 0.02))
            ..add(WorldCable._arc(Offset(pIsWest ? w : 0, yEdge), q, 0.02));
        } else {
          segs.add(WorldCable._arc(p, q, bow));
        }
      }
      final all = Path();
      for (final s in segs) {
        all.addPath(s, Offset.zero);
      }
      cableLines.addPath(all, Offset.zero);
      landings
        ..add(a)
        ..add(b);
      cables.add(WorldCable._(c['id'] as String, c['a'] as String, c['b'] as String, a, b, segs, all));
    }

    final sat = (json['satellite'] as Map<String, dynamic>);
    final n = WorldNetwork._(
      fibre,
      cables,
      WorldSatellites(
        count: (sat['count'] as num).toInt(),
        periodSec: (sat['periodSec'] as num).toDouble(),
        amplitudeDeg: (sat['amplitudeDeg'] as num).toDouble(),
      ),
      fibreLines,
      cableLines,
      landings,
    );
    _cache[json] = n;
    return n;
  }
}
