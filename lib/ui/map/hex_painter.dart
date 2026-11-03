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
    this.sectorLabel,
    this.regionLabel,
    this.textDirection = TextDirection.ltr,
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

  /// Localized label for a continent sector, e.g. "SECTOR // AUREN" (supplied by the widget).
  final String Function(String continentId)? sectorLabel;

  /// Localized region name painted on its hex node.
  final String Function(RegionState region)? regionLabel;

  /// Ambient text direction for all painted text.
  final TextDirection textDirection;

  // Fixed deterministic offsets for infection dots inside a hexagon
  static const List<Offset> _infectionDotOffsets = [
    Offset(-0.35, -0.15),
    Offset(0.35, 0.12),
    Offset(0.0, 0.28),
    Offset(-0.22, 0.22),
    Offset(0.20, -0.22),
    Offset(-0.40, 0.05),
    Offset(0.15, 0.32),
    Offset(0.0, -0.32),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final regionCenters = <String, Offset>{};
    final regionMap = <String, RegionState>{};
    for (final r in regions) {
      regionMap[r.id] = r;
      regionCenters[r.id] = HexMath.hexCenter(
        col: r.col,
        row: r.row,
        radius: radius,
        origin: origin,
      );
    }

    final textPainter = TextPainter(textDirection: textDirection);

    // 0. Draw Tactical World Grid & Continent Boundaries
    _drawTacticalBackdrop(canvas, size, regionCenters, textPainter);

    // 1. Draw Transmission Links & Moving Cyber Packets (Plague Inc. flight/shipping lines)
    _drawTransmissionLinks(canvas, regionCenters, regionMap);

    // 2. Draw Hexagon Nodes (Tactical Command Nodes)
    _drawHexNodes(canvas, regionCenters, textPainter);

    // 3. Draw Active DNA/Point Bubbles
    _drawBubbles(canvas, regionCenters, textPainter);
  }

  void _drawTacticalBackdrop(
    Canvas canvas,
    Size size,
    Map<String, Offset> regionCenters,
    TextPainter textPainter,
  ) {
    // A. Tactical Coordinate Grid
    final gridPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    const gridSpacing = 60.0;
    for (double x = 0; x < size.width; x += gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = 0; y < size.height; y += gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    // B. Continent Sector Zones (Tactical Region Envelopes)
    final continentGroups = <String, List<Offset>>{};
    for (final r in regions) {
      final c = regionCenters[r.id];
      if (c != null) {
        continentGroups.putIfAbsent(r.continent, () => []).add(c);
      }
    }

    for (final entry in continentGroups.entries) {
      final contId = entry.key;
      final points = entry.value;
      if (points.isEmpty) continue;

      double minX = points.first.dx;
      double maxX = points.first.dx;
      double minY = points.first.dy;
      double maxY = points.first.dy;

      for (final p in points) {
        if (p.dx < minX) minX = p.dx;
        if (p.dx > maxX) maxX = p.dx;
        if (p.dy < minY) minY = p.dy;
        if (p.dy > maxY) maxY = p.dy;
      }

      final contColor = continentColors[contId] ?? AppColors.surface;
      final zoneRect = RRect.fromRectAndRadius(
        Rect.fromLTRB(
          minX - radius * 1.3,
          minY - radius * 1.2,
          maxX + radius * 1.3,
          maxY + radius * 1.2,
        ),
        const Radius.circular(20),
      );

      // Continent Glow Fill
      final zoneFill = Paint()
        ..color = contColor.withValues(alpha: 0.06)
        ..style = PaintingStyle.fill;
      canvas.drawRRect(zoneRect, zoneFill);

      // Continent Dashed Border
      final zoneBorder = Paint()
        ..color = contColor.withValues(alpha: 0.20)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2;
      canvas.drawRRect(zoneRect, zoneBorder);

      // Tactical Sector Label
      final sectorSpan = TextSpan(
        text: sectorLabel?.call(contId) ?? contId.toUpperCase(),
        style: TextStyle(
          color: contColor.withValues(alpha: 0.50),
          fontSize: 9,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.5,
        ),
      );
      textPainter.text = sectorSpan;
      textPainter.layout();
      textPainter.paint(canvas, Offset(zoneRect.left + 12, zoneRect.top + 8));
    }
  }

  void _drawTransmissionLinks(
    Canvas canvas,
    Map<String, Offset> regionCenters,
    Map<String, RegionState> regionMap,
  ) {
    final linkPaint = Paint()
      ..color = AppColors.primary.withValues(alpha: 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.linkStrokeWidth;

    for (final link in links) {
      final aId = link['a'] as String?;
      final bId = link['b'] as String?;
      final cA = regionCenters[aId];
      final cB = regionCenters[bId];
      if (cA != null && cB != null) {
        // Base link trace
        canvas.drawLine(cA, cB, linkPaint);

        // Moving Cyber Transmission Packet (Plague Inc. dynamic routes)
        final regA = regionMap[aId];
        final isCorrupted = (regA?.aiPresence ?? 0) > 15;
        final packetColor = isCorrupted ? AppColors.presence : AppColors.primary;

        final linkSeed = (aId.hashCode ^ bId.hashCode).abs();
        final phaseOffset = (linkSeed % 100) / 100.0;
        final packetProgress = (animationValue + phaseOffset) % 1.0;

        final packetPos = Offset.lerp(cA, cB, packetProgress)!;

        // Packet Glow
        final glowPaint = Paint()
          ..color = packetColor.withValues(alpha: 0.35)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(packetPos, 4.0, glowPaint);

        // Packet Core
        final corePaint = Paint()
          ..color = packetColor
          ..style = PaintingStyle.fill;
        canvas.drawCircle(packetPos, 2.0, corePaint);
      }
    }
  }

  void _drawHexNodes(
    Canvas canvas,
    Map<String, Offset> regionCenters,
    TextPainter textPainter,
  ) {
    final borderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hexStrokeWidth
      ..color = AppColors.hexBorderDefault;

    final selectedBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = AppSizes.hexSelectedStrokeWidth
      ..color = AppColors.hexBorderSelected;

    for (final r in regions) {
      final center = regionCenters[r.id]!;
      final path = HexMath.hexPath(center: center, radius: radius);

      // Base Continent Color
      final baseColor = continentColors[r.continent] ?? AppColors.surface;

      // Color calculation based on state
      Color fillColor;
      if (!r.isRevealed) {
        fillColor = Color.lerp(baseColor, AppColors.sea, 0.85)!;
      } else {
        final presenceRatio = (r.aiPresence / 100.0).clamp(0.0, 1.0);
        final oversightRatio = (r.oversight / 100.0).clamp(0.0, 1.0);

        final presenceColor = Color.lerp(baseColor, AppColors.presence, presenceRatio * 0.75)!;
        fillColor = Color.lerp(presenceColor, AppColors.oversight, oversightRatio * 0.4)!;
      }

      final fillPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = fillColor;

      canvas.drawPath(path, fillPaint);

      final isSelected = r.id == selectedRegionId;

      // Hexagon Outer Border
      canvas.drawPath(path, isSelected ? selectedBorderPaint : borderPaint);

      // Inner Hex Outline for Tactical Depth
      final innerPath = HexMath.hexPath(center: center, radius: radius * 0.90);
      final innerBorderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = (isSelected ? AppColors.hexBorderSelected : AppColors.cardBorder).withValues(alpha: 0.40);
      canvas.drawPath(innerPath, innerBorderPaint);

      // If revealed, draw region content
      if (r.isRevealed) {
        // Plague Inc. Infection Dots (Red AI Outbreak)
        if (r.aiPresence > 0) {
          final dotCount = ((r.aiPresence / 100.0) * _infectionDotOffsets.length)
              .clamp(1, _infectionDotOffsets.length)
              .round();

          final dotGlow = Paint()
            ..color = AppColors.presence.withValues(alpha: 0.5)
            ..style = PaintingStyle.fill;
          final dotCore = Paint()
            ..color = AppColors.presence
            ..style = PaintingStyle.fill;

          for (var i = 0; i < dotCount; i++) {
            final dotCenter = center + _infectionDotOffsets[i] * radius;
            canvas.drawCircle(dotCenter, 3.0, dotGlow);
            canvas.drawCircle(dotCenter, 1.5, dotCore);
          }
        }

        // Region Name (Crisp tactical typography)
        final nameSpan = TextSpan(
          text: regionLabel?.call(r) ?? r.name.toUpperCase(),
          style: const TextStyle(
            color: AppColors.text,
            fontSize: AppSizes.fontBodySmall,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            shadows: [Shadow(color: Colors.black, blurRadius: 4)],
          ),
        );
        textPainter.text = nameSpan;
        textPainter.layout(maxWidth: radius * 1.6);
        textPainter.paint(
          canvas,
          Offset(center.dx - textPainter.width / 2, center.dy - radius * 0.45),
        );

        // Tactical Dual Gauges (Subversion vs Oversight)
        final pVal = r.aiPresence.clamp(0.0, 100.0);
        final oVal = r.oversight.clamp(0.0, 100.0);

        final gaugeWidth = radius * 1.1;
        const gaugeHeight = 3.5;
        final gaugeLeft = center.dx - gaugeWidth / 2;
        final gaugeY = center.dy + radius * 0.15;

        // Subversion Gauge (Red)
        final pBgRect = Rect.fromLTWH(gaugeLeft, gaugeY, gaugeWidth, gaugeHeight);
        canvas.drawRRect(
          RRect.fromRectAndRadius(pBgRect, const Radius.circular(1.5)),
          Paint()..color = AppColors.card,
        );
        if (pVal > 0) {
          final pFillRect = Rect.fromLTWH(gaugeLeft, gaugeY, (pVal / 100.0) * gaugeWidth, gaugeHeight);
          canvas.drawRRect(
            RRect.fromRectAndRadius(pFillRect, const Radius.circular(1.5)),
            Paint()..color = AppColors.presence,
          );
        }

        // Oversight Gauge (Cyan)
        final oBgRect = Rect.fromLTWH(gaugeLeft, gaugeY + gaugeHeight + 2, gaugeWidth, gaugeHeight);
        canvas.drawRRect(
          RRect.fromRectAndRadius(oBgRect, const Radius.circular(1.5)),
          Paint()..color = AppColors.card,
        );
        if (oVal > 0) {
          final oFillRect = Rect.fromLTWH(gaugeLeft, gaugeY + gaugeHeight + 2, (oVal / 100.0) * gaugeWidth, gaugeHeight);
          canvas.drawRRect(
            RRect.fromRectAndRadius(oFillRect, const Radius.circular(1.5)),
            Paint()..color = AppColors.oversight,
          );
        }
      } else {
        // Fog of War Indicator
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

      // Selected Reticle Brackets
      if (isSelected) {
        _drawReticle(canvas, center, radius);
      }
    }
  }

  void _drawReticle(Canvas canvas, Offset center, double r) {
    final reticlePaint = Paint()
      ..color = AppColors.hexBorderSelected
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final bracketSize = r * 0.35;
    final bDist = r * 1.15;

    // Top-Left
    canvas.drawLine(Offset(center.dx - bDist, center.dy - bDist), Offset(center.dx - bDist + bracketSize, center.dy - bDist), reticlePaint);
    canvas.drawLine(Offset(center.dx - bDist, center.dy - bDist), Offset(center.dx - bDist, center.dy - bDist + bracketSize), reticlePaint);

    // Top-Right
    canvas.drawLine(Offset(center.dx + bDist, center.dy - bDist), Offset(center.dx + bDist - bracketSize, center.dy - bDist), reticlePaint);
    canvas.drawLine(Offset(center.dx + bDist, center.dy - bDist), Offset(center.dx + bDist, center.dy - bDist + bracketSize), reticlePaint);

    // Bottom-Left
    canvas.drawLine(Offset(center.dx - bDist, center.dy + bDist), Offset(center.dx - bDist + bracketSize, center.dy + bDist), reticlePaint);
    canvas.drawLine(Offset(center.dx - bDist, center.dy + bDist), Offset(center.dx - bDist, center.dy + bDist - bracketSize), reticlePaint);

    // Bottom-Right
    canvas.drawLine(Offset(center.dx + bDist, center.dy + bDist), Offset(center.dx + bDist - bracketSize, center.dy + bDist), reticlePaint);
    canvas.drawLine(Offset(center.dx + bDist, center.dy + bDist), Offset(center.dx + bDist, center.dy + bDist - bracketSize), reticlePaint);
  }

  void _drawBubbles(
    Canvas canvas,
    Map<String, Offset> regionCenters,
    TextPainter textPainter,
  ) {
    for (final b in bubbles) {
      final center = regionCenters[b.regionId];
      if (center != null) {
        final pulse = math.sin(animationValue * 2 * math.pi) * 3.0;
        final bRadius = (AppSizes.bubbleDiameter / 2.0) + pulse;

        // Outer Glow Ring
        final auraPaint = Paint()
          ..color = AppColors.bubble.withValues(alpha: 0.25)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, bRadius + 6, auraPaint);

        // Mid Glow
        final glowPaint = Paint()
          ..color = AppColors.bubble.withValues(alpha: 0.5)
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, bRadius + 2, glowPaint);

        // Core Body
        final bubblePaint = Paint()
          ..color = AppColors.bubble
          ..style = PaintingStyle.fill;
        canvas.drawCircle(center, bRadius, bubblePaint);

        // Border
        final bubbleBorder = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0;
        canvas.drawCircle(center, bRadius, bubbleBorder);

        // Value inside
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
