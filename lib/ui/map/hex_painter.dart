import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import 'hex_math.dart';

class HexMapPainter extends CustomPainter {
  HexMapPainter({
    required this.regions,
    required this.links,
    required this.continentColors,
    required this.radius,
    required this.origin,
    required this.selectedRegionId,
    required this.role,
    required this.bubbles,
    this.animationValue = 0.0,
  });

  final List<RegionState> regions;
  final List<Map<String, dynamic>> links;
  final Map<String, Color> continentColors;
  final double radius;
  final Offset origin;
  final String? selectedRegionId;
  final String role; // 'rescuer' or 'rogue_ai'
  final List<Bubble> bubbles;
  final double animationValue;

  @override
  void paint(Canvas canvas, Size size) {
    final regionCenters = <String, Offset>{};
    for (final r in regions) {
      regionCenters[r.id] = HexMath.hexCenter(
        col: r.col,
        row: r.row,
        radius: radius,
        origin: origin,
      );
    }

    // 1. Draw extra links
    final linkPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.linkStrokeWidth;

    for (final link in links) {
      final aId = link['a'] as String?;
      final bId = link['b'] as String?;
      final cA = regionCenters[aId];
      final cB = regionCenters[bId];
      if (cA != null && cB != null) {
        canvas.drawLine(cA, cB, linkPaint);
      }
    }

    // 2. Draw each hexagon
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hexStrokeWidth
      ..color = AppColors.hexBorderDefault;

    final selectedBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hexSelectedStrokeWidth
      ..color = AppColors.hexBorderSelected;

    final textPainter = TextPainter(textDirection: TextDirection.ltr);

    for (final r in regions) {
      final center = regionCenters[r.id]!;
      final path = HexMath.hexPath(center: center, radius: radius);

      // Continent base color
      final baseColor = continentColors[r.continent] ?? AppColors.surface;

      // Color calculation based on state
      Color fillColor;
      if (!r.isRevealed) {
        // Fog of war
        fillColor = Color.lerp(baseColor, AppColors.sea, 0.85)!;
      } else {
        // Presence blend
        final presenceRatio = (r.aiPresence / 100.0).clamp(0.0, 1.0);
        final oversightRatio = (r.oversight / 100.0).clamp(0.0, 1.0);

        Color presenceColor = Color.lerp(baseColor, AppColors.presence, presenceRatio * 0.75)!;
        fillColor = Color.lerp(presenceColor, AppColors.oversight, oversightRatio * 0.4)!;
      }

      final fillPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = fillColor;

      canvas.drawPath(path, fillPaint);

      // Border
      final isSelected = r.id == selectedRegionId;
      canvas.drawPath(path, isSelected ? selectedBorderPaint : borderPaint);

      // If revealed, draw region name & presence indicator
      if (r.isRevealed) {
        // Name
        final nameSpan = TextSpan(
          text: r.name,
          style: const TextStyle(
            color: AppColors.text,
            fontSize: AppSizes.fontBodySmall,
            fontWeight: FontWeight.w600,
            shadows: [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        );
        textPainter.text = nameSpan;
        textPainter.layout(maxWidth: radius * 1.5);
        textPainter.paint(
          canvas,
          Offset(center.dx - textPainter.width / 2, center.dy - radius * 0.45),
        );

        // Stats badge: P (presence) & O (oversight)
        final pVal = r.aiPresence.round();
        final oVal = r.oversight.round();
        final statsSpan = TextSpan(
          text: 'P:$pVal% O:$oVal%',
          style: TextStyle(
            color: pVal > 50 ? AppColors.warning : AppColors.textSecondary,
            fontSize: AppSizes.fontCaption,
            fontWeight: FontWeight.bold,
            shadows: const [Shadow(color: Colors.black, blurRadius: 3)],
          ),
        );
        textPainter.text = statsSpan;
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(center.dx - textPainter.width / 2, center.dy + radius * 0.1),
        );
      } else {
        // Fog indicator
        final fogSpan = TextSpan(
          text: '?',
          style: TextStyle(
            color: AppColors.textMuted.withValues(alpha: 0.5),
            fontSize: AppSizes.fontHeadline,
            fontWeight: FontWeight.bold,
          ),
        );
        textPainter.text = fogSpan;
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(center.dx - textPainter.width / 2, center.dy - textPainter.height / 2),
        );
      }
    }

    // 3. Draw active floating bubbles
    for (final b in bubbles) {
      final center = regionCenters[b.regionId];
      if (center != null) {
        final pulse = math.sin(animationValue * 2 * math.pi) * 3.0;
        final bRadius = (AppSizes.bubbleDiameter / 2.0) + pulse;

        // Bubble glow
        final glowPaint = Paint()
          ..color = AppColors.bubble.withValues(alpha: 0.4)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, bRadius + 4, glowPaint);

        // Bubble body
        final bubblePaint = Paint()
          ..color = AppColors.bubble
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, bRadius, bubblePaint);

        // Bubble border
        final bubbleBorder = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawCircle(center, bRadius, bubbleBorder);

        // Points text inside bubble
        final ptsSpan = TextSpan(
          text: '+${b.value}',
          style: const TextStyle(
            color: AppColors.sea,
            fontSize: AppSizes.fontCaption,
            fontWeight: FontWeight.bold,
          ),
        );
        textPainter.text = ptsSpan;
        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(center.dx - textPainter.width / 2, center.dy - textPainter.height / 2),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant HexMapPainter oldDelegate) {
    return true;
  }
}
