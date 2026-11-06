import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';

/// G12: both roles read points on the same scale (tens, never hundreds): in a normal match no amount of points that the player can
/// read (the balance, every ability price, the ad bonus, the isolation payments) has more than three digits, and no number shown
/// on the control screen is a four-digit points figure.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  MatchController match(String role) {
    final c = MatchController(
      scenarioId: role == 'rescuer' ? 'free_rescuer' : 'free_rogue',
      difficulty: 'normal',
      seed: 3,
      config: role == 'rescuer' ? NewGameConfig(role: 'rescuer', aiTypeId: 'chat', aiName: 'Agency-1') : NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'),
    )..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    return c;
  }

  for (final role in ['rogue_ai', 'rescuer']) {
    test('a normal $role match: every points figure the player can read has at most three digits', () {
      final c = match(role);
      addTearDown(c.dispose);
      final abilities = GameRepository.instance.abilitiesForRole(role);
      var days = 0;
      var biggest = 0;
      var guard = 0;
      while (!c.isFinished && days < 240 && guard++ < 3000) {
        if (c.pendingEvent != null) {
          final n = (c.pendingEvent!['choices'] as List? ?? const []).length;
          for (var i = 0; i < (n == 0 ? 1 : n) && c.pendingEvent != null; i++) {
            c.chooseEventChoice(c.pendingEvent!['id'] as String, i);
          }
          if (c.pendingEvent != null) break;
          continue;
        }
        for (final b in c.state.bubbles.map((b) => b.id).toList()) {
          c.collectBubble(b);
        }
        for (final a in abilities) {
          if (!c.state.ownedAbilityIds.contains(a['id'])) {
            final before = c.state.ownedAbilityIds.length;
            c.buyAbility(a['id'] as String);
            if (c.state.ownedAbilityIds.length > before) break;
          }
        }
        c.stepDay();
        days = c.state.day;
        final shown = <int>[
          (c.state.globalVars.points * c.pointsScale).round(),
          c.shownPointsBoost,
          for (final a in abilities) (c.abilityCost(a['id'] as String) * c.pointsScale).round(),
        ];
        if (role == 'rescuer') {
          for (final k in (GameRepository.instance.regionsRaw['continents'] as List).cast<Map<String, dynamic>>()) {
            for (final ch in ['fibre', 'cable', 'sat']) {
              shown.add(c.isolationQuote(continent: k['id'] as String, channel: ch).payment);
            }
          }
        }
        for (final v in shown) {
          if (v > biggest) biggest = v;
          expect(v.abs() < 1000, isTrue, reason: '$role day $days: a points figure of $v');
        }
      }
      expect(days, greaterThan(20), reason: 'the match ran (ended: ${c.isFinished}, ${c.state.endReason})');
      expect(biggest, greaterThan(0));
    });
  }

  testWidgets('the control screen of the rescuer shows no four-digit number at any of its tabs', (tester) async {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final c = match('rescuer');
    addTearDown(c.dispose);
    c.state.globalVars.points = 400;
    for (var tab = 0; tab < 4; tab++) {
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.darkTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: ListenableBuilder(listenable: c, builder: (context, _) => ControlScreen(controller: c, initialTab: tab, onClose: () {}))),
      ));
      await tester.pump();
      for (final t in tester.widgetList<Text>(find.byType(Text))) {
        for (final m in RegExp(r'\d+').allMatches(t.data ?? '')) {
          expect(m.group(0)!.length <= 3, isTrue, reason: 'tab $tab shows "${t.data}"');
        }
      }
    }
  });
}
