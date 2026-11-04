import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_painter.dart';

/// G10e: two levels of detail, cached paths, shared paints. The costs are printed so docs/PERF.md can quote them.
void main() {
  late Map<String, dynamic> world;
  late WorldGeometry geo;
  late List<RegionState> regions;

  setUpAll(() {
    world = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
    geo = WorldGeometry.fromJson(world);
    regions = (world['regions'] as List).map((r) => RegionState.fromJson(r as Map<String, dynamic>)).toList();
    for (var i = 0; i < regions.length; i++) {
      regions[i].isRevealed = i.isEven;
      regions[i].aiPresence = (i * 7 % 60).toDouble();
    }
  });

  test('the coarse outlines have far fewer vertices and the same bounds (within the tolerance)', () {
    expect(geo.coarseVertexCount, lessThan(geo.fineVertexCount * 0.6));
    for (final r in geo.regions.values) {
      final fine = r.path.getBounds();
      final coarse = r.coarsePath.getBounds();
      const tol = WorldGeometry.coarseTolerance + 0.01;
      expect((fine.left - coarse.left).abs(), lessThanOrEqualTo(tol), reason: r.id);
      expect((fine.right - coarse.right).abs(), lessThanOrEqualTo(tol), reason: r.id);
      expect((fine.top - coarse.top).abs(), lessThanOrEqualTo(tol), reason: r.id);
      expect((fine.bottom - coarse.bottom).abs(), lessThanOrEqualTo(tol), reason: r.id);
    }
  });

  test('every region centroid stays inside or near its coarse outline (labels stay on the right country)', () {
    for (final r in geo.regions.values) {
      final inside = r.coarsePath.contains(r.centroid) || r.path.contains(r.centroid);
      final near = r.coarsePath.getBounds().inflate(WorldGeometry.coarseTolerance).contains(r.centroid);
      expect(inside || near, isTrue, reason: r.id);
    }
  });

  test('Douglas-Peucker keeps a ring closed and never drops below 3 points', () {
    final ring = [const Offset(0, 0), const Offset(10, 0.1), const Offset(20, 0), const Offset(20, 20), const Offset(0, 0)];
    final out = WorldGeometry.simplify(ring, 5.0);
    expect(out.length, inInclusiveRange(3, ring.length));
    expect(out.first, ring.first);
    expect(out.last, ring.last);
  });

  test('geometry is built once: the same objects come back for the same data', () {
    expect(identical(WorldGeometry.fromJson(world), geo), isTrue);
    final r = geo.regions.values.first;
    expect(identical(r.pathFor(MapDetail.fine), r.path), isTrue);
    expect(identical(r.pathFor(MapDetail.coarse), r.coarsePath), isTrue);
  });

  test('every sea route has its dash phases pre-built, land routes have none', () {
    final sea = geo.routes.where((r) => r.sea).toList();
    expect(sea, isNotEmpty);
    for (final r in sea) {
      expect(r.dashPhases.length, WorldRoute.dashPhaseCount);
    }
    for (final r in geo.routes.where((r) => !r.sea)) {
      expect(r.dashPhases, isEmpty);
    }
  });

  testWidgets('record cost per layer (printed for docs/PERF.md); the camera-frame layers stay far below a 16.6 ms frame', (tester) async {
    final size = WorldGeometry.size;
    final labels = WorldLabelCache();
    final animation = AnimationController(vsync: const TestVSync(), duration: const Duration(seconds: 3))..value = 0.5;
    addTearDown(animation.dispose);
    final bubbles = [Bubble(id: 'b1', regionId: regions.first.id, isAlert: false, value: 5, remainingDays: 4)];

    double avg(void Function(Canvas) draw, {int n = 200}) {
      draw(Canvas(ui.PictureRecorder())); // warm up (label layout)
      final sw = Stopwatch()..start();
      for (var i = 0; i < n; i++) {
        final rec = ui.PictureRecorder();
        draw(Canvas(rec));
        rec.endRecording().dispose();
      }
      return sw.elapsedMicroseconds / n / 1000.0;
    }

    final fine = avg((c) => paintWorldTerrain(c, size, geometry: geo, regions: regions, selectedRegionId: null, detail: MapDetail.fine));
    final coarse = avg((c) => paintWorldTerrain(c, size, geometry: geo, regions: regions, selectedRegionId: null, detail: MapDetail.coarse));
    final markers = avg((c) => paintWorldMarkers(c, geometry: geo, regions: regions, lang: 'en', textDirection: TextDirection.ltr, labels: labels, zoomedIn: false));
    final markersMoving = avg((c) => paintWorldMarkers(c, geometry: geo, regions: regions, lang: 'en', textDirection: TextDirection.ltr, labels: labels, zoomedIn: false, withGauges: false));
    final dynamic = WorldDynamicPainter(geometry: geo, regions: regions, bubbles: bubbles, selectedRegionId: regions.first.id, role: 'rescuer', animation: animation);
    final animated = avg((c) => dynamic.paint(c, size));

    // ignore: avoid_print
    print('G10e record cost (ms): terrain fine ${fine.toStringAsFixed(3)}, terrain coarse ${coarse.toStringAsFixed(3)}, '
        'markers ${markers.toStringAsFixed(3)}, markers moving ${markersMoving.toStringAsFixed(3)}, animated layer ${animated.toStringAsFixed(3)}; '
        'vertices fine ${geo.fineVertexCount} / coarse ${geo.coarseVertexCount}');

    expect(coarse, lessThanOrEqualTo(fine * 1.05));
    expect(animated, lessThan(4.0));
    expect(markersMoving, lessThan(4.0));
  });
}
