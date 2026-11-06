import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/points_scale.dart';
import '../../core/theme.dart';
import 'world_geometry.dart';
import 'world_network.dart';
import '../../core/svg_icon.dart';

/// A ring on the map for a recent event (an adversary move, a first breach, the player's own action). [age] is in
/// simulated days (0 = today); the ring fades as it grows older.
class MapRing {
  const MapRing(this.regionId, this.kind, this.age);
  final String regionId;

  /// campaign / spread / breach / action
  final String kind;
  final int age;
}

/// One label rendered to a bitmap, with its logical size (shadow padding included).
class BakedLabel {
  const BakedLabel(this.image, this.size, this.pixelWidth, this.pixelHeight);
  final ui.Image image;
  final Size size;
  final int pixelWidth;
  final int pixelHeight;
}

/// Laid-out label cache shared by the painters of one map (TextPainter layout is the expensive part).
class WorldLabelCache {
  WorldLabelCache({this.fontFamily});

  /// Phone probe switch (tool/perf_phone.ps1): false draws the labels without their blurred shadows. Always true in the game.
  static bool shadows = true;

  /// Optional font family for labels (the PNG/golden renders load a system Arabic font under a test family).
  final String? fontFamily;
  final Map<String, TextPainter> _items = {};
  final Map<String, BakedLabel?> _baked = {};

  /// Pixel ratios of the baked label bitmaps: zoomed out (short names) and zoomed in (full names, drawn larger).
  static const double bakeRatioFar = 3.0;
  static const double bakeRatioNear = 6.0;

  /// A region label as a ready bitmap (G10e). Text with blurred shadows is far too expensive to rasterize on every
  /// frame of a pinch (measured 36 ms/frame on the phone, Impeller/OpenGLES); a bitmap costs one textured quad.
  /// Null when bitmaps cannot be created (the caller then draws the text).
  BakedLabel? baked(String key, String text, TextDirection dir,
      {required double size, required double ratio, bool create = true}) {
    final k = '$key|${dir.index}|$size|$ratio';
    // painting must not create 42 bitmaps in one frame (a 200 ms hitch measured on the phone): with create=false it
    // only uses what the prebake has made so far and draws the plain text for the rest
    if (!create && !_baked.containsKey(k)) return null;
    return _baked.putIfAbsent(k, () {
      try {
        final tp = label(key, text, dir, color: AppColors.text, size: size);
        const pad = 6.0; // room for the shadow
        final w = tp.width + pad * 2;
        final h = tp.height + pad * 2;
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder)..scale(ratio);
        tp.paint(canvas, const Offset(pad, pad));
        final picture = recorder.endRecording();
        final image = picture.toImageSync((w * ratio).ceil(), (h * ratio).ceil());
        picture.dispose();
        return BakedLabel(image, Size(w, h), (w * ratio).ceil(), (h * ratio).ceil());
      } catch (_) {
        return null;
      }
    });
  }

  /// Bakes the labels of both zoom modes ahead of time, [perFrame] at a time, so that crossing the zoom threshold in the
  /// middle of a pinch does not create 42 bitmaps in one frame. [done] runs when everything is baked.
  void prebake(WorldGeometry geometry, String lang, TextDirection dir,
      {int perFrame = 6, VoidCallback? progress, VoidCallback? done}) {
    final jobs = <(String, String, double)>[
      for (final wr in geometry.regions.values) ...[
        ('${wr.id}|$lang|short', wr.shortNameFor(lang), bakeRatioFar), // l10n-ok: cache key
        ('${wr.id}|$lang|full', wr.nameFor(lang), bakeRatioNear), // l10n-ok: cache key
      ],
    ];
    var next = 0;
    void step() {
      final end = math.min(next + perFrame, jobs.length);
      for (; next < end; next++) {
        final j = jobs[next];
        baked(j.$1, j.$2, dir, size: 12.0, ratio: j.$3);
      }
      version++;
      progress?.call();
      if (next < jobs.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) => step());
        WidgetsBinding.instance.scheduleFrame();
      } else {
        done?.call();
      }
    }

    WidgetsBinding.instance.addPostFrameCallback((_) => step());
  }

  /// Bumped every time the prebake has made more bitmaps: the marker painter repaints to use them.
  int version = 0;

  /// Forgets the bitmaps of the other zoom mode (their memory is released by the garbage collector; a frame that is
  /// still being rasterized may hold them).
  /// While a prebake is running both modes are kept; afterwards only the active one.
  bool keepBoth = false;
  void keepOnly(double ratio) {
    if (keepBoth) return;
    _baked.removeWhere((k, v) => !k.endsWith('|$ratio'));
  }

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
            shadows: shadows ? const [Shadow(color: Colors.black, blurRadius: 3), Shadow(color: Colors.black, blurRadius: 1)] : null,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: dir,
        maxLines: 2,
      )..layout(maxWidth: 104);
    });
  }
}

int _stateSignature(List<RegionState> regions, String? selected) {
  var h = Object.hash(selected, regions.length);
  for (final r in regions) {
    h = Object.hash(h, r.id, r.isRevealed, r.aiPresence.round(), r.oversight.round());
  }
  return h;
}

/// Paint objects shared by every frame (nothing is allocated while painting).
class _Brushes {
  static final ocean = Paint()..color = AppColors.sea;
  static final grid = Paint()
    ..color = AppColors.primary.withValues(alpha: 0.05)
    ..strokeWidth = 1.0;
  static final border = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.1
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0x66A5B8D8);
  // over the Earth picture the borders are faint (G11b): the colour of the land does the talking
  static final faintBorder = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 0.9
    ..strokeJoin = StrokeJoin.round
    ..color = const Color(0x3DDCE8FF);
  static final selected = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0
    ..strokeJoin = StrokeJoin.round
    ..color = AppColors.hexBorderSelected;
  static final fill = Paint();
  static final alertBorder = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0
    ..strokeJoin = StrokeJoin.round
    ..color = AppColors.warning;
  static final closedBorder = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.6
    ..strokeJoin = StrokeJoin.round
    ..color = AppColors.presence;
  static final ring = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3.0;
  static final breachFill = Paint()..color = AppColors.presence;
  static final labelBitmap = Paint()..filterQuality = FilterQuality.medium;
  static final presenceHalo = Paint()..color = AppColors.presence.withValues(alpha: 0.5);
  static final presenceDot = Paint()..color = AppColors.presence;
  static final gaugeBg = Paint()..color = AppColors.card;
  static final gaugePresence = Paint()..color = AppColors.presence;
  static final gaugeOversight = Paint()..color = AppColors.oversight;

  static final landRoute = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = AppSizes.linkStrokeWidth
    ..color = AppColors.primary.withValues(alpha: 0.18);
  static final seaRoute = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0
    ..strokeCap = StrokeCap.round
    ..color = AppColors.secondary.withValues(alpha: 0.85);
  static final packetHalo = Paint();
  static final packetCore = Paint();
  static final bubbleHalo = Paint()..color = AppColors.bubble.withValues(alpha: 0.25);
  static final bubbleRing = Paint()..color = AppColors.bubble.withValues(alpha: 0.5);
  static final bubbleFill = Paint()..color = AppColors.bubble;
  static final bubbleStroke = Paint()
    ..color = Colors.white
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
  static final worldImagePaint = Paint()..filterQuality = FilterQuality.medium;
  static final imageShade = Paint()..color = const Color(0x59070E1A);
  static final hiddenShade = Paint();
  static final tint = Paint();
  static final fibreLine = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0
    ..color = AppColors.primary.withValues(alpha: 0.22);
  static final cableGlow = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4.0
    ..strokeCap = StrokeCap.round
    ..color = AppColors.secondary.withValues(alpha: 0.12);
  static final cableLine = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..strokeCap = StrokeCap.round
    ..color = AppColors.secondary.withValues(alpha: 0.75);
  static final cableHot = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.8
    ..strokeCap = StrokeCap.round
    ..color = AppColors.presence.withValues(alpha: 0.95);
  static final landing = Paint()..color = const Color(0xFFEAF2FF);
  static final satTrail = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.4
    ..strokeCap = StrokeCap.round;
  static final satBeam = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.0;
  static final satBody = Paint()..color = const Color(0xFFEAF2FF);
  static final pin = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6
    ..color = AppColors.bubble;
  static final pinDot = Paint()..color = AppColors.bubble;
  static final reticle = Paint()
    ..color = AppColors.hexBorderSelected
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.0;
}

const _land = [Color(0xFF1B2F4A), Color(0xFF203754), Color(0xFF182B45)];
const _dots = [
  Offset(-0.9, -0.3), Offset(0.8, 0.2), Offset(0.0, 0.6), Offset(-0.5, 0.5),
  Offset(0.5, -0.6), Offset(-1.0, 0.1), Offset(0.3, 0.9), Offset(0.0, -0.8),
];

/// Ocean, graticule, region fills (state colours), borders and the selection outline. With [worldImage] (G11b) the
/// Earth picture is the ground: hidden regions are darkened, revealed ones take a gradual tint (AI presence towards
/// violet-red, oversight towards blue) and the borders are faint.
void paintWorldTerrain(
  Canvas canvas,
  Size size, {
  required WorldGeometry geometry,
  required List<RegionState> regions,
  required String? selectedRegionId,
  required MapDetail detail,
  Map<String, int> statuses = const {},
  ui.Image? worldImage,
  bool drawBase = true,
}) {
  final withImage = worldImage != null;
  if (withImage) {
    // drawBase false: the picture and its shade live in their own never-repainted layer under this one (G11b perf)
    if (drawBase) {
      canvas.drawImageRect(
        worldImage,
        Rect.fromLTWH(0, 0, worldImage.width.toDouble(), worldImage.height.toDouble()),
        Offset.zero & size,
        _Brushes.worldImagePaint,
      );
      canvas.drawRect(Offset.zero & size, _Brushes.imageShade);
    }
  } else {
    canvas.drawRect(Offset.zero & size, _Brushes.ocean);
    for (var lon = -180; lon <= 180; lon += 30) {
      final x = WorldGeometry.project(lon.toDouble(), 0).dx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), _Brushes.grid);
    }
    for (var lat = -30; lat <= 60; lat += 30) {
      final y = WorldGeometry.project(0, lat.toDouble()).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), _Brushes.grid);
    }
  }

  final byId = {for (final r in regions) r.id: r};
  var i = 0;
  for (final wr in geometry.regions.values) {
    final r = byId[wr.id];
    final path = wr.pathFor(detail);
    if (withImage) {
      if (r == null || !r.isRevealed) {
        canvas.drawPath(path, _Brushes.hiddenShade..color = const Color(0xA3070E1A));
      } else {
        final presence = (r.aiPresence / 100.0).clamp(0.0, 1.0);
        final oversight = (r.oversight / 100.0).clamp(0.0, 1.0);
        if (oversight > 0) {
          canvas.drawPath(path, _Brushes.tint..color = AppColors.oversight.withValues(alpha: 0.05 + oversight * 0.22));
        }
        if (presence > 0) {
          canvas.drawPath(path, _Brushes.tint..color = AppColors.presence.withValues(alpha: 0.08 + presence * 0.52));
        }
      }
    } else {
      final base = _land[i++ % _land.length];
      Color fill;
      if (r == null || !r.isRevealed) {
        fill = Color.lerp(base, AppColors.sea, 0.45)!;
      } else {
        final presence = (r.aiPresence / 100.0).clamp(0.0, 1.0);
        final oversight = (r.oversight / 100.0).clamp(0.0, 1.0);
        fill = Color.lerp(Color.lerp(base, AppColors.presence, presence * 0.75)!, AppColors.oversight, oversight * 0.4)!;
      }
      canvas.drawPath(path, _Brushes.fill..color = fill);
    }
    // D75: the region's status is drawn on its outline: calm = normal, alert = amber, closed = red
    final status = statuses[wr.id] ?? 0;
    if (status > 2) {
      // G11j: a country with a cut channel takes the colour of its continent (the value is its ARGB)
      final tint = Color(status);
      canvas.drawPath(path, _Brushes.tint..color = tint.withValues(alpha: 0.42));
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = tint);
      continue;
    }
    canvas.drawPath(
      path,
      status == 2 ? _Brushes.closedBorder : (status == 1 ? _Brushes.alertBorder : (withImage ? _Brushes.faintBorder : _Brushes.border)),
    );
  }

  final sel = selectedRegionId == null ? null : geometry.regions[selectedRegionId];
  if (sel != null) canvas.drawPath(sel.pathFor(detail), _Brushes.selected);
}

/// G11c: the small bars of a country show only when it is revealed and either selected or carries the AI.
bool regionShowsBars(String id, RegionState? r, String? selectedRegionId) =>
    r != null && r.isRevealed && (id == selectedRegionId || r.aiPresence > 0);

/// G11c: a label that only collides with its neighbours is left out while the map is zoomed out.
bool regionLabelHidden(WorldRegion wr, bool zoomedIn) => !zoomedIn && wr.hideLabelFar;

/// Outbreak dots, labels and gauges of every region (they change with the simulation, not with the camera).
void paintWorldMarkers(
  Canvas canvas, {
  required WorldGeometry geometry,
  required List<RegionState> regions,
  required String lang,
  required TextDirection textDirection,
  required WorldLabelCache labels,
  required bool zoomedIn,
  bool withGauges = true,
  bool bakeOnDemand = true,
  String? selectedRegionId,
}) {
  final byId = {for (final r in regions) r.id: r};
  for (final wr in geometry.regions.values) {
    final r = byId[wr.id];
    final revealed = r?.isRevealed ?? false;
    final c = wr.centroid;
    // G11c: the small bars show only for the selected country and for countries where the AI is present
    final showBars = withGauges && regionShowsBars(wr.id, r, selectedRegionId);

    if (withGauges && revealed && r!.aiPresence > 0) {
      final n = ((r.aiPresence / 100.0) * _dots.length).clamp(1, _dots.length).round();
      for (var k = 0; k < n; k++) {
        final p = c + _dots[k] * 20.0 + const Offset(0, 26);
        canvas.drawCircle(p, 3.2, _Brushes.presenceHalo);
        canvas.drawCircle(p, 1.6, _Brushes.presenceDot);
      }
    }

    final key = '${wr.id}|$lang|${zoomedIn ? 'full' : 'short'}'; // l10n-ok: label cache key, never shown
    final text = zoomedIn ? wr.nameFor(lang) : wr.shortNameFor(lang);
    final baked = labels.baked(
      key,
      text,
      textDirection,
      size: 12.0,
      ratio: zoomedIn ? WorldLabelCache.bakeRatioNear : WorldLabelCache.bakeRatioFar,
      create: bakeOnDemand,
    );
    final tp = labels.label(key, text, textDirection, color: AppColors.text, size: 12.0);
    final hideLabel = regionLabelHidden(wr, zoomedIn);
    if (hideLabel) {
      // nothing to draw for the name
    } else if (baked != null) {
      final dst = Rect.fromCenter(center: c, width: baked.size.width, height: baked.size.height);
      _Brushes.labelBitmap.color = Color.fromARGB(revealed ? 255 : 140, 255, 255, 255);
      canvas.drawImageRect(
        baked.image,
        Rect.fromLTWH(0, 0, baked.pixelWidth.toDouble(), baked.pixelHeight.toDouble()),
        dst,
        _Brushes.labelBitmap,
      );
    } else {
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }

    if (showBars) {
      const gw = 46.0;
      const gh = 3.5;
      const radius = Radius.circular(1.5);
      final left = c.dx - gw / 2;
      final top = c.dy + tp.height / 2 + 3;
      final p = (r!.aiPresence / 100.0).clamp(0.0, 1.0);
      final o = (r.oversight / 100.0).clamp(0.0, 1.0);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top, gw, gh), radius), _Brushes.gaugeBg);
      if (p > 0) {
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top, gw * p, gh), radius), _Brushes.gaugePresence);
      }
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(left, top + gh + 2, gw, gh), radius), _Brushes.gaugeBg);
      if (o > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(left, top + gh + 2, gw * o, gh), radius),
          _Brushes.gaugeOversight,
        );
      }
    }
  }
}

/// Layer 1a: the terrain. Repaints only when the simulation state or the level of detail changes. While the map is
/// being moved the widget swaps it for a cached bitmap of the same terrain.
class WorldTerrainPainter extends CustomPainter {
  WorldTerrainPainter({
    required this.geometry,
    required this.regions,
    required this.selectedRegionId,
    required this.detail,
    this.statuses = const {},
    this.worldImage,
    this.drawBase = true,
  }) : signature = Object.hash(_stateSignature(regions, selectedRegionId), detail, Object.hashAll(statuses.values), worldImage != null, drawBase);

  final WorldGeometry geometry;
  final List<RegionState> regions;
  final String? selectedRegionId;
  final MapDetail detail;

  /// Region status index (0 calm, 1 alert, 2 closed) drawn on the outlines.
  final Map<String, int> statuses;

  /// The Earth picture under the regions (null: flat colours).
  final ui.Image? worldImage;

  /// False when the picture is drawn by a layer of its own below (the map widget).
  final bool drawBase;
  final int signature;

  @override
  void paint(Canvas canvas, Size size) => paintWorldTerrain(
        canvas,
        size,
        geometry: geometry,
        regions: regions,
        selectedRegionId: selectedRegionId,
        detail: detail,
        statuses: statuses,
        worldImage: worldImage,
        drawBase: drawBase,
      );

  @override
  bool shouldRepaint(covariant WorldTerrainPainter old) => old.signature != signature;
}

/// Layer 1b: dots, labels and gauges ([withGauges] false drops the small gauges and dots while the map moves).
class WorldMarkerPainter extends CustomPainter {
  WorldMarkerPainter({
    required this.geometry,
    required this.regions,
    required this.lang,
    required this.textDirection,
    required this.labels,
    required this.zoomedIn,
    this.withGauges = true,
    this.selectedRegionId,
  }) : signature = Object.hash(_stateSignature(regions, selectedRegionId), lang, textDirection, zoomedIn, withGauges, labels.version);

  final WorldGeometry geometry;
  final List<RegionState> regions;
  final String lang;
  final TextDirection textDirection;
  final WorldLabelCache labels;
  final bool zoomedIn;
  final bool withGauges;

  /// The selected region keeps its small bars even without AI presence.
  final String? selectedRegionId;
  final int signature;

  @override
  void paint(Canvas canvas, Size size) => paintWorldMarkers(
        canvas,
        geometry: geometry,
        regions: regions,
        lang: lang,
        textDirection: textDirection,
        labels: labels,
        zoomedIn: zoomedIn,
        withGauges: withGauges,
        bakeOnDemand: false,
        selectedRegionId: selectedRegionId,
      );

  @override
  bool shouldRepaint(covariant WorldMarkerPainter old) => old.signature != signature;
}

/// Terrain + markers in one painter (screenshots and benchmarks). Repaints only when [signature] changes
/// (once per simulated day / selection), not every frame.
class WorldStaticPainter extends CustomPainter {
  WorldStaticPainter({
    required this.geometry,
    required this.regions,
    required this.selectedRegionId,
    required this.lang,
    required this.textDirection,
    required this.labels,
    this.zoomedIn = false,
    this.detail,
  }) : signature = Object.hash(_stateSignature(regions, selectedRegionId), lang, textDirection, zoomedIn, detail);

  final WorldGeometry geometry;
  final List<RegionState> regions;
  final String? selectedRegionId;
  final String lang;
  final TextDirection textDirection;
  final WorldLabelCache labels;

  /// Zoomed in: full region names; zoomed out: the short names where a region has one (labels would collide).
  final bool zoomedIn;

  /// Outline detail; by default full detail when zoomed in and the coarse outlines otherwise.
  final MapDetail? detail;
  final int signature;

  @override
  void paint(Canvas canvas, Size size) {
    paintWorldTerrain(
      canvas,
      size,
      geometry: geometry,
      regions: regions,
      selectedRegionId: selectedRegionId,
      detail: detail ?? (zoomedIn ? MapDetail.fine : MapDetail.coarse),
    );
    paintWorldMarkers(
      canvas,
      geometry: geometry,
      regions: regions,
      lang: lang,
      textDirection: textDirection,
      labels: labels,
      zoomedIn: zoomedIn,
      selectedRegionId: selectedRegionId,
    );
  }

  @override
  bool shouldRepaint(covariant WorldStaticPainter old) => old.signature != signature;
}

/// Layer 2 (animated): transmission routes with moving packets, sea/air routes highlighted, selection reticle, bubbles.
/// Everything it draws comes from cached paths and shared paints (see [WorldRoute.dashPhases]).
class WorldDynamicPainter extends CustomPainter {
  WorldDynamicPainter({
    required this.geometry,
    required this.regions,
    required this.bubbles,
    this.bubbleScale = 1.0,
    required this.selectedRegionId,
    required this.role,
    required Animation<double> animation,
    this.rings = const [],
    this.network,
  })  : _animation = animation,
        super(repaint: animation);

  final WorldGeometry geometry;
  final List<RegionState> regions;
  final List<Bubble> bubbles;
  final double bubbleScale; // G12b
  final String? selectedRegionId;
  final String role;
  final List<MapRing> rings;
  final Animation<double> _animation;

  /// Spread channels (G11b): fibre, sea cables and satellites. Null draws the older route lines of data/regions.json.
  final WorldNetwork? network;
  static final Stopwatch _clock = Stopwatch()..start();

  static final Map<int, TextPainter> _bubbleText = {};

  static TextPainter _bubbleLabel(int value) => _bubbleText.putIfAbsent(
        value,
        () => TextPainter(
          text: TextSpan(
            text: '+$value',
            style: const TextStyle(color: AppColors.sea, fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
      );

  @override
  void paint(Canvas canvas, Size size) {
    final t = _animation.value;
    final byId = {for (final r in regions) r.id: r};

    final net = network;
    if (net != null) {
      _paintNetwork(canvas, net, byId, t);
    } else {
      for (final route in geometry.routes) {
        final a = byId[route.a];
        final corrupted = (a?.aiPresence ?? 0) > 15;
        final packet = corrupted ? AppColors.presence : AppColors.primary;
        if (route.sea) {
          // the pre-built dashed path of the current phase: the dashes crawl without any path work per frame
          final k = (((t * 2.0) % 1.0) * WorldRoute.dashPhaseCount).floor() % WorldRoute.dashPhaseCount;
          canvas.drawPath(route.dashPhases[k], _Brushes.seaRoute);
        } else {
          canvas.drawPath(route.path, _Brushes.landRoute);
        }
        final seed = (route.a.hashCode ^ route.b.hashCode).abs();
        final prog = (t + (seed % 100) / 100.0) % 1.0;
        final pos = route.pointAt(prog);
        canvas.drawCircle(pos, route.sea ? 5.5 : 4.0, _Brushes.packetHalo..color = packet.withValues(alpha: 0.35));
        canvas.drawCircle(pos, route.sea ? 3.0 : 2.0, _Brushes.packetCore..color = route.sea ? AppColors.secondary : packet);
      }
    }

    final sel = selectedRegionId == null ? null : geometry.regions[selectedRegionId];
    if (sel != null) _reticle(canvas, sel.centroid);

    // rings of recent events: they grow while they fade, and fade out over three days
    for (final ring in rings) {
      final wr = geometry.regions[ring.regionId];
      if (wr == null) continue;
      final color = switch (ring.kind) {
        'campaign' => AppColors.oversight, // l10n-ok: kind code, not text
        'spread' => AppColors.presence, // l10n-ok: kind code, not text
        'breach' => AppColors.bubble, // l10n-ok: kind code, not text
        'strike' => AppColors.presence, // l10n-ok: kind code, not text (G11m: a big strike of the adversary)
        _ => AppColors.primary,
      };
      final fade = (1.0 - ring.age / 3.0).clamp(0.0, 1.0);
      final grow = (t * 3.0) % 1.0;
      canvas.drawCircle(
        wr.centroid,
        16.0 + grow * 34.0,
        _Brushes.ring..color = color.withValues(alpha: fade * (1.0 - grow) * 0.9),
      );
    }

    final pulse = math.sin(t * 2 * math.pi) * 3.0 * bubbleScale * (bubbleScale > 1 ? 1.5 : 1.0);
    final scale = PointsScale.of(role);
    for (final b in bubbles) {
      final wr = geometry.regions[b.regionId];
      if (wr == null) continue;
      // G11b: the bubble is pinned on the centre of its (breached) region by a short stem
      final center = wr.centroid + const Offset(0, -22);
      canvas.drawLine(wr.centroid, center, _Brushes.pin);
      canvas.drawCircle(wr.centroid, 3.0, _Brushes.pinDot);
      final r = AppSizes.bubbleDiameter / 2.0 * bubbleScale + pulse;
      canvas.drawCircle(center, r + 6, _Brushes.bubbleHalo);
      canvas.drawCircle(center, r + 2, _Brushes.bubbleRing);
      canvas.drawCircle(center, r, b.isBreach ? _Brushes.breachFill : _Brushes.bubbleFill);
      canvas.drawCircle(center, r, _Brushes.bubbleStroke);
      final tp = _bubbleLabel((b.value * scale).round()); // G11h: read on the role's points scale
      if (bubbleScale > 1) {
        canvas.save();
        canvas.translate(center.dx, center.dy);
        canvas.scale(bubbleScale);
        tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
        canvas.restore();
      } else {
        tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  /// Fibre lines, sea cables with landing points, data pulses and the orbiting satellites. A channel whose end region
  /// carries the AI (presence over 15) pulses in the AI colour.
  void _paintNetwork(Canvas canvas, WorldNetwork net, Map<String, RegionState> byId, double t) {
    canvas.drawPath(net.fibreLines, _Brushes.fibreLine);
    canvas.drawPath(net.cableLines, _Brushes.cableGlow);
    canvas.drawPath(net.cableLines, _Brushes.cableLine);

    bool hot(String a, String b) => (byId[a]?.aiPresence ?? 0) > 15 || (byId[b]?.aiPresence ?? 0) > 15;

    for (final c in net.cables) {
      if (hot(c.a, c.b)) canvas.drawPath(c.path, _Brushes.cableHot);
    }
    for (final p in net.landings) {
      canvas.drawCircle(p, 2.4, _Brushes.landing);
    }

    for (final f in net.fibre) {
      final seed = (f.a.hashCode ^ f.b.hashCode).abs();
      final isHot = hot(f.a, f.b);
      final pos = f.pointAt((t + (seed % 100) / 100.0) % 1.0);
      final color = isHot ? AppColors.presence : AppColors.primary;
      canvas.drawCircle(pos, 3.6, _Brushes.packetHalo..color = color.withValues(alpha: 0.3));
      canvas.drawCircle(pos, 1.8, _Brushes.packetCore..color = color);
    }
    for (final c in net.cables) {
      final seed = c.id.hashCode.abs();
      final isHot = hot(c.a, c.b);
      final color = isHot ? AppColors.presence : AppColors.secondary;
      for (var k = 0; k < 2; k++) {
        final pos = c.pointAt((t * 1.3 + (seed % 100) / 100.0 + k * 0.5) % 1.0);
        canvas.drawCircle(pos, 5.0, _Brushes.packetHalo..color = color.withValues(alpha: 0.3));
        canvas.drawCircle(pos, 2.6, _Brushes.packetCore..color = isHot ? color : const Color(0xFFEAF2FF));
      }
    }

    final seconds = _clock.elapsedMilliseconds / 1000.0;
    final sat = net.satellites;
    final glyph = SvgIcons.cached('satellite');
    for (var i = 0; i < sat.count; i++) {
      final p = sat.positionAt(i, seconds);
      // fading trail behind the satellite
      var prev = p;
      for (var k = 1; k <= 10; k++) {
        final q = sat.positionAt(i, seconds, lead: -k * 0.004);
        if ((q.dx - prev.dx).abs() > 200) break; // wrapped around the date line
        canvas.drawLine(prev, q, _Brushes.satTrail..color = AppColors.primary.withValues(alpha: 0.5 * (1 - k / 11)));
        prev = q;
      }
      // beam down to the nearest region
      WorldRegion? nearest;
      var best = double.infinity;
      for (final wr in geometry.regions.values) {
        final d = (wr.centroid - p).distanceSquared;
        if (d < best) {
          best = d;
          nearest = wr;
        }
      }
      if (nearest != null) {
        final pulse = 0.25 + 0.2 * math.sin(seconds * 3 + i);
        canvas.drawLine(p, nearest.centroid, _Brushes.satBeam..color = AppColors.primary.withValues(alpha: pulse));
      }
      if (glyph != null) {
        canvas.save();
        canvas.translate(p.dx - 9, p.dy - 9);
        canvas.scale(18.0);
        canvas.drawPath(glyph, _Brushes.satBody);
        canvas.restore();
      } else {
        canvas.drawCircle(p, 4.0, _Brushes.satBody);
      }
    }
  }

  void _reticle(Canvas canvas, Offset c) {
    const d = 34.0;
    const s = 12.0;
    for (final sx in [-1.0, 1.0]) {
      for (final sy in [-1.0, 1.0]) {
        final corner = c + Offset(sx * d, sy * d);
        canvas.drawLine(corner, corner + Offset(-sx * s, 0), _Brushes.reticle);
        canvas.drawLine(corner, corner + Offset(0, -sy * s), _Brushes.reticle);
      }
    }
  }

  @override
  bool shouldRepaint(covariant WorldDynamicPainter old) => true;
}
