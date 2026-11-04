import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:engine/engine.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_painter.dart';

void main() {
  testWidgets('World map headless render benchmark (100 passes, static + animated layers)', (tester) async {
    final world = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
    final regionsList = (world['regions'] as List)
        .map((r) => RegionState.fromJson(r as Map<String, dynamic>))
        .toList();
    for (var i = 0; i < regionsList.length; i++) {
      regionsList[i].isRevealed = i.isEven;
    }

    final geo = WorldGeometry.fromJson(world);
    final bubbles = [
      Bubble(id: 'b1', regionId: regionsList.first.id, isAlert: false, value: 5, remainingDays: 4),
      Bubble(id: 'b2', regionId: regionsList[5].id, isAlert: true, value: 4, remainingDays: 6),
    ];

    final animation = AnimationController(vsync: const TestVSync(), duration: const Duration(seconds: 3))..value = 0.5;
    addTearDown(animation.dispose);

    final labels = WorldLabelCache();
    final staticPainter = WorldStaticPainter(
      geometry: geo,
      regions: regionsList,
      selectedRegionId: regionsList.first.id,
      lang: 'en',
      textDirection: TextDirection.ltr,
      labels: labels,
    );
    final dynamicPainter = WorldDynamicPainter(
      geometry: geo,
      regions: regionsList,
      bubbles: bubbles,
      selectedRegionId: regionsList.first.id,
      role: 'rescuer',
      animation: animation,
    );
    final size = WorldGeometry.size;

    // Warm up (lays out the labels once)
    staticPainter.paint(Canvas(ui.PictureRecorder()), size);

    // The animated layer is what repaints every frame; the static layer repaints once per simulated day.
    final stopwatch = Stopwatch()..start();
    const iterations = 100;
    for (var i = 0; i < iterations; i++) {
      final rec = ui.PictureRecorder();
      final cvs = Canvas(rec);
      dynamicPainter.paint(cvs, size);
      rec.endRecording();
    }
    stopwatch.stop();
    final dynMs = stopwatch.elapsedMicroseconds / iterations / 1000.0;

    stopwatch
      ..reset()
      ..start();
    for (var i = 0; i < iterations; i++) {
      final rec = ui.PictureRecorder();
      final cvs = Canvas(rec);
      staticPainter.paint(cvs, size);
      rec.endRecording();
    }
    stopwatch.stop();
    final staticMs = stopwatch.elapsedMicroseconds / iterations / 1000.0;

    // ignore: avoid_print
    print('WorldMap Benchmark: animated layer avg ${dynMs.toStringAsFixed(3)} ms/frame, '
        'static layer avg ${staticMs.toStringAsFixed(3)} ms/repaint ($iterations passes each).');

    // 60 FPS frame budget is 16.6 ms; the per-frame animated layer must stay far below it.
    expect(dynMs, lessThan(8.0));
    expect(staticMs, lessThan(40.0));
    expect(regionsList.length, inInclusiveRange(36, 48));
  });
}
