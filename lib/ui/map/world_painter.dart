import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import 'world_geometry.dart';

/// Laid-out label cache shared by the painters of one map (TextPainter layout is the expensive part).
class WorldLabelCache {
  WorldLabelCache({this.fontFamily});

  /// Optional font family for labels (the PNG/golden renders load a system Arabic font under a test family).
  final String? fontFamily;
  final Map<String, TextPainter> _items = {};

  TextPainter label(String key, String text, TextDirection dir, {required Color color, required double size}) {
    final k = '$key|${dir.index}|${color.toARGB32()}|$size';
    return _items.putIfAbsent(k, () {
      return TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: fontFamily,
            color: color,
            fontSize: size,
            fontWeight: FontWeight.w700,
            height: 1.1,
            shadows: const [Shadow(color: Colors.black, blurRadius: 3), Shadow(color: Colors.black, blurRadius: 1)],
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: dir,
        maxLines: 2,
      )..layout(maxWidth: 104);
    });
  }
}

/// Layer 1: ocean, region polygons (state colours), borders, labels, outbreak dots and gauges.
/// Repaints only when [signature] changes (once per simulated day / selection), not every frame.
class WorldStaticPainter extends CustomPainter {
  WorldStaticPainter({
    required this.geometry,
    required this.regions,
    required this.selectedRegionId,
    required this.lang,
    required this.textDirection,
    required this.labels,
    this.zoomedIn = false,
  }) : signature = _signature(regions, selectedRegionId, lang, textDirection, zoomedIn);

  final WorldGeometry geometry;
  final List<RegionState> regions;
  final String? selectedRegionId;
  final String lang;
  final TextDirection textDirection;
  final WorldLabelCache labels;

  /// Zoomed in: full region names; zoomed out: the short names where a region has one (labels would collide).
  final bool zoomedIn;
  final int signature;

  static int _signature(List<RegionState> regions, String? selected, String lang, TextDirection dir, bool zoomedIn) {
    var h = Object.hash(selected, lang, dir, zoomedIn);
    for (final r in regions) {
      h = Object.hash(h, r.id, r.isRevealed, r.aiPresence.round(), r.oversight.round());
    }
    return h;
  }

  static const _land = [Color(0xFF1B2F4A), Color(0xFF203754), Color(0xFF182B45)];
  static const _dots = [
    Offset(-0.9, -0.3), Offset(0.8, 0.2), Offset(0.0, 0.6), Offset(-0.5, 0.5),
    Offset(0.5, -0.6), Offset(-1.0, 0.1), Offset(0.3, 0.9), Offset(0.0, -0.8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    // Ocean + graticule
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.sea);
    final grid = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.05)
      ..strokeWidth = 1.0;
    for (var lon = -180; lon <= 180; lon += 30) {
      final x = WorldGeometry.project(lon.toDouble(), 0).dx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (var lat = -30; lat <= 60; lat += 30) {
      final y = WorldGeometry.project(0, lat.toDouble()).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final byId = {for (final r in regions) r.id: r};
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeJoin = StrokeJoin.round
      ..color = const Color(0x66A5B8D8);

    var i = 0;
    for (final wr in geometry.regions.values) {
      final r = byId[wr.id];
      final base = _land[i++ % _land.length];
      Color fill;
      if (r == null || !r.isRevealed) {
        fill = Color.lerp(base, AppColors.sea, 0.45)!;
      } else {
        final presence = (r.aiPresence / 100.0).clamp(0.0, 1.0);
        final oversight = (r.oversight / 100.0).clamp(0.0, 1.0);
        fill = Color.lerp(Color.lerp(base, AppColors.presence, presence * 0.75)!, AppColors.oversight, oversight * 0.4)!;
      }
      canvas.drawPath(wr.path, Paint()..color = fill);
      canvas.drawPath(wr.path, border);
    }

    // Selected outline on top of the borders
    final sel = selectedRegionId == null ? null : geometry.regions[selectedRegionId];
    if (sel != null) {
      canvas.drawPath(
        sel.path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0
          ..strokeJoin = StrokeJoin.round
          ..color = AppColors.hexBorderSelected,
      );
    }

    // Outbreak dots, labels and gauges
    for (final wr in geometry.regions.values) {
      final r = byId[wr.id];
      final revealed = r?.isRevealed ?? false;
      final c = wr.centroid;

      if (revealed && r!.aiPresence > 0) {
        final n = ((r.aiPresence / 100.0) * _dots.length).clamp(1, _dots.length).round();
        for (var k = 0; k < n; k++) {
          final p = c + _dots[k] * 20.0 + const Offset(0, 26);
          canvas.drawCircle(p, 3.2, Paint()..color = AppColors.presence.withValues(alpha: 0.5));
          canvas.drawCircle(p, 1.6, Paint()..color = AppColors.presence);
        }
      }

      final tp = labels.label(
        '${wr.id}|$lang|${zoomedIn ? 'full' : 'short'}', // l10n-ok: label cache key, never shown
        zoomedIn ? wr.nameFor(lang) : wr.shortNameFor(lang),
        textDirection,
        color: revealed ? AppColors.text : AppColors.text.withValues(alpha: 0.55),
        size: 12.0,
      );
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));

      if (revealed) {
        const gw = 46.0;
        const gh = 3.5;
        final left = c.dx - gw / 2;
        final top = c.dy + tp.height / 2 + 3;
        final p = (r!.aiPresence / 100.0).clamp(0.0, 1.0);
        final o = (r.oversight / 100.0).clamp(0.0, 1.0);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top, gw, gh), const Radius.circular(1.5)), Paint()..color = AppColors.card);
        if (p > 0) {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top, gw * p, gh), const Radius.circular(1.5)), Paint()..color = AppColors.presence);
        }
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top + gh + 2, gw, gh), const Radius.circular(1.5)), Paint()..color = AppColors.card);
        if (o > 0) {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top + gh + 2, gw * o, gh), const Radius.circular(1.5)), Paint()..color = AppColors.oversight);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant WorldStaticPainter old) => old.signature != signature;
}

/// Layer 2 (animated): transmission routes with moving packets, sea/air routes highlighted, selection reticle, bubbles.
class WorldDynamicPainter extends CustomPainter {
  WorldDynamicPainter({
    required this.geometry,
    required this.regions,
    required this.bubbles,
    required this.selectedRegionId,
    required this.role,
    required Animation<double> animation,
  })  : _animation = animation,
        super(repaint: animation);

  final WorldGeometry geometry;
  final List<RegionState> regions;
  final List<Bubble> bubbles;
  final String? selectedRegionId;
  final String role;
  final Animation<double> _animation;

  @override
  void paint(Canvas canvas, Size size) {
    final t = _animation.value;
    final byId = {for (final r in regions) r.id: r};

    final land = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.linkStrokeWidth
      ..color = AppColors.primary.withValues(alpha: 0.18);
    final sea = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..color = AppColors.secondary.withValues(alpha: 0.85);

    for (final route in geometry.routes) {
      final a = byId[route.a];
      final corrupted = (a?.aiPresence ?? 0) > 15;
      final packet = corrupted ? AppColors.presence : AppColors.primary;
      for (final seg in route.segments) {
        final path = Path()..moveTo(seg.first.dx, seg.first.dy);
        for (final p in seg.skip(1)) {
          path.lineTo(p.dx, p.dy);
        }
        if (route.sea) {
          _dashed(canvas, path, sea, t);
        } else {
          canvas.drawPath(path, land);
        }
      }
      final seed = (route.a.hashCode ^ route.b.hashCode).abs();
      final prog = (t + (seed % 100) / 100.0) % 1.0;
      final pos = route.pointAt(prog);
      canvas.drawCircle(pos, route.sea ? 5.5 : 4.0, Paint()..color = packet.withValues(alpha: 0.35));
      canvas.drawCircle(pos, route.sea ? 3.0 : 2.0, Paint()..color = route.sea ? AppColors.secondary : packet);
    }

    final sel = selectedRegionId == null ? null : geometry.regions[selectedRegionId];
    if (sel != null) _reticle(canvas, sel.centroid);

    final pulse = math.sin(t * 2 * math.pi) * 3.0;
    for (final b in bubbles) {
      final wr = geometry.regions[b.regionId];
      if (wr == null) continue;
      final center = wr.centroid + const Offset(0, -22);
      final r = AppSizes.bubbleDiameter / 2.0 + pulse;
      canvas.drawCircle(center, r + 6, Paint()..color = AppColors.bubble.withValues(alpha: 0.25));
      canvas.drawCircle(center, r + 2, Paint()..color = AppColors.bubble.withValues(alpha: 0.5));
      canvas.drawCircle(center, r, Paint()..color = AppColors.bubble);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: '+${b.value}',
          style: const TextStyle(color: AppColors.sea, fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    }
  }

  /// Dashed stroke whose dashes crawl along the route (moving sea/air line).
  void _dashed(Canvas canvas, Path path, Paint paint, double t) {
    const dash = 9.0;
    const gap = 6.0;
    for (final m in path.computeMetrics()) {
      var d = -(t * (dash + gap) * 2) % (dash + gap);
      while (d < m.length) {
        final start = math.max(0.0, d);
        final end = math.min(m.length, d + dash);
        if (end > start) canvas.drawPath(m.extractPath(start, end), paint);
        d += dash + gap;
      }
    }
  }

  void _reticle(Canvas canvas, Offset c) {
    final paint = Paint()
      ..color = AppColors.hexBorderSelected
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    const d = 34.0;
    const s = 12.0;
    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-1.0, 1.0]) {
        final corner = c + Offset(sx * d, sy * d);
        canvas.drawLine(corner, corner + Offset(-sx * s, 0), paint);
        canvas.drawLine(corner, corner + Offset(0, -sy * s), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant WorldDynamicPainter old) => true;
}
