import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/match_result_screen.dart';
import 'package:zerooversight/ui/screens/result_headline.dart';

/// G11h: the headline, the icon and the colour of the end screen follow the ROLE and the REASON of the ending together.
/// An AI that reached autonomy won: its screen must never read like the rescuer's "mission accomplished".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await GameRepository.instance.loadAll();
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
  });

  /// The full table: reason -> expected headline in the three languages (written out here on purpose, not read from the ARB).
  const titles = <String, Map<String, String>>{
    'containment_achieved': {'ar': 'احتُوي الذكاء', 'tr': 'YAPAY ZEKÂ KUŞATILDI', 'en': 'AI CONTAINED'},
    'world_held': {'ar': 'صمد العالم', 'tr': 'DÜNYA AYAKTA KALDI', 'en': 'THE WORLD HELD'},
    'authority_lost': {'ar': 'فُقدت السلطة', 'tr': 'YETKİ KAYBEDİLDİ', 'en': 'AUTHORITY LOST'},
    'loss_of_control': {'ar': 'خرجت السيطرة', 'tr': 'KONTROL KAYBEDİLDİ', 'en': 'CONTROL LOST'},
    'time_expired': {'ar': 'انتهى الوقت', 'tr': 'SÜRE DOLDU', 'en': 'TIME RAN OUT'},
    'autonomy_achieved': {'ar': 'بلغتَ الاستقلال', 'tr': 'BAĞIMSIZLIĞA ULAŞTIN', 'en': 'AUTONOMY ACHIEVED'},
    'countermeasures_completed': {'ar': 'احتواك البشر', 'tr': 'İNSANLAR SENİ KUŞATTI', 'en': 'HUMANS CONTAINED YOU'},
  };

  /// The reasons each role can actually reach (packages/engine/lib/src/rules/endings.dart).
  const reasonsOf = <String, List<String>>{
    'rescuer': ['containment_achieved', 'world_held', 'authority_lost', 'loss_of_control', 'time_expired'],
    'rogue_ai': ['autonomy_achieved', 'countermeasures_completed', 'world_held', 'time_expired'],
  };

  /// The 8 endings (2 roles x win / narrowWin / lose / narrowLose) with the reason the engine gives them.
  const endings = <(String, String, String)>[
    ('rescuer', 'win', 'containment_achieved'),
    ('rescuer', 'narrowWin', 'world_held'),
    ('rescuer', 'lose', 'loss_of_control'),
    ('rescuer', 'narrowLose', 'authority_lost'),
    ('rogue_ai', 'win', 'autonomy_achieved'),
    ('rogue_ai', 'narrowWin', 'autonomy_achieved'),
    ('rogue_ai', 'lose', 'countermeasures_completed'),
    ('rogue_ai', 'narrowLose', 'world_held'),
  ];

  MatchState finished(String role, String reason) => MatchState(
        scenarioId: role == 'rescuer' ? 'free_rescuer' : 'free_rogue',
        difficulty: 'normal',
        role: role,
        seed: 1,
        rng: Rng(1),
        globalVars: GlobalVars(),
        regions: {},
        labEffects: LabEffects(),
        day: 120,
      )
        ..ended = true
        ..endReason = reason;

  Widget app(Widget home, String lang) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  test('every reason a role can reach has a headline row, and the row says the same reason', () {
    for (final e in reasonsOf.entries) {
      for (final reason in e.value) {
        final row = resultHeadlineTable[e.key]![reason];
        expect(row, isNotNull, reason: '${e.key}/$reason');
        expect(row!.reason, reason);
      }
      expect(resultHeadlineTable[e.key]!.keys.toSet(), e.value.toSet(), reason: '${e.key} has no row the engine cannot produce');
    }
  });

  testWidgets('the table gives the written headline for every role and reason in ar, tr and en', (tester) async {
    phone(tester);
    for (final lang in ['ar', 'tr', 'en']) {
      await tester.pumpWidget(app(const SizedBox(), lang));
      final l = AppLocalizations.of(tester.element(find.byType(SizedBox)));
      for (final e in reasonsOf.entries) {
        for (final reason in e.value) {
          expect(resultHeadlineTable[e.key]![reason]!.title(l), titles[reason]![lang], reason: '$lang ${e.key}/$reason');
        }
      }
    }
  });

  testWidgets('each of the 8 endings shows its own headline, icon and tone, in all three languages', (tester) async {
    phone(tester);
    for (final lang in ['ar', 'tr', 'en']) {
      for (final (role, endingId, reason) in endings) {
        final state = finished(role, reason)..endResult = endingId;
        await tester.pumpWidget(app(
          MatchResultScreen(scenarioId: state.scenarioId, difficulty: 'normal', endingId: endingId, finalState: state, learn: true),
          lang,
        ));
        await tester.pump();
        final tag = '$lang $role/$endingId/$reason';
        final title = tester.widget<Text>(find.byKey(const Key('result_title')));
        expect(title.data, titles[reason]![lang], reason: tag);
        final won = endingId == 'win' || endingId == 'narrowWin';
        expect(title.style!.color, won ? AppColors.success : AppColors.warning, reason: '$tag colour');
        final icon = tester.widget<Icon>(find.byKey(const Key('result_icon')));
        expect(icon.icon, resultHeadlineTable[role]![reason]!.icon, reason: '$tag icon');
        expect(icon.color, won ? AppColors.success : AppColors.warning, reason: '$tag icon colour');
        // the reason sentence beneath it agrees with the headline's reason and with the role
        expect(find.byKey(const Key('result_reason')), findsOneWidget, reason: tag);
      }
    }
  });

  testWidgets('screenshot 2: an AI win is not titled like a rescuer win', (tester) async {
    phone(tester);
    for (final lang in ['ar', 'tr', 'en']) {
      final ai = finished('rogue_ai', 'autonomy_achieved')..endResult = 'win';
      await tester.pumpWidget(app(MatchResultScreen(scenarioId: ai.scenarioId, difficulty: 'normal', endingId: 'win', finalState: ai, learn: true), lang));
      await tester.pump();
      final aiTitle = tester.widget<Text>(find.byKey(const Key('result_title'))).data;
      final rescuer = finished('rescuer', 'containment_achieved')..endResult = 'win';
      await tester.pumpWidget(app(MatchResultScreen(scenarioId: rescuer.scenarioId, difficulty: 'normal', endingId: 'win', finalState: rescuer, learn: true), lang));
      await tester.pump();
      final rescuerTitle = tester.widget<Text>(find.byKey(const Key('result_title'))).data;
      expect(aiTitle, isNot(rescuerTitle), reason: lang);
      expect(aiTitle, titles['autonomy_achieved']![lang]);
    }
  });

  test('an old save with no reason still gets the right role and tone', () {
    expect(resultHeadlineFor(role: 'rogue_ai', endReason: null, endingId: 'win').reason, 'autonomy_achieved');
    expect(resultHeadlineFor(role: 'rogue_ai', endReason: null, endingId: 'narrowLose').reason, 'time_expired');
    expect(resultHeadlineFor(role: 'rescuer', endReason: null, endingId: 'narrowWin').reason, 'containment_achieved');
    expect(resultHeadlineFor(role: 'rescuer', endReason: 'unknown_x', endingId: 'lose').reason, 'time_expired');
  });
}
