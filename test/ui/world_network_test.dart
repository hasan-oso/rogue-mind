import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_network.dart';

void main() {
  final world = jsonDecode(File('data/regions.json').readAsStringSync()) as Map<String, dynamic>;
  final netJson = jsonDecode(File('data/network.json').readAsStringSync()) as Map<String, dynamic>;
  final geo = WorldGeometry.fromJson(world);
  final net = WorldNetwork.fromJson(netJson, geo);

  test('every fibre link and cable of data/network.json is built', () {
    expect(net.fibre.length, (netJson['fibre'] as List).length);
    expect(net.cables.length, (netJson['cables'] as List).length);
    expect(net.landings.length, net.cables.length * 2);
    expect(net.satellites.count, 3);
  });

  test('a cable starts at its landing A and ends at its landing B; pulses stay on the cable', () {
    for (final c in net.cables) {
      expect((c.pointAt(0) - c.landA).distance, lessThan(1.0), reason: c.id);
      expect((c.pointAt(0.99999) - c.landB).distance, lessThan(8.0), reason: c.id);
      for (var p = 0.0; p < 1.0; p += 0.1) {
        final pt = c.pointAt(p);
        expect(pt.dx, inInclusiveRange(0, WorldGeometry.size.width), reason: c.id);
        expect(pt.dy, inInclusiveRange(-60, WorldGeometry.size.height + 60), reason: c.id);
      }
    }
  });

  test('cables across the date line are drawn in two pieces that meet the map edges', () {
    final across = net.cables.where((c) => c.segments.length == 2).toList();
    expect(across.map((c) => c.id).toSet(), containsAll(['c04', 'c05']), reason: 'the two Pacific cables');
    for (final c in net.cables.where((c) => c.segments.length == 1)) {
      // a one-piece cable never spans more than half the map
      expect((c.landA.dx - c.landB.dx).abs(), lessThanOrEqualTo(WorldGeometry.size.width / 2), reason: c.id);
    }
    for (final c in across) {
      final first = c.segments.first.computeMetrics().first;
      final second = c.segments.last.computeMetrics().first;
      final end1 = first.getTangentForOffset(first.length)!.position;
      final start2 = second.getTangentForOffset(0)!.position;
      expect((end1.dx == 0 && start2.dx == WorldGeometry.size.width) || (end1.dx == WorldGeometry.size.width && start2.dx == 0), isTrue,
          reason: c.id);
      expect((end1.dy - start2.dy).abs(), lessThan(0.01), reason: 'the two pieces meet at the same height');
    }
  });

  test('satellites move along the sine track and wrap around the map', () {
    final s = net.satellites;
    final a = s.positionAt(0, 0);
    final b = s.positionAt(0, s.periodSec / 4);
    expect(b.dx, greaterThan(a.dx));
    final wrapped = s.positionAt(0, s.periodSec);
    expect((wrapped - a).distance, lessThan(0.001), reason: 'one period brings it back');
    for (var t = 0.0; t < s.periodSec; t += 3) {
      for (var i = 0; i < s.count; i++) {
        final p = s.positionAt(i, t);
        expect(p.dx, inInclusiveRange(0, WorldGeometry.size.width));
        expect(p.dy, inInclusiveRange(WorldGeometry.project(0, s.amplitudeDeg).dy - 1, WorldGeometry.project(0, -s.amplitudeDeg).dy + 1));
      }
    }
  });

  test('network data is cached per data object', () {
    expect(identical(WorldNetwork.fromJson(netJson, geo), net), isTrue);
  });
}
