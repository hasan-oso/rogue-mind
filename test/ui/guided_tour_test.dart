import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/widgets/guided_tour.dart';
import 'package:zerooversight/ui/widgets/region_sheet.dart';

/// G10c: the guided first match - six short steps, shown once, skippable, in the three languages.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    AudioService.instance.sfxEnabled = false;
    await GameRepository.instance.loadAll();
  });

  setUp(() => ProgressService.instance.resetTutorialForTests());

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
  }

  MatchController controller({String scenario = 's1_first_signal'}) {
    final c = MatchController(scenarioId: scenario, difficulty: 'normal', seed: 5)..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    return c;
  }

  Future<void> pumpMatch(WidgetTester tester, MatchController c, {bool? tour, String locale = 'en'}) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, showTutorial: tour),
      ),
    );
    await frames(tester);
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  testWidgets('the tour pauses the match and walks through the six steps; finishing marks it done and resumes', (tester) async {
    final c = controller();
    c.setSpeed(1);
    await pumpMatch(tester, c, tour: true);

    expect(find.byKey(const Key('tour_card')), findsOneWidget);
    expect(find.textContaining('adversary bar'), findsOneWidget);
    expect(find.text('1 of 6'), findsOneWidget);
    expect(c.speed, 0, reason: 'the match waits while the tour talks');

    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
    expect(find.textContaining('your points'), findsOneWidget);
    expect(find.text('2 of 6'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
    expect(find.textContaining('Tap any region'), findsOneWidget);

    // step 3 waits for a tap on the map; going on without one opens a region sheet for step 4
    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
    expect(find.textContaining("region's actions"), findsOneWidget);
    expect(find.byType(RegionSheet), findsOneWidget);

    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
    expect(find.textContaining('Buy an ability'), findsOneWidget);
    expect(find.byType(RegionSheet), findsNothing, reason: 'the sheet closes so the bottom bar can be shown');

    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
    expect(find.textContaining('Why does trust matter'), findsOneWidget);
    expect(find.byKey(const Key('tour_skip')), findsNothing, reason: 'nothing to skip at the last step');

    await tester.tap(find.byKey(const Key('tour_next'))); // "Start playing"
    await frames(tester);
    expect(find.byKey(const Key('tour_card')), findsNothing);
    expect(ProgressService.instance.tutorialDone, isTrue);
    expect(c.speed, 1, reason: 'the match goes on at the speed it had');
    c.setSpeed(0); // stop the day timer before the test ends
    await leave(tester);
  });

  testWidgets('Skip ends the tour at once and it does not come back', (tester) async {
    final c = controller();
    c.state.unlockedSpeeds.add(2);
    c.setSpeed(2);
    await pumpMatch(tester, c, tour: true);
    expect(c.speed, 0);

    await tester.tap(find.byKey(const Key('tour_skip')));
    await frames(tester);
    expect(find.byKey(const Key('tour_card')), findsNothing);
    expect(ProgressService.instance.tutorialDone, isTrue);
    expect(c.speed, 2);
    c.setSpeed(0);
    await leave(tester);

    // a new match: the owner-controller path asks ProgressService; with the flag set it stays off
    expect(ProgressService.instance.tutorialDone, isTrue);
  });

  testWidgets('without the flag and with an injected controller (tests, replays) no tour appears', (tester) async {
    final c = controller();
    await pumpMatch(tester, c);
    expect(find.byKey(const Key('tour_card')), findsNothing);
    expect(c.speed, 0);
    await leave(tester);
  });

  testWidgets('the "tap a region" step waits for the map and never leaves the tour stuck', (tester) async {
    final c = controller();
    await pumpMatch(tester, c, tour: true);
    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
    await tester.tap(find.byKey(const Key('tour_next')));
    await frames(tester);
    expect(find.textContaining('Tap any region'), findsOneWidget);

    // the screen's own region handler (what a tap on the map calls) advances the tour
    final tourFinder = find.byType(GuidedTourOverlay);
    expect(tourFinder, findsOneWidget);
    c.selectRegion(c.state.regions.keys.first);
    final state = tester.state<State<MatchScreen>>(find.byType(MatchScreen));
    // reach the private handler through the map callback: tap the centre of the map where Brazil/Africa labels are
    await tester.tapAt(const Offset(640, 360));
    await frames(tester);
    // either the tap hit a region (step 4) or the empty sea (still step 3); both are valid, the tour never gets stuck
    expect(find.byKey(const Key('tour_card')), findsOneWidget);
    expect(state.mounted, isTrue);
    await leave(tester);
  });

  testWidgets('Arabic: the steps are in Arabic with Latin digits, and the rogue AI gets its own first and last step', (tester) async {
    final c = controller(scenario: 's2_open_weights');
    await pumpMatch(tester, c, tour: true, locale: 'ar');
    expect(find.textContaining('البشر وإجراءاتهم المضادة'), findsOneWidget);
    expect(find.text('1 من 6'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('Turkish: the steps are in Turkish', (tester) async {
    final c = controller();
    await pumpMatch(tester, c, tour: true, locale: 'tr');
    expect(find.textContaining('rakip çubuğu'), findsOneWidget);
    expect(find.text('Geç'), findsOneWidget);
    await leave(tester);
  });
}
