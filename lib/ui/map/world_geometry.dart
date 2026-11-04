import 'dart:math' as math;
import 'dart:ui';

/// Level of detail of the region outlines (G10e): [coarse] while the map is zoomed out or being moved,
/// [fine] when the player has zoomed in and stopped.
enum MapDetail { coarse, fine }

/// One region of the real-world map (A14): a simplified Natural Earth polygon set, its label anchor and names.
/// Both outlines are built once at load time; painting only ever draws the cached [Path] objects.
class WorldRegion {
  WorldRegion({
    required this.id,
    required this.path,
    required this.coarsePath,
    required this.fineVertices,
    required this.coarseVertices,
    required this.centroid,
    required this.names,
    this.shortNames = const {},
    this.hideLabelFar = false,
  });

  final String id;

  /// Full-detail outline (also used for hit testing).
  final Path path;

  /// Douglas-Peucker simplified outline: indistinguishable at the fitted zoom, a fraction of the vertices.
  final Path coarsePath;
  final int fineVertices;
  final int coarseVertices;

  Path pathFor(MapDetail detail) => detail == MapDetail.fine ? path : coarsePath;
  final Offset centroid;
  final Map<String, String> names; // {ar, tr, en}

  /// Optional short names ({ar, tr, en}) shown while the map is zoomed out, where neighbouring labels would collide.
  final Map<String, String> shortNames;

  /// The label is left out while the map is zoomed out (G11c: it only collides with its neighbours there).
  final bool hideLabelFar;

  String nameFor(String lang) => names[lang] ?? names['en'] ?? id;

  String shortNameFor(String lang) => shortNames[lang] ?? shortNames['en'] ?? nameFor(lang);
}

/// A route between two region anchors. `sea` routes are drawn highlighted (sea/air links, D70).
class WorldRoute {
  WorldRoute._(this.a, this.b, this.sea, this.segments, this.length) {
    path = Path()..moveTo(segments.first.first.dx, segments.first.first.dy);
    for (final p in segments.first.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    if (sea) dashPhases = _buildDashPhases(path);
  }

  /// The route as one cached path (land routes are stroked with it every frame).
  late final Path path;

  /// Sea/air routes: [dashPhaseCount] pre-built dashed paths, each shifted a little along the route. The animated
  /// layer only picks one by time, so no path metrics or `extractPath` run while the map is drawn.
  List<Path> dashPhases = const [];
  static const int dashPhaseCount = 10;
  static const double _dash = 9.0;
  static const double _gap = 6.0;

  static List<Path> _buildDashPhases(Path route) {
    final metrics = route.computeMetrics().toList();
    return [
      for (var k = 0; k < dashPhaseCount; k++)
        () {
          final out = Path();
          final shift = (k / dashPhaseCount) * (_dash + _gap);
          for (final m in metrics) {
            var d = -shift;
            while (d < m.length) {
              final start = math.max(0.0, d);
              final end = math.min(m.length, d + _dash);
              if (end > start) out.addPath(m.extractPath(start, end), Offset.zero);
              d += _dash + _gap;
            }
          }
          return out;
        }(),
    ];
  }

  final String a;
  final String b;
  final bool sea;
  final List<List<Offset>> segments; // 1 polyline, or 2 when the route wraps the date line
  final double length;

  factory WorldRoute.between(String a, String b, Offset pa, Offset pb, bool sea, double mapWidth) {
    // One arc that stays inside the map (never cut at the date-line edge): the control point bulges upwards and is
    // kept below the top edge.
    final mid = Offset.lerp(pa, pb, 0.5)!;
    final d = pb - pa;
    final len = d.distance;
    final normal = len == 0 ? Offset.zero : Offset(-d.dy, d.dx) / len;
    final bulge = (normal.dy > 0 ? -normal : normal) * math.min(len * 0.16, 110.0);
    var control = mid + bulge;
    control = Offset(control.dx.clamp(0.0, mapWidth), math.max(control.dy, 24.0));
    final pts = <Offset>[];
    for (var i = 0; i <= 28; i++) {
      final t = i / 28;
      final u = 1 - t;
      pts.add(pa * (u * u) + control * (2 * u * t) + pb * (t * t));
    }
    final segments = <List<Offset>>[pts];
    var total = 0.0;
    for (final s in segments) {
      for (var i = 1; i < s.length; i++) {
        total += (s[i] - s[i - 1]).distance;
      }
    }
    return WorldRoute._(a, b, sea, segments, total);
  }

  /// Point at fraction [t] (0..1) of the route's total length.
  Offset pointAt(double t) {
    var remaining = (t % 1.0) * length;
    for (final s in segments) {
      for (var i = 1; i < s.length; i++) {
        final seg = (s[i] - s[i - 1]).distance;
        if (remaining <= seg || (identical(s, segments.last) && i == s.length - 1)) {
          return Offset.lerp(s[i - 1], s[i], seg == 0 ? 0 : (remaining / seg).clamp(0.0, 1.0))!;
        }
        remaining -= seg;
      }
    }
    return segments.last.last;
  }
}

/// Geometry of data/regions.json, built once per data object.
class WorldGeometry {
  WorldGeometry._(this.regions, this.routes);

  static const double scale = 5.0; // logical px per degree
  static const double latTop = 84.0;
  static const double latBottom = -57.0;
  static const Size size = Size(360.0 * scale, (latTop - latBottom) * scale);

  static Offset project(double lon, double lat) => Offset((lon + 180.0) * scale, (latTop - lat) * scale);

  /// Douglas-Peucker tolerance of the coarse outlines, in map px (5 px = 1 degree): half a degree, i.e. about one
  /// screen pixel at the fitted zoom of a phone.
  static const double coarseTolerance = 2.5;

  final Map<String, WorldRegion> regions;
  final List<WorldRoute> routes;

  /// Total vertices of the fine / coarse outlines (reported in docs/PERF.md).
  int get fineVertexCount => regions.values.fold(0, (n, r) => n + r.fineVertices);
  int get coarseVertexCount => regions.values.fold(0, (n, r) => n + r.coarseVertices);

  /// Douglas-Peucker simplification of a closed ring (iterative; never returns fewer than 3 points).
  static List<Offset> simplify(List<Offset> pts, double tolerance) {
    if (pts.length <= 4) return pts;
    final keep = List<bool>.filled(pts.length, false);
    keep[0] = true;
    keep[pts.length - 1] = true;
    final stack = <(int, int)>[(0, pts.length - 1)];
    while (stack.isNotEmpty) {
      final (a, b) = stack.removeLast();
      var maxD = 0.0;
      var idx = -1;
      for (var i = a + 1; i < b; i++) {
        final d = _distToSegment(pts[i], pts[a], pts[b]);
        if (d > maxD) {
          maxD = d;
          idx = i;
        }
      }
      if (idx != -1 && maxD > tolerance) {
        keep[idx] = true;
        stack.add((a, idx));
        stack.add((idx, b));
      }
    }
    final out = [for (var i = 0; i < pts.length; i++) if (keep[i]) pts[i]];
    return out.length >= 3 ? out : pts;
  }

  static double _distToSegment(Offset p, Offset a, Offset b) {
    final ab = b - a;
    final len2 = ab.dx * ab.dx + ab.dy * ab.dy;
    if (len2 == 0) return (p - a).distance;
    final t = (((p.dx - a.dx) * ab.dx + (p.dy - a.dy) * ab.dy) / len2).clamp(0.0, 1.0);
    return (p - Offset(a.dx + ab.dx * t, a.dy + ab.dy * t)).distance;
  }

  static final Expando<WorldGeometry> _cache = Expando<WorldGeometry>('WorldGeometry');

  factory WorldGeometry.fromJson(Map<String, dynamic> json) {
    final cached = _cache[json];
    if (cached != null) return cached;

    final regions = <String, WorldRegion>{};
    for (final r in (json['regions'] as List).cast<Map<String, dynamic>>()) {
      final path = Path();
      final coarsePath = Path();
      var fineVertices = 0;
      var coarseVertices = 0;
      for (final ring in (r['polygon'] as List)) {
        final pts = (ring as List).map((p) => project((p[0] as num).toDouble(), (p[1] as num).toDouble())).toList();
        path.addPolygon(pts, true);
        final simple = simplify(pts, coarseTolerance);
        coarsePath.addPolygon(simple, true);
        fineVertices += pts.length;
        coarseVertices += simple.length;
      }
      final c = r['centroid'] as List;
      final names = <String, String>{
        for (final e in (r['name'] as Map).entries) e.key as String: e.value as String,
      };
      final shortNames = <String, String>{
        if (r['shortName'] is Map)
          for (final e in (r['shortName'] as Map).entries) e.key as String: e.value as String,
      };
      regions[r['id'] as String] = WorldRegion(
        id: r['id'] as String,
        path: path,
        coarsePath: coarsePath,
        fineVertices: fineVertices,
        coarseVertices: coarseVertices,
        centroid: project((c[0] as num).toDouble(), (c[1] as num).toDouble()),
        names: names,
        shortNames: shortNames,
        hideLabelFar: r['hideLabelFar'] == true,
      );
    }

    final routes = <WorldRoute>[];
    final seen = <String>{};
    void add(String a, String b, bool sea) {
      final key = a.compareTo(b) < 0 ? '$a|$b' : '$b|$a';
      final ra = regions[a];
      final rb = regions[b];
      if (ra == null || rb == null) return;
      if (!seen.add(key)) {
        if (sea) {
          final i = routes.indexWhere((x) => (x.a == a && x.b == b) || (x.a == b && x.b == a));
          if (i >= 0 && !routes[i].sea) routes[i] = WorldRoute.between(a, b, ra.centroid, rb.centroid, true, size.width);
        }
        return;
      }
      routes.add(WorldRoute.between(a, b, ra.centroid, rb.centroid, sea, size.width));
    }

    for (final l in (json['links'] as List).cast<Map<String, dynamic>>()) {
      add(l['a'] as String, l['b'] as String, l['sea'] == true);
    }
    for (final s in ((json['seaRoutes'] as List?) ?? const []).cast<Map<String, dynamic>>()) {
      add(s['a'] as String, s['b'] as String, true);
    }

    final g = WorldGeometry._(regions, routes);
    _cache[json] = g;
    return g;
  }

  /// Region under [p] (map coordinates); falls back to the nearest label anchor within [slop] px so
  /// small islands stay tappable.
  String? hitTest(Offset p, {double slop = 26.0}) {
    for (final r in regions.values) {
      if (r.path.contains(p)) return r.id;
    }
    String? best;
    var bestD = slop;
    for (final r in regions.values) {
      final d = (r.centroid - p).distance;
      if (d < bestD) {
        bestD = d;
        best = r.id;
      }
    }
    return best;
  }
}
