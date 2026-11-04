import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/loading_screen.dart';

/// Kept in a file of its own: the loader reads real asset files, and a widget test that starts the same reads under fake
/// async leaves never-completing futures in the shared asset bundle.
void main() {
  testWidgets('the real start-up loader reads every icon and finishes', (tester) async {
    WorldImage.enabled = false; // no image decoding under fake async
    addTearDown(() => WorldImage.enabled = true);
    SharedPreferences.setMockInitialValues({});
    await tester.runAsync(() async {
      await StartupGate.defaultLoad();
    });
    for (final id in ['globe', 'r_res_1', 'g_res_5', 'satellite', 'type_network']) {
      expect(SvgIcons.cached(id), isNotNull, reason: id);
    }
  });
}
