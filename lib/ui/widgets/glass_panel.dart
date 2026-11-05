import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';

/// G11i: a glass panel drawn in code (a soft light gradient, a thin light border, an optional blur and an optional coloured
/// glow when [selected]); the setup screens, the lab and the world screen use it instead of Material cards.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppSizes.space16),
    this.radius = AppSizes.radiusLarge,
    this.accent,
    this.selected = false,
    this.dim = false,
    this.blur = false,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  /// The colour of the border and of the glow of a selected panel (default: the cyan of the game).
  final Color? accent;
  final bool selected;

  /// A locked or unavailable panel: darker and quieter.
  final bool dim;

  /// Blur what is behind it (only where there is something behind worth blurring).
  final bool blur;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? AppColors.primary;
    final borderRadius = BorderRadius.circular(radius);
    Widget body = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: dim
              ? [Colors.white.withValues(alpha: 0.03), Colors.white.withValues(alpha: 0.01)]
              : [Colors.white.withValues(alpha: selected ? 0.12 : 0.10), Colors.white.withValues(alpha: selected ? 0.05 : 0.03)],
        ),
        border: Border.all(color: selected ? color : Colors.white.withValues(alpha: dim ? 0.08 : 0.18), width: selected ? 2 : 1),
        // G11k: the glow is drawn OUTSIDE the panel only (a translucent panel would otherwise be lit from behind and turn into
        // a bright gold/purple slab that washes out its light text).
        boxShadow: selected ? [BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 16, blurStyle: BlurStyle.outer)] : const [],
      ),
      child: child,
    );
    if (blur) {
      body = ClipRRect(borderRadius: borderRadius, child: BackdropFilter(filter: ui.ImageFilter.blur(sigmaX: 8, sigmaY: 8), child: body));
    }
    if (onTap == null) return body;
    return GestureDetector(behavior: HitTestBehavior.opaque, onTap: onTap, child: body);
  }
}
