import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import 'world_geometry.dart';
import 'world_image.dart';
import 'world_network.dart';
import 'world_painter.dart';

/// Pan/zoom world map (A14): real-world region polygons, animated routes, tappable regions and bubbles.
///
/// Performance (G10e): outlines are cached `Path`s in two levels of detail; terrain, markers and the animated routes
/// are separate repaint boundaries; while the player moves or zooms the map the terrain is replaced by a cached bitmap
/// of itself, the small gauges are dropped and the ambient animation is paused, so a camera frame costs one
/// textured quad plus the labels. Full detail returns as soon as the gesture ends.
class WorldMapWidget extends StatefulWidget {
  const WorldMapWidget({
    super.key,
    required this.regions,
    required this.worldData,
    required this.role,
    required this.bubbles,
    this.bubbleScale = 1.0,
    this.selectedRegionId,
    this.onRegionSelected,
    this.onBubbleTapped,
    this.labelFontFamily,
    this.statuses = const {},
    this.rings = const [],
    this.focusRegionId,
    this.focusRegionIds = const [],
    this.focusToken = 0,
    this.networkData,
  });

  /// Brief zoom on a region (the start of the match): when [focusToken] changes the view zooms on [focusRegionId], holds
  /// a moment and returns to the whole world. A touch on the map cancels it.
  final String? focusRegionId;

  /// Several countries to bring into view together (an intelligence report); empty = only [focusRegionId].
  final List<String> focusRegionIds;
  final int focusToken;

  /// Decoded data/network.json (fibre, cables, satellites, G11b); null draws the older route lines.
  final Map<String, dynamic>? networkData;

  final List<RegionState> regions;

  /// Region status index (0 calm, 1 alert, 2 closed), drawn on the outlines.
  final Map<String, int> statuses;

  /// Recent events drawn as rings.
  final List<MapRing> rings;

  /// Decoded data/regions.json (polygons, centroids, links, seaRoutes).
  final Map<String, dynamic> worldData;
  final String role;
  final List<Bubble> bubbles;

  /// G12b: the bubbles are drawn (and take taps) this many times bigger, pulsing wider: 2 in a lesson, where the first bubble must be found.
  final double bubbleScale;
  final String? selectedRegionId;
  final ValueChanged<RegionState>? onRegionSelected;
  final ValueChanged<Bubble>? onBubbleTapped;

  /// Test-only default label font (screenshots load a system font under a test family).
  static String? defaultLabelFontFamily;

  /// Font family for region labels; null uses the ambient default (set only by PNG/golden renders).
  final String? labelFontFamily;

  /// Developer switch of the phone probe (tool/perf_phone.ps1): false keeps drawing the vector terrain while the map
  /// moves, to measure what the cached bitmap buys. Always true in the game.
  static bool backdropEnabled = true;

  /// Phone probe switch: which layers are drawn, as letters t(errain) m(arkers) d(ynamic). Always all in the game.
  static String probeLayers = 'tmd';

  /// Phone probe switch: false leaves out fibre, cables and satellites. Always true in the game.
  static bool networkEnabled = true;

  /// Resolution of the cached terrain bitmap relative to the map's logical size.
  static const double backdropScale = 1.5;

  @override
  State<WorldMapWidget> createState() => _WorldMapWidgetState();
}

class _WorldMapWidgetState extends State<WorldMapWidget> with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _focusCtl;
  int _focusDone = 0;
  Size _viewport = Size.zero;
  final TransformationController _transform = TransformationController();
  late final WorldLabelCache _labels = WorldLabelCache(fontFamily: widget.labelFontFamily ?? WorldMapWidget.defaultLabelFontFamily);
  Size? _fittedFor;
  double _fit0 = 1.0;
  bool _zoomedIn = false;
  bool _interacting = false;
  bool _fitting = false;
  String? _prebakedFor;

  ui.Image? _worldImage; // the shared Earth picture (owned by WorldImage, never disposed here)
  ui.Image? _backdrop;
  int _backdropSignature = 0;
  bool _backdropBusy = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _focusCtl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600))..addListener(_onFocusTick);
    _transform.addListener(_onTransform);
    _worldImage = WorldImage.image;
    if (_worldImage == null) {
      WorldImage.load().then((img) {
        if (mounted && img != null) setState(() => _worldImage = img);
      });
    }
    SvgIcons.load('satellite').then((_) {
      if (mounted) setState(() {}); // the satellites switch from dots to their glyph
    });
  }

  /// Full names and full-detail outlines appear once the player zooms in past 1.7x of the fitted view.
  void _onTransform() {
    if (_fitting) return;
    // G18: a pinch may carry the scale under the smallest zoom (minScale only slows it), which left the map as a small picture in the
    // corner with an empty sea around it: the scale never goes under the fitted one and the view never leaves the map
    final m = _transform.value;
    final scale = m.entry(0, 0);
    if (_fit0 > 0 && _viewport != Size.zero && scale < _fit0 - 1e-6) {
      final map = WorldGeometry.size;
      // keep the point that was at the centre of the view at the centre
      final cx = (_viewport.width / 2 - m.entry(0, 3)) / scale;
      final cy = (_viewport.height / 2 - m.entry(1, 3)) / scale;
      final tx = (_viewport.width / 2 - cx * _fit0).clamp(_viewport.width - map.width * _fit0, 0.0);
      final ty = (_viewport.height / 2 - cy * _fit0).clamp(_viewport.height - map.height * _fit0, 0.0);
      _fitting = true;
      _transform.value = Matrix4.identity()
        ..translateByDouble(tx, ty, 0, 1)
        ..scaleByDouble(_fit0, _fit0, 1, 1);
      _fitting = false;
      return;
    }
    // entry(0,0) is the x scale; getMaxScaleOnAxis also counts the z axis (always 1.0), which made every phone (fitted
    // scale 0.39) count as zoomed in: full names and full-detail outlines all the time
    final zoomed = _transform.value.entry(0, 0) > _fit0 * 1.7;
    if (zoomed != _zoomedIn) setState(() => _zoomedIn = zoomed);
  }

  /// Both label sets (short and full names) are baked right after the first frames, a few per frame, and kept: 42x2
  /// small bitmaps (about 10 MB) instead of a hitch when the zoom threshold is crossed during a gesture.
  void _prebakeLabels(WorldGeometry geo, String lang, TextDirection dir) {
    final key = '$lang|${dir.index}';
    if (_prebakedFor == key) return;
    _prebakedFor = key;
    _labels.keepBoth = true;
    _labels.prebake(geo, lang, dir, progress: () {
      if (mounted) setState(() {}); // repaint the markers with the bitmaps made so far
    });
  }

  void _onInteractionStart(ScaleStartDetails _) {
    if (_focusCtl.isAnimating) _focusCtl.stop(); // the player took the map: the intro zoom gives way
    if (_interacting) return;
    _pulse.stop();
    setState(() => _interacting = true);
  }

  void _onInteractionEnd(ScaleEndDetails _) {
    if (!_interacting) return;
    _pulse.repeat();
    setState(() => _interacting = false);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _focusCtl.dispose();
    _transform.removeListener(_onTransform);
    _transform.dispose();
    _backdrop?.dispose();
    super.dispose();
  }

  /// The smallest zoom (G11i): the map fills the whole area it is given - its width at least, and its height too when the area is
  /// taller than the map - so there is never an empty band around it and nothing is left outside; a wider zoom-out is not offered.
  static double _fitScale(Size viewport) {
    final map = WorldGeometry.size;
    final sx = viewport.width / map.width;
    final sy = viewport.height / map.height;
    return sx > sy ? sx : sy;
  }

  /// Initial view: the whole world fitted to the viewport and centred.
  void _fit(Size viewport) {
    if (_fittedFor == viewport) return;
    _fittedFor = viewport;
    final map = WorldGeometry.size;
    final s = _fitScale(viewport);
    _fit0 = s;
    final dx = (viewport.width - map.width * s) / 2;
    final dy = (viewport.height - map.height * s) / 2;
    _fitting = true;
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
    _fitting = false;
  }

  /// Zoom in on the focus region (ease in), hold, and come back to the fitted world (ease out).
  void _startFocus(WorldGeometry geo) {
    final id = widget.focusRegionId;
    if (id == null || geo.regions[id] == null || _viewport == Size.zero) return;
    _focusDone = widget.focusToken;
    _interacting = true; // the cached terrain bitmap is shown while the camera moves by itself
    _focusCtl.forward(from: 0);
    setState(() {});
  }

  void _onFocusTick() {
    final id = widget.focusRegionId;
    if (id == null || _viewport == Size.zero) return;
    final geo = WorldGeometry.fromJson(widget.worldData);
    final region = geo.regions[id];
    if (region == null) return;
    final map = WorldGeometry.size;
    final fit = _fitScale(_viewport);
    // one country: the usual 2.6x; several: the zoom that brings all of them in with a margin, centred between them
    var zoom = fit * 2.6;
    var cx = region.centroid.dx;
    var cy = region.centroid.dy;
    final many = [for (final rid in widget.focusRegionIds) if (geo.regions[rid] != null) geo.regions[rid]!.centroid];
    if (many.length > 1) {
      var minX = many.first.dx, maxX = minX, minY = many.first.dy, maxY = minY;
      for (final c in many) {
        minX = c.dx < minX ? c.dx : minX;
        maxX = c.dx > maxX ? c.dx : maxX;
        minY = c.dy < minY ? c.dy : minY;
        maxY = c.dy > maxY ? c.dy : maxY;
      }
      cx = (minX + maxX) / 2;
      cy = (minY + maxY) / 2;
      final w = (maxX - minX) + 120.0; // a margin around the outer countries (map units)
      final h = (maxY - minY) + 120.0;
      final fitAll = (_viewport.width / w) < (_viewport.height / h) ? _viewport.width / w : _viewport.height / h;
      zoom = fitAll.clamp(fit * 1.1, fit * 2.6);
    }
    var tx = _viewport.width / 2 - cx * zoom;
    var ty = _viewport.height / 2 - cy * zoom;
    tx = tx.clamp(_viewport.width - map.width * zoom, 0.0);
    ty = ty.clamp(_viewport.height - map.height * zoom, 0.0);
    final fx = (_viewport.width - map.width * fit) / 2;
    final fy = (_viewport.height - map.height * fit) / 2;

    final t = _focusCtl.value;
    double k; // 0 = whole world, 1 = zoomed on the region
    if (t < 0.25) {
      k = Curves.easeInOut.transform((t / 0.25).clamp(0.0, 1.0));
    } else if (t < 0.7) {
      k = 1.0;
    } else {
      k = 1.0 - Curves.easeInOut.transform(((t - 0.7) / 0.3).clamp(0.0, 1.0));
    }
    final s = ui.lerpDouble(fit, zoom, k)!;
    final x = ui.lerpDouble(fx, tx, k)!;
    final y = ui.lerpDouble(fy, ty, k)!;
    _fitting = true;
    _transform.value = Matrix4.identity()
      ..translateByDouble(x, y, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
    _fitting = false;
    if (_focusCtl.isCompleted && mounted && _interacting) setState(() => _interacting = false);
  }

  /// Renders the coarse terrain once per simulation state into a bitmap (async, off the gesture path).
  void _ensureBackdrop(WorldTerrainPainter terrain) {
    if (!WorldMapWidget.backdropEnabled || _backdropBusy || (_backdrop != null && _backdropSignature == terrain.signature)) return;
    _backdropBusy = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      const k = WorldMapWidget.backdropScale;
      final size = WorldGeometry.size;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(k);
      terrain.paint(canvas, size);
      final picture = recorder.endRecording();
      ui.Image? image;
      try {
        image = await picture.toImage((size.width * k).round(), (size.height * k).round());
      } catch (_) {
        image = null; // no bitmap: the vector terrain keeps being drawn
      } finally {
        picture.dispose();
      }
      _backdropBusy = false;
      if (!mounted) {
        image?.dispose();
        return;
      }
      if (image != null) {
        final old = _backdrop;
        setState(() {
          _backdrop = image;
          _backdropSignature = terrain.signature;
        });
        old?.dispose();
      }
    });
  }

  void _onTapUp(TapUpDetails details, WorldGeometry geo) {
    final p = details.localPosition;
    for (final b in widget.bubbles) {
      final wr = geo.regions[b.regionId];
      if (wr == null) continue;
      // G12b: a bubble takes a tap within 30 map units, and never less than 24 dp on the screen (48 dp across) at any zoom
      final scale = _transform.value.entry(0, 0);
      final radius = math.max(30.0 * widget.bubbleScale, scale > 0 ? AppSizes.minTouch / 2 / scale : 30.0);
      if ((p - (wr.centroid + const Offset(0, -22))).distance <= radius) {
        widget.onBubbleTapped?.call(b);
        return;
      }
    }
    final id = geo.hitTest(p);
    if (id == null) return;
    for (final r in widget.regions) {
      if (r.id == id) {
        widget.onRegionSelected?.call(r);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final geo = WorldGeometry.fromJson(widget.worldData);
    final lang = Localizations.localeOf(context).languageCode;
    final dir = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final viewport = Size(constraints.maxWidth, constraints.maxHeight);
        _viewport = viewport;
        _fit(viewport);
        _prebakeLabels(geo, lang, dir);
        final fit = _fitScale(viewport);
        if (widget.focusRegionId != null && widget.focusToken != _focusDone && !_focusCtl.isAnimating) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && widget.focusToken != _focusDone) _startFocus(geo);
          });
        }

        final detail = (_zoomedIn && !_interacting) ? MapDetail.fine : MapDetail.coarse;
        final terrain = WorldTerrainPainter(
          geometry: geo,
          regions: widget.regions,
          selectedRegionId: widget.selectedRegionId,
          detail: detail,
          statuses: widget.statuses,
          worldImage: _worldImage,
          drawBase: false,
        );
        final coarseTerrain = detail == MapDetail.coarse
            ? terrain
            : WorldTerrainPainter(
                geometry: geo,
                regions: widget.regions,
                selectedRegionId: widget.selectedRegionId,
                detail: MapDetail.coarse,
                statuses: widget.statuses,
                worldImage: _worldImage,
                drawBase: false,
              );
        _ensureBackdrop(coarseTerrain);
        final useBackdrop = _interacting && _backdrop != null && _backdropSignature == coarseTerrain.signature;
        final mapSize = WorldGeometry.size;

        return ColoredBox(color: AppColors.sea, child: InteractiveViewer(
          transformationController: _transform,
          constrained: false,
          minScale: fit,
          maxScale: fit * 6,
          onInteractionStart: _onInteractionStart,
          onInteractionEnd: _onInteractionEnd,
          boundaryMargin: EdgeInsets.zero, // G11i: the view never leaves the map
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _onTapUp(d, geo),
            child: SizedBox(
              key: const Key('map_content'), // the lessons turn map coordinates into screen ones through this box
              width: mapSize.width,
              height: mapSize.height,
              child: Stack(
                children: [
                  // the Earth picture and its shade: one layer that never repaints (a textured quad while the camera moves)
                  if (_worldImage != null && WorldMapWidget.probeLayers.contains('t'))
                    RepaintBoundary(
                      child: Stack(children: [
                        RawImage(
                          image: _worldImage,
                          width: mapSize.width,
                          height: mapSize.height,
                          fit: BoxFit.fill,
                          filterQuality: FilterQuality.medium,
                        ),
                        const Positioned.fill(child: ColoredBox(color: Color(0x59070E1A))),
                      ]),
                    ),
                  // terrain: cached bitmap while the camera moves, crisp vectors otherwise
                  if (useBackdrop && WorldMapWidget.probeLayers.contains('t'))
                    RawImage(
                      image: _backdrop,
                      width: mapSize.width,
                      height: mapSize.height,
                      fit: BoxFit.fill,
                      filterQuality: FilterQuality.low,
                    ),
                  if (WorldMapWidget.probeLayers.contains('t'))
                    Offstage(
                      offstage: useBackdrop,
                      child: RepaintBoundary(
                        child: CustomPaint(size: mapSize, painter: terrain),
                      ),
                    ),
                  if (WorldMapWidget.probeLayers.contains('m'))
                  RepaintBoundary(
                    child: CustomPaint(
                      size: mapSize,
                      painter: WorldMarkerPainter(
                        geometry: geo,
                        regions: widget.regions,
                        lang: lang,
                        textDirection: dir,
                        labels: _labels,
                        zoomedIn: _zoomedIn,
                        withGauges: !_interacting,
                        selectedRegionId: widget.selectedRegionId,
                      ),
                    ),
                  ),
                  if (WorldMapWidget.probeLayers.contains('d'))
                  RepaintBoundary(
                    child: CustomPaint(
                      size: mapSize,
                      painter: WorldDynamicPainter(
                        geometry: geo,
                        regions: widget.regions,
                        bubbles: widget.bubbles,
                        bubbleScale: widget.bubbleScale,
                        selectedRegionId: widget.selectedRegionId,
                        role: widget.role,
                        animation: _pulse,
                        rings: widget.rings,
                        network: widget.networkData == null || !WorldMapWidget.networkEnabled ? null : WorldNetwork.fromJson(widget.networkData!, geo),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ));
      },
    );
  }
}
