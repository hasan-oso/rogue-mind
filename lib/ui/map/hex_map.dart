import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import 'hex_math.dart';
import 'hex_painter.dart';

class HexMapWidget extends StatefulWidget {
  const HexMapWidget({
    super.key,
    required this.regions,
    required this.links,
    required this.continentColors,
    required this.role,
    required this.bubbles,
    this.selectedRegionId,
    this.onRegionSelected,
    this.onBubbleTapped,
  });

  final List<RegionState> regions;
  final List<Map<String, dynamic>> links;
  final Map<String, Color> continentColors;
  final String role;
  final List<Bubble> bubbles;
  final String? selectedRegionId;
  final ValueChanged<RegionState>? onRegionSelected;
  final ValueChanged<Bubble>? onBubbleTapped;

  @override
  State<HexMapWidget> createState() => _HexMapWidgetState();
}

class _HexMapWidgetState extends State<HexMapWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  final TransformationController _transformController = TransformationController();

  static const double _mapRadius = AppSizes.hexRadius;
  static const Offset _mapOrigin = Offset(80.0, 60.0);
  static const Size _mapSize = Size(900.0, 750.0);

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _transformController.dispose();
    super.dispose();
  }

  void _handleTapUp(TapUpDetails details) {
    final localPos = details.localPosition;

    // 1. Check if tapped on any active bubble
    for (final b in widget.bubbles) {
      final r = widget.regions.firstWhere(
        (reg) => reg.id == b.regionId,
        orElse: () => widget.regions.first,
      );
      final center = HexMath.hexCenter(
        col: r.col,
        row: r.row,
        radius: _mapRadius,
        origin: _mapOrigin,
      );
      final dist = (localPos - center).distance;
      if (dist <= AppSizes.bubbleDiameter) {
        widget.onBubbleTapped?.call(b);
        return;
      }
    }

    // 2. Check if tapped inside any region hex
    for (final r in widget.regions) {
      final center = HexMath.hexCenter(
        col: r.col,
        row: r.row,
        radius: _mapRadius,
        origin: _mapOrigin,
      );
      if (HexMath.isPointInsideHex(point: localPos, center: center, radius: _mapRadius)) {
        widget.onRegionSelected?.call(r);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return InteractiveViewer(
      transformationController: _transformController,
      boundaryMargin: const EdgeInsets.all(200.0),
      minScale: 0.5,
      maxScale: 2.5,
      child: GestureDetector(
        onTapUp: _handleTapUp,
        child: SizedBox(
          width: _mapSize.width,
          height: _mapSize.height,
          child: AnimatedBuilder(
            animation: _pulseController,
            builder: (context, _) {
              return CustomPaint(
                size: _mapSize,
                painter: HexMapPainter(
                  regions: widget.regions,
                  links: widget.links,
                  continentColors: widget.continentColors,
                  radius: _mapRadius,
                  origin: _mapOrigin,
                  selectedRegionId: widget.selectedRegionId,
                  role: widget.role,
                  bubbles: widget.bubbles,
                  animationValue: _pulseController.value,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

