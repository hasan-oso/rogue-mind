import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/sizes.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/ui/lesson/lesson.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/map/world_map.dart';

import 'lesson_test_util.dart';

/// G12b: on a phone every element a lesson asks the player to tap has a touch area of at least 48 dp; the first bubble is drawn twice
/// as big and takes a tap anywhere within 24 dp of its centre; the opening map zoom of the real route is walked at three screen heights
/// (450, 540, 720).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
    await GameRepository.instance.loadAll();
  });

  const sizes = [Size(800, 450), Size(1140, 540), Size(1280, 720)];

  for (final kind in LearnLesson.values) {
    for (final size in sizes) {
      testWidgets('${kind.name} lesson at ${size.width.toInt()} x ${size.height.toInt()}: every tapped element has a touch area of 48 dp or more', (tester) async {
        final d = LessonDriver(tester, kind);
        await d.start(size: size, introZoom: true);
        await tester.pump(const Duration(seconds: 3)); // the opening zoom of the map (2.6 s) settles
        var actions = 0;
        var guard = 0;
        while (!d.lesson.closing && guard++ < 60) {
          await d.waitShown();
          if (d.lesson.closing) break;
          final id = d.stepId;
          if (d.step.isAction) {
            actions++;
            final shapes = d.shapes();
            expect(shapes, isNotEmpty, reason: id);
            // a_speed lights the day counter beside the x1 button for context: only x1 is tapped
            // the first lit element is the one tapped (the ones after it are context: the day counter, the three bars); a drag uses both
            for (final s in id == 'a_speed' ? [shapes[1]] : (id == 'r_drag' ? shapes : [shapes.first])) {
              expect(s.touch.width, greaterThanOrEqualTo(AppSizes.minTouch - 0.5), reason: '$id: touch width ${s.touch.width} at $size');
              expect(s.touch.height, greaterThanOrEqualTo(AppSizes.minTouch - 0.5), reason: '$id: touch height ${s.touch.height} at $size');
              expect(s.bounds.width, greaterThanOrEqualTo(AppSizes.minTouch - 0.5), reason: '$id: lit width');
            }
            if (id == 'a_bubble') {
              // the first bubble: twice as big, and a tap 20 dp off its centre (inside the 24 dp zone) collects it
              expect(tester.widget<WorldMapWidget>(find.byType(WorldMapWidget)).bubbleScale, 2.0);
              final before = d.c.state.bubbles.length;
              expect(before, greaterThan(0));
              await tester.tapAt(shapes.first.touch.center + const Offset(20, 0));
              await d.frame();
              expect(d.c.state.bubbles.length, lessThan(before), reason: 'a tap 20 dp from the bubble collects it');
              continue;
            }
            await d.act();
          } else {
            await d.gotIt();
          }
        }
        expect(actions, greaterThanOrEqualTo(8), reason: 'the lesson has its action steps');
        await d.leave();
      });
    }
  }
}
