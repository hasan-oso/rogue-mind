import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Flat-topped odd-q hexagonal grid math (DATA_SPEC §3, GAME_DESIGN §5).
abstract final class HexMath {
  static const double sqrt3 = 1.7320508075688772;

  /// Returns the center (x, y) of a hex at (col, row) for flat-topped odd-q grid.
  static Offset hexCenter({
    required int col,
    required int row,
    required double radius,
    Offset origin = Offset.zero,
  }) {
    final x = origin.dx + col * (1.5 * radius);
    final y = origin.dy + row * (sqrt3 * radius) + (col % 2 != 0 ? (sqrt3 / 2) * radius : 0.0);
    return Offset(x, y);
  }

  /// Returns the 6 vertices of a flat-topped hexagon.
  static List<Offset> hexVertices({
    required Offset center,
    required double radius,
  }) {
    final points = <Offset>[];
    for (var i = 0; i < 6; i++) {
      final angleRad = (math.pi / 3.0) * i;
      points.add(
        Offset(
          center.dx + radius * math.cos(angleRad),
          center.dy + radius * math.sin(angleRad),
        ),
      );
    }
    return points;
  }

  /// Creates a closed Path for a hexagon.
  static Path hexPath({
    required Offset center,
    required double radius,
  }) {
    final vertices = hexVertices(center: center, radius: radius);
    final path = Path()..moveTo(vertices.first.dx, vertices.first.dy);
    for (var i = 1; i < vertices.length; i++) {
      path.lineTo(vertices[i].dx, vertices[i].dy);
    }
    path.close();
    return path;
  }

  /// Checks if a point (x, y) is inside the flat-topped hexagon.
  static bool isPointInsideHex({
    required Offset point,
    required Offset center,
    required double radius,
  }) {
    final dx = (point.dx - center.dx).abs();
    final dy = (point.dy - center.dy).abs();
    if (dx > radius || dy > (sqrt3 / 2) * radius) return false;
    return (radius * 0.5 * radius - dx * 0.5 * radius - dy * (radius / sqrt3)) >= 0 ||
        (2 * (radius - dx) * (sqrt3 / 2) * radius >= dy * radius);
  }
}

