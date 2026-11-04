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
    final w = WorldGeometry.size.width;
    final across = <String>{};
    for (final c in net.cables) {
      // every piece is a continuous arc: where one piece ends at a map edge the next one starts at the opposite edge
      for (var i = 0; i < c.segments.length - 1; i++) {
        final m1 = c.segments[i].computeMetrics().first;
        final m2 = c.segments[i + 1].computeMetrics().first;
        final end1 = m1.getTangentForOffset(m1.length)!.position;
        final start2 = m2.getTangentForOffset(0)!.position;
        if ((end1 - start2).distance > 0.5) {
          across.add(c.id);
          expect((end1.dx == 0 && start2.dx == w) || (end1.dx == w && start2.dx == 0), isTrue, reason: '${c.id} piece $i');
          expect((end1.dy - start2.dy).abs(), lessThan(0.01), reason: 'the two pieces meet at the same height');
        }
      }
    }
    expect(across, containsAll(['c04', 'c05']), reason: 'the two Pacific cables');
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

  test('cables with sea waypoints pass through them (G11c: no cable crosses land)', () {
    final withVia = (netJson['cables'] as List).cast<Map<String, dynamic>>().where((c) => c['via'] != null).toList();
    expect(withVia.length, greaterThan(10));
    for (final c in withVia) {
      final cable = net.cables.firstWhere((x) => x.id == c['id']);
      for (final v in (c['via'] as List).cast<List>()) {
        final p = WorldGeometry.project((v[0] as num).toDouble(), (v[1] as num).toDouble());
        var best = double.infinity;
        for (final seg in cable.segments) {
          final m = seg.computeMetrics().first;
          for (var d = 0.0; d <= m.length; d += 1.0) {
            best = best < (m.getTangentForOffset(d)!.position - p).distance ? best : (m.getTangentForOffset(d)!.position - p).distance;
          }
        }
        expect(best, lessThan(2.0), reason: '${cable.id} must pass its waypoint');
      }
    }
  });

  test('network data is cached per data object', () {
    expect(identical(WorldNetwork.fromJson(netJson, geo), net), isTrue);
  });
}
