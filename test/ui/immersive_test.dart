import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/immersive.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/ui/map/world_map.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G10: immersive full screen in every screen, the map under the camera cut-out, buttons inside the safe area.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(Immersive.reset);

  setUpAll(() async {
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  group('immersive mode is applied and re-applied', () {
    final modes = <String>[];

    setUp(() {
      modes.clear();
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemChrome.setEnabledSystemUIMode') modes.add(call.arguments as String);
        return null;
      });
    });

    tearDown(() {
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets('start() asks for immersiveSticky', (tester) async {
      await Immersive.start();
      expect(modes.last, 'SystemUiMode.immersiveSticky');
    });

    testWidgets('coming back to the app (for instance from a full-screen ad) applies it again', (tester) async {
      await Immersive.start();
      modes.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(modes, isNotEmpty);
      expect(modes.every((m) => m == 'SystemUiMode.immersiveSticky'), isTrue);
    });

    testWidgets('reapplyLater (called after every ad) applies it once the window has settled', (tester) async {
      await Immersive.start();
      modes.clear();
      Immersive.reapplyLater(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(modes, isEmpty);
      await tester.pump(const Duration(milliseconds: 300));
      expect(modes, ['SystemUiMode.immersiveSticky']);
    });
  });

  testWidgets('match screen: the map fills the whole screen, the bars with buttons keep out of a camera cut-out', (tester) async {
    tester.view.physicalSize = const Size(1280, 600);
    tester.view.devicePixelRatio = 1.0;
    // a punch-hole on the left short edge (landscape): 56 px of insets on the left, 24 px at the top
    tester.view.padding = const FakeViewPadding(left: 56, top: 24);
    tester.view.viewPadding = const FakeViewPadding(left: 56, top: 24);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
    });

    final c = MatchController(scenarioId: 's1_first_signal', difficulty: 'normal', seed: 5)..init();
    addTearDown(c.dispose);
    c.setSpeed(0);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // G11l: the map is the area between the top row and the info strip, edge to edge sideways (under the cut-out)
    final map = tester.getRect(find.byType(WorldMapWidget));
    expect(map.left, 0);
    expect(map.width, 1280);
    expect(map.top, tester.getRect(find.byKey(const Key('match_top_bar'))).bottom, reason: 'right under the top row');
    expect(map.top, 24 + 48);
    expect(map.bottom, lessThanOrEqualTo(tester.getRect(find.byKey(const Key('info_strip'))).top));

    // every button of the bottom bar starts to the right of the cut-out
    for (final key in ['btn_abilities', 'btn_world', 'btn_adversary']) {
      final r = tester.getRect(find.byKey(Key(key)));
      expect(r.left, greaterThanOrEqualTo(56), reason: key);
    }
    // the news bar (tappable) too
    expect(tester.getRect(find.byKey(const Key('btn_newslog'))).left, greaterThanOrEqualTo(56));
    // and the top bar content starts below the cut-out inset
    final topBar = tester.getRect(find.byKey(const Key('match_top_bar')));
    expect(topBar.top, greaterThanOrEqualTo(24));
    expect(topBar.left, greaterThanOrEqualTo(56));

    await tester.pumpWidget(const SizedBox());
  });
}
