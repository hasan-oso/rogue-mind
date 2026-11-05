import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';

/// The three states of an ability node (docs/G11_SPEC.md 4.1).
enum NodeState { locked, available, owned }

/// A hexagonal node drawn in code (no image): outline and fill by [state], a glow when [selected], the ability's icon
/// in the middle. [semanticLabel] is read by screen readers and used by the tests to find the node.
class HexNode extends StatefulWidget {
  const HexNode({
    super.key,
    required this.iconId,
    required this.state,
    required this.selected,
    required this.onTap,
    this.radius = AppSizes.aiNodeRadius,
    this.semanticLabel,
    this.pulse = false,
  });

  /// A node the player can buy right now breathes gently (G11c polish): a slow scale and glow, never faster than 2.4 s.
  final bool pulse;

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

  @override
  State<HexNode> createState() => _HexNodeState();
}

class _HexNodeState extends State<HexNode> with SingleTickerProviderStateMixin {
  late final AnimationController _breath;

  @override
  void initState() {
    super.initState();
    _breath = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));
    if (widget.pulse) _breath.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant HexNode old) {
    super.didUpdateWidget(old);
    if (widget.pulse && !_breath.isAnimating) {
      _breath.repeat(reverse: true);
    } else if (!widget.pulse && _breath.isAnimating) {
      _breath.stop();
      _breath.value = 0;
    }
  }

  @override
  void dispose() {
    _breath.dispose();
    super.dispose();
  }

  NodeState get state => widget.state;
  bool get selected => widget.selected;
  double get radius => widget.radius;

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
      label: widget.semanticLabel,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: ScaleTransition(
          scale: widget.pulse ? Tween<double>(begin: 1.0, end: 1.07).animate(CurvedAnimation(parent: _breath, curve: Curves.easeInOut)) : const AlwaysStoppedAnimation<double>(1.0),
          child: SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(size: Size(size, size), painter: _HexPainter(state: state, selected: selected, accent: _accent, radius: radius, glow: widget.pulse)),
              SvgIcon(
                widget.iconId,
                size: radius * 0.95,
                color: state == NodeState.owned ? AppColors.sea : (state == NodeState.available ? AppColors.text : AppColors.textMuted),
              ),
              if (state == NodeState.locked)
                PositionedDirectional(bottom: 3, end: 8, child: SvgIcon('lock', size: radius * 0.42, color: AppColors.textMuted)),
            ],
          ),
        ),
        ),
      ),
    );
  }
}

class _HexPainter extends CustomPainter {
  _HexPainter({required this.state, required this.selected, required this.accent, required this.radius, this.glow = false});
  final bool glow;
  final NodeState state;
  final bool selected;
  final Color accent;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final path = HexNode.hexPath(radius * 0.92, center: Offset(size.width / 2, size.height / 2));
    if (selected || glow) {
      canvas.drawPath(
        path,
        Paint()
          ..color = accent.withValues(alpha: selected ? 0.45 : 0.28)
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
      old.state != state || old.selected != selected || old.accent != accent || old.radius != radius || old.glow != glow;
}
