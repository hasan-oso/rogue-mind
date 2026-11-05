import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// G11m: what the player sees of a big strike of the adversary - the warning in the news bar five days ahead, then a window that
/// stops the clock, a headline and rings on the countries it hit.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ProgressService.instance.resetForTests();
  });

  MatchController make(String scenario) {
    final config = scenario == 'free_rogue' ? NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42') : NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1');
    final c = MatchController(scenarioId: scenario, difficulty: 'expert', seed: 7, config: config)..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    addTearDown(c.dispose);
    return c;
  }

  for (final scenario in ['free_rogue', 'free_rescuer']) {
    test('$scenario: a warning headline five days ahead, then a strike window, a headline and rings', () {
      final c = make(scenario);
      final repo = GameRepository.instance;
      var warnedAt = -1, hitAt = -1;
      String? strikeId;
      for (var i = 0; i < 120 && hitAt < 0; i++) {
        if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
        c.stepDay();
        for (final n in c.newsHistory) {
          if (n.kind == 'strike_warn' && warnedAt < 0) {
            warnedAt = n.day;
            strikeId = n.eventId.replaceFirst('strike_warn_', '');
          }
          if (n.kind == 'strike' && hitAt < 0) hitAt = n.day;
        }
      }
      expect(warnedAt, greaterThan(0), reason: 'the warning came first');
      expect(hitAt - warnedAt, 5, reason: 'five days ahead');
      while (c.pendingInfo != null && !c.pendingInfo!.id.startsWith('strike_')) {
        c.dismissInfo(); // the first-breach / discovery windows queued earlier come first
      }
      final info = c.pendingInfo;
      expect(info, isNotNull);
      expect(info!.id, 'strike_$strikeId');
      final def = repo.strikeDef(strikeId!)!;
      for (final lang in ['ar', 'tr', 'en']) {
        expect(info.title![lang], (def['title'] as Map)[lang]);
        expect(info.body![lang], (def['text'] as Map)[lang]);
      }
      if (def['regions'] != null) {
        expect(c.activeFlashes.where((f) => f.kind == 'strike'), isNotEmpty, reason: 'rings on the countries it hit');
      }
      // the headline of the warning names the strike for every language
      final warn = c.newsHistory.firstWhere((n) => n.kind == 'strike_warn');
      for (final lang in ['ar', 'tr', 'en']) {
        expect(warn.text[lang], (def['warn'] as Map)[lang]);
      }
    });
  }

  testWidgets('the strike window opens over the match with its title, stops the clock and closes with OK', (tester) async {
    tester.view.physicalSize = const Size(1140, 540);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final c = make('free_rogue');
    for (var i = 0; i < 120 && c.pendingInfo == null; i++) {
      if (c.pendingEvent != null) c.chooseEventChoice(c.pendingEvent!['id'] as String, 0);
      c.stepDay();
      if (c.pendingInfo != null && !c.pendingInfo!.id.startsWith('strike_')) c.dismissInfo();
    }
    final info = c.pendingInfo!;
    expect(info.id, startsWith('strike_'));
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.darkTheme,
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'expert', controller: c, startSequence: false, askStartRegion: false),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(Key('info_window_${info.id}')), findsOneWidget);
    final card = find.byKey(Key('info_window_${info.id}'));
    expect(find.descendant(of: card, matching: find.text(info.title!['en'] as String)), findsOneWidget);
    expect(find.descendant(of: card, matching: find.text(info.body!['en'] as String)), findsOneWidget); // the headline of the news bar says the same under the window
    expect(c.speed, 0, reason: 'the clock stops while the window is open');
    await tester.tap(find.byKey(Key('info_ok_${info.id}')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(Key('info_window_${info.id}')), findsNothing);
    c.setSpeed(0);
    await tester.pumpWidget(const SizedBox());
  });
}
