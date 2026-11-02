import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engine/engine.dart';
import 'package:zerooversight/ui/map/hex_painter.dart';

void main() {
  testWidgets('HexMapPainter headless render benchmark (100 passes)', (tester) async {
    final regionsJson = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
    final regionsList = (regionsJson['regions'] as List)
        .map((r) => RegionState.fromJson(r as Map<String, dynamic>))
        .toList();
    final linksList = (regionsJson['links'] as List).cast<Map<String, dynamic>>();

    final continentColors = <String, Color>{
      'auren': const Color(0xFF2C3E50),
      'boreas': const Color(0xFF1ABC9C),
      'solara': const Color(0xFFE67E22),
      'thalassia': const Color(0xFF3498DB),
      'meridia': const Color(0xFF9B59B6),
    };

    final bubbles = [
      Bubble(id: 'b1', regionId: regionsList.first.id, isAlert: false, value: 5, remainingDays: 4),
      Bubble(id: 'b2', regionId: regionsList[5].id, isAlert: true, value: 4, remainingDays: 6),
    ];

    final painter = HexMapPainter(
      regions: regionsList,
      links: linksList,
      continentColors: continentColors,
      radius: 42.0,
      origin: const Offset(80.0, 60.0),
      selectedRegionId: regionsList.first.id,
      role: 'rescuer',
      bubbles: bubbles,
      animationValue: 0.5,
    );

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    const size = Size(900.0, 750.0);

    // Warm up
    painter.paint(canvas, size);

    // Benchmark 100 passes
    final stopwatch = Stopwatch()..start();
    const iterations = 100;
    for (var i = 0; i < iterations; i++) {
      final rec = ui.PictureRecorder();
      final cvs = Canvas(rec);
      painter.paint(cvs, size);
      rec.endRecording();
    }
    stopwatch.stop();

    final avgMicroseconds = stopwatch.elapsedMicroseconds / iterations;
    final avgMilliseconds = avgMicroseconds / 1000.0;

    // ignore: avoid_print
    print('HexMapPainter Benchmark: $iterations passes in ${stopwatch.elapsedMilliseconds} ms '
        '(avg: ${avgMilliseconds.toStringAsFixed(3)} ms/frame).');

    // 60 FPS frame budget is 16.6ms. Painter should be well under 5ms headless.
    expect(avgMilliseconds, lessThan(16.0));
    expect(regionsList.length, inInclusiveRange(36, 48));
  });
}

