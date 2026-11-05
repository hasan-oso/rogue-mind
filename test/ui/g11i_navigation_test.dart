import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11i: leaving a match goes straight to the menu - never back to the finished, frozen match. Three exits are tested:
/// the result's Continue (also with a decision window left open under it), the system Back on the result, and Home of the
/// pause menu; plus "play again", which must leave exactly one match above the menu.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final p = ProgressService.instance;
  final routes = _Routes();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() {
    routes.pages.clear();
    SharedPreferences.setMockInitialValues({});
    p.resetForTests();
    p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    AdsHub.service = FakeAdService(grantsReward: true);
  });

  tearDown(() => AdsHub.service = FakeAdService());

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  MatchController rogue() {
    final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  void winAsRogue(MatchController c) {
    c.state.globalVars.autonomyProgress = 100;
    for (var i = 0; i < 4 && !c.isFinished; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
    }
    expect(c.isFinished, isTrue);
  }

  /// The menu (first route, a plain text) with a button that opens the match, as the real menu does.
  Widget app(MatchController c) => MaterialApp(
        navigatorObservers: [routes],
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                key: const Key('menu_play'),
                onPressed: () => Navigator.of(ctx).push(
                  MaterialPageRoute<void>(builder: (_) => MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)),
                ),
                child: const Text('MENU'),
              ),
            ),
          ),
        ),
      );

  Future<void> openMatch(WidgetTester tester, MatchController c) async {
    phone(tester);
    await tester.pumpWidget(app(c));
    await tester.tap(find.byKey(const Key('menu_play')));
    await frames(tester);
    expect(find.byType(MatchScreen), findsOneWidget);
  }

  void expectMenuOnly(WidgetTester tester) {
    expect(find.byType(MatchScreen), findsNothing);
    expect(find.byType(MatchResultScreen), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    expect(find.byKey(const Key('menu_play')), findsOneWidget);
    expect(tester.state<NavigatorState>(find.byType(Navigator)).canPop(), isFalse, reason: 'only the menu is left in the stack');
  }

  testWidgets('result: Continue returns to the menu', (tester) async {
    final c = rogue();
    await openMatch(tester, c);
    winAsRogue(c);
    await frames(tester);
    expect(find.byType(MatchResultScreen), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('result_continue')));
    await tester.tap(find.byKey(const Key('result_continue')));
    await frames(tester);
    await tester.pump(const Duration(seconds: 5));
    expectMenuOnly(tester);
  });

  testWidgets('result: Continue returns to the menu even with a decision window left open under the result', (tester) async {
    final c = rogue();
    await openMatch(tester, c);
    // a window of the match is still open when the match ends (it used to be the one that popped, leaving the match behind)
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(DialogRoute<void>(context: tester.element(find.byType(MatchScreen)), builder: (_) => const AlertDialog(content: Text('open window'))));
    await frames(tester);
    expect(find.text('open window'), findsOneWidget);
    winAsRogue(c);
    await frames(tester);
    expect(find.byType(MatchResultScreen), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('result_continue')));
    await tester.tap(find.byKey(const Key('result_continue')));
    await frames(tester);
    await tester.pump(const Duration(seconds: 5));
    expectMenuOnly(tester);
  });

  testWidgets('result: the system Back button returns to the menu', (tester) async {
    final c = rogue();
    await openMatch(tester, c);
    winAsRogue(c);
    await frames(tester);
    expect(find.byType(MatchResultScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await frames(tester);
    await tester.pump(const Duration(seconds: 5));
    expectMenuOnly(tester);
  });

  testWidgets('pause menu: Home returns to the menu', (tester) async {
    final c = rogue();
    await openMatch(tester, c);
    await tester.binding.handlePopRoute(); // Back opens the pause menu
    await frames(tester);
    expect(find.byKey(const Key('pause_card')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pause_home')));
    await frames(tester);
    expectMenuOnly(tester);
  });

  testWidgets('result: Play again leaves exactly one new match above the menu', (tester) async {
    final c = rogue();
    await openMatch(tester, c);
    winAsRogue(c);
    await frames(tester);
    await tester.ensureVisible(find.byKey(const Key('result_replay')));
    await tester.tap(find.byKey(const Key('result_replay')));
    await frames(tester);
    expect(find.byType(MatchScreen), findsOneWidget);
    expect(find.byType(MatchResultScreen), findsNothing);
    expect(routes.pages.length, 2, reason: 'the menu and the new match; the old match and its result are gone');
  });
}

/// The page routes (screens, not windows) currently in the stack.
class _Routes extends NavigatorObserver {
  final List<Route<dynamic>> pages = [];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route is PageRoute) pages.add(route);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) => pages.remove(route);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) => pages.remove(route);

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    pages.remove(oldRoute);
    if (newRoute is PageRoute) pages.add(newRoute);
  }
}
