import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import 'world_geometry.dart';
import 'world_painter.dart';

/// Pan/zoom world map (A14): real-world region polygons, animated routes, tappable regions and bubbles.
class WorldMapWidget extends StatefulWidget {
  const WorldMapWidget({
    super.key,
    required this.regions,
    required this.worldData,
    required this.role,
    required this.bubbles,
    this.selectedRegionId,
    this.onRegionSelected,
    this.onBubbleTapped,
    this.labelFontFamily,
  });

  final List<RegionState> regions;

  /// Decoded data/regions.json (polygons, centroids, links, seaRoutes).
  final Map<String, dynamic> worldData;
  final String role;
  final List<Bubble> bubbles;
  final String? selectedRegionId;
  final ValueChanged<RegionState>? onRegionSelected;
  final ValueChanged<Bubble>? onBubbleTapped;

  /// Test-only default label font (screenshots load a system font under a test family).
  static String? defaultLabelFontFamily;

  /// Font family for region labels; null uses the ambient default (set only by PNG/golden renders).
  final String? labelFontFamily;

  @override
  State<WorldMapWidget> createState() => _WorldMapWidgetState();
}

class _WorldMapWidgetState extends State<WorldMapWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;
  final TransformationController _transform = TransformationController();
  late final WorldLabelCache _labels = WorldLabelCache(fontFamily: widget.labelFontFamily ?? WorldMapWidget.defaultLabelFontFamily);
  Size? _fittedFor;
  double _fit0 = 1.0;
  bool _zoomedIn = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
    _transform.addListener(_onTransform);
  }

  /// Full names appear once the player zooms in past 1.7x of the fitted view.
  void _onTransform() {
    final zoomed = _transform.value.getMaxScaleOnAxis() > _fit0 * 1.7;
    if (zoomed != _zoomedIn) setState(() => _zoomedIn = zoomed);
  }

  @override
  void dispose() {
    _pulse.dispose();
    _transform.removeListener(_onTransform);
    _transform.dispose();
    super.dispose();
  }

  static double _fitScale(Size viewport) {
    final map = WorldGeometry.size;
    final sx = viewport.width / map.width;
    final sy = viewport.height / map.height;
    return sx < sy ? sx : sy;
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
    _transform.value = Matrix4.identity()
      ..translateByDouble(dx, dy, 0, 1)
      ..scaleByDouble(s, s, 1, 1);
  }

  void _onTapUp(TapUpDetails details, WorldGeometry geo) {
    final p = details.localPosition;
    for (final b in widget.bubbles) {
      final wr = geo.regions[b.regionId];
      if (wr == null) continue;
      if ((p - (wr.centroid + const Offset(0, -22))).distance <= 30) {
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
        _fit(viewport);
        final fit = _fitScale(viewport);
        return InteractiveViewer(
          transformationController: _transform,
          constrained: false,
          minScale: fit,
          maxScale: fit * 6,
          boundaryMargin: EdgeInsets.symmetric(
            horizontal: (viewport.width / fit) * 0.15,
            vertical: (viewport.height / fit) * 0.15,
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _onTapUp(d, geo),
            child: SizedBox(
              width: WorldGeometry.size.width,
              height: WorldGeometry.size.height,
              child: Stack(
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      size: WorldGeometry.size,
                      painter: WorldStaticPainter(
                        geometry: geo,
                        regions: widget.regions,
                        selectedRegionId: widget.selectedRegionId,
                        lang: lang,
                        textDirection: dir,
                        labels: _labels,
                        zoomedIn: _zoomedIn,
                      ),
                    ),
                  ),
                  RepaintBoundary(
                    child: CustomPaint(
                      size: WorldGeometry.size,
                      painter: WorldDynamicPainter(
                        geometry: geo,
                        regions: widget.regions,
                        bubbles: widget.bubbles,
                        selectedRegionId: widget.selectedRegionId,
                        role: widget.role,
                        animation: _pulse,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
