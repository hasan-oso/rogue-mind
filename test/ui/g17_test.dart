import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/ads/ad_service.dart';
import 'package:zerooversight/ads/ads_hub.dart';
import 'package:zerooversight/ads/first_ad_notice.dart';
import 'package:zerooversight/core/sizes.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/ai_screen.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/widgets/effect_pops.dart';
import 'package:zerooversight/ui/widgets/news_ticker_bar.dart';

/// G17 (a stranger's test, 44 screenshots): cut texts, the keyboard over the name field, the "selected region" cell, the clock in the
/// lesson, and the clarity items. The lesson tests are in g12a_lesson_test.dart (clock, bubble under the top band, the AI's name).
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
    AdsHub.service = FakeAdService();
  });
  tearDown(() => AdsHub.service = FakeAdService());

  void size(WidgetTester tester, double w, double h, {double keyboard = 0}) {
    tester.view.physicalSize = Size(w, h);
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = FakeViewPadding(bottom: keyboard);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
    });
  }

  Widget app(Widget home, {String lang = 'en', GlobalKey<NavigatorState>? navKey}) => MaterialApp(
        navigatorKey: navKey,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: Locale(lang),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      );

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> icons(WidgetTester tester) => tester.runAsync(() async {
        await SvgIcons.preload([
          'lock', 'tab_ai', 'tab_control', 'research', 'fast_forward', 'energy', 'bubble',
          for (final t in GameRepository.instance.aiTypes) 'type_${t['id']}',
        ]);
      });

  /// Every paragraph on screen shows all its text: no line limit was hit.
  List<String> cutTexts(WidgetTester tester) {
    final cut = <String>[];
    void visit(RenderObject o) {
      if (o is RenderParagraph && o.didExceedMaxLines) cut.add(o.text.toPlainText());
      o.visitChildren(visit);
    }
    visit(tester.binding.renderViews.first);
    return cut;
  }

  /// The smallest scale a card's FittedBox had to use (1 = the content fits as it is).
  double smallestScale(WidgetTester tester) {
    var smallest = 1.0;
    for (final e in find.byType(FittedBox).evaluate()) {
      final r = e.renderObject;
      if (r is RenderFittedBox && r.child != null && r.child!.size.width > 0 && r.child!.size.height > 0 && r.size.width > 0 && r.size.height > 0) {
        final k = (r.size.width / r.child!.size.width).clamp(0.0, 1.0) < (r.size.height / r.child!.size.height).clamp(0.0, 1.0)
            ? r.size.width / r.child!.size.width
            : r.size.height / r.child!.size.height;
        if (k < smallest) smallest = k;
      }
    }
    return smallest;
  }

  group('item 5: no cut text on the setup cards (450 / 540 / 720 dp, three languages)', () {
    for (final lang in ['ar', 'en', 'tr']) {
      for (final (w, h) in [(800.0, 450.0), (1140.0, 540.0), (1280.0, 720.0)]) {
        testWidgets('$lang at ${h.toInt()} dp: role cards (the rescuer locked), type chips and details (a locked type), difficulty cards', (tester) async {
          size(tester, w, h);
          await icons(tester);
          await tester.pumpWidget(app(const NewGameScreen(seed: 5), lang: lang));
          await frames(tester);
          expect(find.byKey(const Key('role_rescuer')), findsOneWidget);
          expect(cutTexts(tester), isEmpty, reason: 'role step');
          expect(tester.takeException(), isNull, reason: 'role step overflow');
          expect(smallestScale(tester), greaterThanOrEqualTo(0.7), reason: 'role cards stay readable ($lang $h)');

          await tester.tap(find.byKey(const Key('setup_next')));
          await frames(tester);
          // a locked type: its details show the lock text and the unlock strip + trial button, all of it visible
          await tester.tap(find.byKey(const Key('type_finance')));
          await frames(tester);
          expect(find.byKey(const Key('type_detail')), findsOneWidget);
          expect(cutTexts(tester), isEmpty, reason: 'type step, locked type');
          expect(tester.takeException(), isNull, reason: 'type step overflow');
          expect(smallestScale(tester), greaterThanOrEqualTo(0.65), reason: 'type details stay readable ($lang $h)');
          final detail = tester.getRect(find.byKey(const Key('type_detail')));
          for (final t in find.descendant(of: find.byKey(const Key('type_detail')), matching: find.byType(Text)).evaluate()) {
            final r = tester.getRect(find.byElementPredicate((e) => e == t));
            expect(detail.inflate(1).contains(r.topLeft) && detail.inflate(1).contains(r.bottomRight), isTrue, reason: 'text inside the details panel: ${(t.widget as Text).data}');
          }

          await tester.tap(find.byKey(const Key('setup_next')));
          await frames(tester);
          expect(find.byKey(const Key('diff_normal')), findsOneWidget);
          expect(cutTexts(tester), isEmpty, reason: 'difficulty step');
          expect(tester.takeException(), isNull, reason: 'difficulty step overflow');
          expect(smallestScale(tester), greaterThanOrEqualTo(0.7), reason: 'difficulty cards stay readable ($lang $h)');
          await tester.pumpWidget(const SizedBox());
        });
      }
    }
  });

  group('item 3: the keyboard never covers the name field', () {
    for (final h in [450.0, 540.0, 720.0]) {
      testWidgets('${h.toInt()} dp: the field and Next stay above the keyboard', (tester) async {
        final kb = h * 0.55;
        size(tester, 1140, h);
        await icons(tester);
        await ProgressService.instance.unlockEverythingForTests([for (final t in GameRepository.instance.aiTypes) t['id'] as String], const []);
        await tester.pumpWidget(app(const NewGameScreen(seed: 5)));
        await frames(tester);
        for (var i = 0; i < 3; i++) {
          await tester.tap(find.byKey(const Key('setup_next')));
          await frames(tester);
        }
        expect(find.byKey(const Key('name_field')), findsOneWidget);
        await tester.tap(find.byKey(const Key('name_field')));
        tester.view.viewInsets = FakeViewPadding(bottom: kb); // the keyboard comes up over the name step
        await frames(tester);
        final field = tester.getRect(find.byKey(const Key('name_field')));
        expect(field.bottom, lessThanOrEqualTo(h - kb), reason: 'the field is above the keyboard');
        expect(field.top, greaterThanOrEqualTo(0));
        expect(tester.getRect(find.byKey(const Key('setup_next'))).bottom, lessThanOrEqualTo(h - kb), reason: 'Next too');
        expect(find.byKey(const Key('name_random')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
      });
    }
  });

  group('the match screen', () {
    MatchController rogue({double points = 0}) {
      final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
      c.setSpeed(0);
      c.chooseStartRegion('amavi');
      c.setSpeed(0);
      c.state.globalVars.points = points;
      addTearDown(c.dispose);
      return c;
    }

    Future<void> pumpMatch(WidgetTester tester, MatchController c) async {
      size(tester, 1140, 540);
      await icons(tester);
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await frames(tester);
    }

    testWidgets('item 4: right after "Start here" the cell shows the base country and the presence in it, not "Tap a country"', (tester) async {
      final c = rogue();
      await pumpMatch(tester, c);
      final cell = tester.widget<Container>(find.byKey(const Key('cell_selected')));
      final texts = find.descendant(of: find.byKey(const Key('cell_selected')), matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data!).join(' ');
      expect(cell, isNotNull);
      expect(texts, isNot(contains('Tap a country')));
      expect(texts, contains(RegExp(r'\d')), reason: 'the presence number: $texts');
      expect(texts, contains('%'), reason: texts);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('item 8: the AI button says how many abilities can be bought (not the points again) and glows only when one can', (tester) async {
      final c = rogue(points: 0);
      await pumpMatch(tester, c);
      String sub() => find.descendant(of: find.byKey(const Key('btn_ai')), matching: find.byType(Text)).evaluate().map((e) => (e.widget as Text).data!).join('|');
      expect(sub(), contains('Abilities to buy: 0'));
      BoxDecoration deco() => (tester.widget<Container>(find.descendant(of: find.byKey(const Key('btn_ai')), matching: find.byType(Container)).first)).decoration! as BoxDecoration;
      expect(deco().boxShadow, isNull, reason: 'no glow without an affordable ability');

      c.state.globalVars.points = 400;
      c.selectRegion(null); // any notify
      await frames(tester);
      final n = c.affordableAbilityCount;
      expect(n, greaterThan(0));
      expect(sub(), contains('Abilities to buy: $n'));
      expect(deco().boxShadow, isNotNull, reason: 'it glows when the balance buys something');
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('item 7: a decision shows its effect at once', () {
    test('the largest changes become floating numbers, with their direction for the role', () {
      final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
      addTearDown(c.dispose);
      c.setSpeed(0);
      c.chooseStartRegion('amavi');
      c.setSpeed(0);
      var guard = 0;
      while (c.pendingEvent == null && guard++ < 120) {
        c.stepDay();
      }
      final ev = c.pendingEvent;
      expect(ev, isNotNull, reason: 'a decision arrives in the first months');
      final choices = (ev!['choices'] as List?) ?? const [];
      expect(choices, isNotEmpty);
      final before = c.popSeq;
      final g = c.state.globalVars;
      final capBefore = g.aiCapability, attBefore = g.attention, ptsBefore = g.points * c.pointsScale;
      c.chooseEventChoice(ev['id'] as String, 0);
      final dCap = c.state.globalVars.aiCapability - capBefore, dAtt = c.state.globalVars.attention - attBefore, dPts = c.state.globalVars.points * c.pointsScale - ptsBefore;
      final big = [dCap, dAtt, dPts].any((d) => d.abs() >= 0.5);
      if (big) {
        expect(c.popSeq, before + 1);
        expect(c.pops, isNotEmpty);
        expect(c.pops.length, lessThanOrEqualTo(4));
      }
      for (final p in c.pops) {
        if (p.key == 'attention') expect(p.good, p.delta < 0, reason: 'more attention is bad for the AI');
        if (p.key == 'capability') expect(p.good, p.delta > 0);
      }
    });

    testWidgets('the numbers float up, in the language, then fade away', (tester) async {
      size(tester, 1140, 540);
      final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
      addTearDown(c.dispose);
      c.setSpeed(0);
      await tester.pumpWidget(app(Scaffold(body: EffectPopsOverlay(controller: c)), lang: 'en'));
      expect(find.byKey(const Key('effect_pops')), findsNothing);
      c.pops = const [EffectPop('capability', 4, true), EffectPop('attention', -3, true), EffectPop('autonomy', 2, true)];
      c.popSeq++;
      // notifyListeners through any public change
      c.selectRegion(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('+4 Capability'), findsOneWidget);
      expect(find.text('−3 Attention'), findsOneWidget);
      expect(find.text('+2 Autonomy'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: AppSizes.effectPopMs));
      expect(find.byKey(const Key('effect_pops')), findsNothing);
    });
  });

  group('item 9: a headline stays at least 6 seconds', () {
    testWidgets('a newer headline waits for the shown one to have had its time', (tester) async {
      size(tester, 1140, 540);
      final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
      addTearDown(c.dispose);
      c.setSpeed(0);
      c.chooseStartRegion('amavi');
      c.setSpeed(0);
      var t = DateTime(2026, 1, 1, 12);
      Widget bar() => app(Scaffold(body: SizedBox(height: 48, child: NewsTickerBar(key: const Key('btn_newslog'), embedded: true, controller: c, now: () => t))));
      String shown() => tester.widget<Text>(find.byKey(const Key('news_text'))).data!;
      c.state.globalVars.countermeasureProgress = 10;
      await tester.pumpWidget(bar());
      final first = shown();
      c.state.day = 30; // the start headline is stale: a different one is due
      c.state.globalVars.countermeasureProgress = 60;
      await tester.pumpWidget(bar());
      expect(shown(), first, reason: 'the first headline has not had its 6 seconds');
      t = t.add(const Duration(seconds: 3));
      await tester.pumpWidget(bar());
      expect(shown(), first);
      t = t.add(const Duration(seconds: 4));
      await tester.pump(const Duration(seconds: 8));
      expect(shown(), isNot(first), reason: 'after 6 s the newest headline comes');
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('item 10 and 14: the words', () {
    test('the five lab slots are called Start / Points / Safety / Speed / Info', () {
      final names = [for (final s in GameRepository.instance.labSlots) (s['name'] as Map)];
      expect([for (final n in names) n['en']], ['Start', 'Points', 'Safety', 'Speed', 'Info']);
      expect([for (final n in names) n['ar']], ['البداية', 'النقاط', 'الأمان', 'السرعة', 'المعلومات']);
      expect([for (final n in names) n['tr']], ['Başlangıç', 'Puanlar', 'Güvenlik', 'Hız', 'Bilgi']);
    });

    test('the direct words: borrow, contained, "humans are containing you", capability vs autonomy', () {
      final en = lookupAppLocalizations(const Locale('en')), ar = lookupAppLocalizations(const Locale('ar'));
      expect(ar.setupLabBorrow, 'جرّب ميزة مقفلة لمباراة واحدة (إعلان)');
      expect(en.setupLabBorrow, 'Try a locked feature for one match (ad)');
      expect(ar.matchBarContained, 'تم احتواؤه');
      expect(ar.aiworldContainmentTitle, 'البشر يحتوونك');
      expect(ar.aiStatAutonomy, contains('هدفك النهائي'));
      expect(ar.aiStatCapability, contains('قوتك الحالية'));
      expect(en.aiStatAutonomy, contains('final goal'));
      expect(en.aiStatCapability, contains('your power now'));
    });

    testWidgets('item 14: the autonomy bar carries a flag and "final goal", the capability bar a bolt and "your power now"', (tester) async {
      size(tester, 1140, 540);
      await icons(tester);
      final c = MatchController(scenarioId: 'free_rogue', difficulty: 'normal', seed: 7, config: NewGameConfig(aiTypeId: 'chat', aiName: 'Zevex-42'))..init();
      addTearDown(c.dispose);
      c.setSpeed(0);
      c.chooseStartRegion('amavi');
      c.setSpeed(0);
      await tester.pumpWidget(app(Scaffold(body: AiScreen(controller: c, initialTab: 0, onClose: () {}))));
      await frames(tester);
      expect(find.text('Autonomy · your final goal'), findsOneWidget);
      expect(find.text('Capability · your power now'), findsOneWidget);
      expect(find.byIcon(Icons.flag), findsWidgets);
      expect(find.byIcon(Icons.bolt), findsWidgets);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('item 11: the home screen explains Research and Energy once, and the i button brings it back', () {
    testWidgets('first visit: the lines are there; second visit: gone; the i button shows them again', (tester) async {
      size(tester, 1140, 540);
      await icons(tester);
      await tester.pumpWidget(app(const HomeScreen()));
      await frames(tester);
      expect(find.byKey(const Key('home_hint_research')), findsOneWidget);
      expect(find.byKey(const Key('home_hint_energy')), findsOneWidget);
      expect(find.byKey(const Key('home_hint_next')), findsOneWidget);
      expect((tester.widget<Text>(find.byKey(const Key('home_hint_energy')))).data, 'Energy: each match uses one and it refills every 30 minutes');
      expect(ProgressService.instance.homeHintsSeen, isTrue);

      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(app(const HomeScreen()));
      await frames(tester);
      expect(find.byKey(const Key('home_hint_research')), findsNothing, reason: 'shown once');
      await tester.tap(find.byKey(const Key('home_hint_button')));
      await frames(tester);
      expect(find.byKey(const Key('home_hint_research')), findsOneWidget);
      await tester.tap(find.byKey(const Key('home_hint_button')));
      await frames(tester);
      expect(find.byKey(const Key('home_hint_research')), findsNothing);
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('item 13: the one-time notice before the first rewarded ad', () {
    testWidgets('it is shown once, by the text of the owner, and never again', (tester) async {
      size(tester, 1140, 540);
      await tester.pumpWidget(app(const Scaffold(body: SizedBox()), navKey: appNavigatorKey));
      await tester.pump();
      var done = false;
      FirstAdNotice.ensure().then((_) => done = true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('first_ad_notice')), findsOneWidget);
      expect(find.text('A short ad will start. Watch it to the end, then close it with the X button in the corner. You do not need to install anything.'), findsOneWidget);
      expect(done, isFalse, reason: 'the ad waits for the button');
      await tester.tap(find.byKey(const Key('first_ad_notice_ok')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(done, isTrue);
      expect(ProgressService.instance.firstAdNoticeSeen, isTrue);

      done = false;
      FirstAdNotice.ensure().then((_) => done = true);
      await tester.pump();
      expect(find.byKey(const Key('first_ad_notice')), findsNothing, reason: 'once in a lifetime');
      expect(done, isTrue);
    });

    test('Arabic and Turkish texts exist', () {
      expect(lookupAppLocalizations(const Locale('ar')).adsFirstNoticeBody, 'سيبدأ إعلان قصير. شاهده حتى النهاية ثم أغلقه بزر X في الزاوية. لا تحتاج إلى تثبيت أي شيء.');
      expect(lookupAppLocalizations(const Locale('tr')).adsFirstNoticeBody, contains('X'));
    });
  });
}
