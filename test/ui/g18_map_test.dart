import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/ui/map/world_geometry.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/map/world_map.dart';

/// G18 (the owner's phone, 2280 x 1080): a pinch outwards used to carry the map under its smallest zoom, leaving a small picture in the
/// corner with an empty sea around it. The map never goes under the fitted zoom and the view never leaves the map.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await GameRepository.instance.loadAll();
    WorldImage.enabled = false;
  });

  for (final (w, h) in [(1158.0, 416.0), (800.0, 300.0), (1280.0, 440.0)]) {
    testWidgets('a hard pinch out never takes the map under the fitted zoom (${w.toInt()} x ${h.toInt()})', (tester) async {
      tester.view.physicalSize = Size(w, h);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SizedBox(width: w, height: h, child: WorldMapWidget(regions: const [], worldData: GameRepository.instance.regionsRaw, role: 'rogue_ai', bubbles: const [])))));
      await tester.pump();
      final ctl = tester.widget<InteractiveViewer>(find.byType(InteractiveViewer)).transformationController!;
      final map = WorldGeometry.size;
      final cover = (w / map.width) > (h / map.height) ? w / map.width : h / map.height;
      final c = Offset(w / 2, h / 2);
      for (final spread in [200.0, 90.0]) {
        final g1 = await tester.startGesture(c + Offset(-spread, 0), pointer: 1);
        final g2 = await tester.startGesture(c + Offset(spread, 0), pointer: 2);
        for (var i = 1; i <= 12; i++) {
          await g1.moveTo(c + Offset(-spread + spread / 12 * i * 0.95, 0));
          await g2.moveTo(c + Offset(spread - spread / 12 * i * 0.95, 0));
          await tester.pump(const Duration(milliseconds: 16));
          expect(ctl.value.entry(0, 0), greaterThanOrEqualTo(cover - 1e-6), reason: 'during the gesture');
        }
        await g1.up();
        await g2.up();
        await tester.pump(const Duration(seconds: 1));
      }
      final s = ctl.value.entry(0, 0);
      expect(s, closeTo(cover, 1e-3), reason: 'back at the fitted zoom');
      expect(ctl.value.entry(0, 3), lessThanOrEqualTo(1e-6));
      expect(ctl.value.entry(1, 3), lessThanOrEqualTo(1e-6));
      expect(ctl.value.entry(0, 3) + map.width * s, greaterThanOrEqualTo(w - 1e-6), reason: 'the map reaches the right edge');
      expect(ctl.value.entry(1, 3) + map.height * s, greaterThanOrEqualTo(h - 1e-6), reason: 'the map reaches the bottom edge');
    });
  }
}
