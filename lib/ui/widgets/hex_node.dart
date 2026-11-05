import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';

/// The three states of an ability node (docs/G11_SPEC.md 4.1).
enum NodeState { locked, available, owned }

/// A hexagonal node drawn in code (no image): outline and fill by [state], a glow when [selected], the ability's icon
/// in the middle. [semanticLabel] is read by screen readers and used by the tests to find the node.
class HexNode extends StatelessWidget {
  const HexNode({
    super.key,
    required this.iconId,
    required this.state,
    required this.selected,
    required this.onTap,
    this.radius = AppSizes.aiNodeRadius,
    this.semanticLabel,
  });

  final String iconId;
  final NodeState state;
  final bool selected;
  final VoidCallback onTap;
  final double radius;
  final String? semanticLabel;

  /// The hexagon (pointy top) of [radius] centred in a 2r x 2r box.
  static Path hexPath(double r, {Offset? center}) {
    final c = center ?? Offset(r, r);
    final p = Path();
    for (var i = 0; i < 6; i++) {
      final a = math.pi / 180 * (60.0 * i - 90.0);
      final pt = Offset(c.dx + r * math.cos(a), c.dy + r * math.sin(a));
      i == 0 ? p.moveTo(pt.dx, pt.dy) : p.lineTo(pt.dx, pt.dy);
    }
    return p..close();
  }

  Color get _accent => switch (state) {
        NodeState.owned => AppColors.primary,
        NodeState.available => AppColors.bubble,
        NodeState.locked => AppColors.textMuted,
      };

  @override
  Widget build(BuildContext context) {
    final size = radius * 2;
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(size: Size(size, size), painter: _HexPainter(state: state, selected: selected, accent: _accent, radius: radius)),
              SvgIcon(
                iconId,
                size: radius * 0.95,
                color: state == NodeState.owned ? AppColors.sea : (state == NodeState.available ? AppColors.text : AppColors.textMuted),
              ),
              if (state == NodeState.locked)
                PositionedDirectional(bottom: 3, end: 8, child: SvgIcon('lock', size: radius * 0.42, color: AppColors.textMuted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  _HexPainter({required this.state, required this.selected, required this.accent, required this.radius});
  final NodeState state;
  final bool selected;
  final Color accent;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = HexNode.hexPath(radius * 0.92, center: Offset(size.width / 2, size.height / 2));
    if (selected) {
      canvas.drawPath(
        path,
        Paint()
          ..color = accent.withValues(alpha: 0.45)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = switch (state) {
          NodeState.owned => accent,
          NodeState.available => AppColors.surfaceElevated,
          NodeState.locked => AppColors.surface,
        },
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = selected ? AppColors.hexBorderSelected : accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 3 : 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HexPainter old) =>
      old.state != state || old.selected != selected || old.accent != accent || old.radius != radius;
}
