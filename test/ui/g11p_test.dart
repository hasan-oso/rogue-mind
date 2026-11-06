import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/points_scale.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';

/// G11p: the isolation card of a country says why it costs what it costs: a country known to be infected is justified (a third of
/// the panic, a share of the points, no rebellion); a healthy one is preventive (the full price).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  MatchController rescuer() {
    final c = MatchController(
      scenarioId: 'free_rescuer',
      difficulty: 'normal',
      seed: 4,
      config: NewGameConfig(role: 'rescuer', aiName: 'الهيئة'),
    )..init();
    c.setSpeed(0);
    c.chooseStartRegion('amavi');
    c.setSpeed(0);
    return c;
  }

  Widget host(MatchController c, String lang, String id) => MaterialApp(
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: SingleChildScrollView(child: CountryCuts(controller: c, regionId: id))),
      );

  for (final lang in ['ar', 'en', 'tr']) {
    testWidgets('the country cuts say justified for a known infected country and preventive for a healthy one ($lang)', (tester) async {
      final c = rescuer();
      addTearDown(c.dispose);
      final id = c.state.regions.values.firstWhere((r) => r.id != 'amavi').id;
      final r = c.state.regions[id]!;
      r.isRevealed = false;
      r.aiPresence = 0;
      await tester.pumpWidget(host(c, lang, id));
      expect(find.byKey(const Key('country_cut_preventive')), findsOneWidget);
      expect(find.byKey(const Key('country_cut_justified')), findsNothing);
      final fullCost = c.isolationQuote(regionId: id, channel: 'fibre').payment;
      expect(fullCost, greaterThan(0));

      r.isRevealed = true;
      r.aiPresence = 30;
      await tester.pumpWidget(host(c, lang, id));
      await tester.pump();
      expect(find.byKey(const Key('country_cut_justified')), findsOneWidget);
      expect(find.byKey(const Key('country_cut_preventive')), findsNothing);
      expect(c.isolationQuote(regionId: id, channel: 'fibre').payment, lessThan(fullCost), reason: 'a justified cut pays less (half) of the one-time sum');
      expect(c.countryJustified(id), isTrue);
    });
  }

  test('G12: no lab text shows the raw {pts} marker in any language (the permanent lab)', () {
    final repo = GameRepository.instance;
    var checked = 0;
    for (final o in repo.labFeatures) {
      for (final lang in ['ar', 'en', 'tr']) {
        for (final role in ['rogue_ai', 'rescuer']) {
          final text = PointsScale.fillLab(((o['description'] as Map)[lang] ?? '').toString(), o, role);
          expect(text.contains('{pts}'), isFalse, reason: '${o['id']} $lang $role');
          checked++;
        }
      }
    }
    expect(checked, greaterThan(0));
  });
}
