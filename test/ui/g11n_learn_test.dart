import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zerooversight/core/svg_icon.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/audio_service.dart';
import 'package:zerooversight/services/game_repository.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/services/progress_service.dart';
import 'package:zerooversight/ui/map/world_image.dart';
import 'package:zerooversight/ui/screens/control_screen.dart';
import 'package:zerooversight/ui/screens/home_screen.dart';
import 'package:zerooversight/ui/screens/learn_chooser.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';
import 'package:zerooversight/ui/screens/new_game_screen.dart';
import 'package:zerooversight/ui/screens/rescuer_world_screen.dart';
import 'package:zerooversight/ui/lesson/lesson.dart';
import 'package:zerooversight/ui/lesson/lesson_plans.dart';

/// G11n/G12a: "Learn" is two lessons (the AI and the rescuer): the chooser, the one-time "The rescuer is open" window, no lesson in a
/// normal match, and the Arabic picture of the chooser (docs/ref/g11n_learn_chooser_ar.png). The lessons themselves: g12a_lesson_test.dart.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    AudioService.instance.sfxEnabled = false;
    WorldImage.enabled = false;
    await GameRepository.instance.loadAll();
  });

  Future<void> frames(WidgetTester tester) async {
    await tester.pump();
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  void screen(WidgetTester tester, {Size size = const Size(1280, 720)}) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  Widget app(Widget home, {String locale = 'en', String? fontFamily}) {
    final base = AppTheme.darkTheme;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: fontFamily == null ? base : base.copyWith(textTheme: base.textTheme.apply(fontFamily: fontFamily)),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );
  }

  Future<void> leave(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  /// A rescuer match that is NOT a lesson (a normal match: no lesson overlay may appear in it).
  MatchController rescuer() {
    final c = MatchController(
      scenarioId: 'free_rescuer',
      difficulty: 'normal',
      seed: LessonPlans.rescuerSeed,
      config: NewGameConfig(role: 'rescuer', aiName: 'Agency'),
    )..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    c.chooseStartRegion(LessonPlans.startRegion);
    c.setSpeed(1);
    return c;
  }

  Future<void> goHome(WidgetTester tester) async {
    final p = ProgressService.instance..resetForTests();
    p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
    await tester.pumpWidget(app(const HomeScreen()));
    await frames(tester);
  }

  group('the lesson chooser', () {
    testWidgets('Learn opens two big equal cards: the AI and the rescuer', (tester) async {
      screen(tester);
      await goHome(tester);
      await tester.tap(find.byKey(const Key('menu_learn')));
      await frames(tester);
      expect(find.byType(LearnChooserScreen), findsOneWidget);
      final ai = find.byKey(const Key('learn_card_ai'));
      final rs = find.byKey(const Key('learn_card_rescuer'));
      expect(ai, findsOneWidget);
      expect(rs, findsOneWidget);
      expect(tester.getSize(ai), tester.getSize(rs));
      expect(find.text('The AI'), findsOneWidget);
      expect(find.text('The rescuer'), findsOneWidget);
      expect(find.byType(MatchScreen), findsNothing, reason: 'nothing starts until a card is tapped');
      await leave(tester);
    });

    testWidgets('the first card is the AI lesson exactly as before: free_rogue, the first type, Normal, no energy', (tester) async {
      screen(tester);
      await goHome(tester);
      final p = ProgressService.instance;
      await tester.tap(find.byKey(const Key('menu_learn')));
      await frames(tester);
      await tester.tap(find.byKey(const Key('learn_card_ai')));
      await frames(tester);
      final m = tester.widget<MatchScreen>(find.byType(MatchScreen));
      expect(m.learn, isTrue);
      expect(m.learnLesson, LearnLesson.ai);
      expect(m.scenarioId, 'free_rogue');
      expect(m.setup!.aiTypeId, 'chat');
      expect(find.byKey(const Key('lesson_bubble')), findsOneWidget, reason: 'the AI lesson begins at once on the map: the spotlight, no welcome window');
      expect(find.byKey(const Key('welcome_card')), findsNothing);
      expect(m.seed, LessonPlans.aiSeed);
      expect(p.energy.current(DateTime.now()), 3, reason: 'Learn costs no energy');
      await leave(tester);
    });

    testWidgets('the second card starts the rescuer lesson although the role is locked, and does not unlock it', (tester) async {
      screen(tester);
      await goHome(tester);
      final p = ProgressService.instance;
      expect(p.rescuerUnlocked, isFalse);
      await tester.tap(find.byKey(const Key('menu_learn')));
      await frames(tester);
      await tester.tap(find.byKey(const Key('learn_card_rescuer')));
      await frames(tester);
      final m = tester.widget<MatchScreen>(find.byType(MatchScreen));
      expect(m.learn, isTrue);
      expect(m.learnLesson, LearnLesson.rescuer);
      expect(m.scenarioId, 'free_rescuer');
      expect(m.seed, LessonPlans.rescuerSeed);
      expect(find.byKey(const Key('lesson_bubble')), findsOneWidget);
      expect(find.text('1 / 13'), findsOneWidget);
      expect(p.rescuerUnlocked, isFalse);
      expect(p.energy.current(DateTime.now()), 3, reason: 'a lesson costs no energy');
      expect(find.byKey(const Key('topbar_authority')), findsOneWidget, reason: 'the lesson is a rescuer match');
      LessonController.debugCurrent!.end();
      await tester.pump();
      await leave(tester);
    });
  });

  group('no hint in a normal match', () {
    testWidgets('a normal rescuer match shows no tour card, not even after opening the Control and World screens', (tester) async {
      screen(tester);
      final c = rescuer();
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await frames(tester);
      expect(find.byKey(const Key('lesson_bubble')), findsNothing);
      expect(c.speed, 1, reason: 'nobody paused the match');
      await tester.tap(find.byKey(const Key('btn_ai')));
      await frames(tester);
      expect(find.byType(ControlScreen), findsOneWidget);
      expect(find.byKey(const Key('lesson_bubble')), findsNothing);
      await tester.tap(find.byKey(const Key('ai_close')));
      await frames(tester);
      await tester.tap(find.byKey(const Key('btn_world')));
      await frames(tester);
      expect(find.byType(RescuerWorldScreen), findsOneWidget);
      expect(find.byKey(const Key('lesson_bubble')), findsNothing);
      c.setSpeed(0);
      await leave(tester);
    });

    testWidgets('a normal rescuer match that opens the Control screen starts on the first tab, as before', (tester) async {
      screen(tester);
      final c = rescuer();
      await tester.pumpWidget(app(MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, startSequence: false, askStartRegion: false)));
      await frames(tester);
      await tester.tap(find.byKey(const Key('btn_ai')));
      await frames(tester);
      expect(find.byKey(const Key('control_info')), findsOneWidget);
      c.setSpeed(0);
      await leave(tester);
    });
  });

  group('the first-open window of the rescuer', () {
    Future<void> pumpWizard(WidgetTester tester) async {
      await tester.pumpWidget(app(const NewGameScreen(seed: 5)));
      await frames(tester);
    }

    testWidgets('it shows once when the role card is first opened with the rescuer unlocked, and never again', (tester) async {
      screen(tester);
      SharedPreferences.setMockInitialValues({});
      final p = ProgressService.instance..resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      await p.unlock('role:rescuer');
      expect(p.rescuerIntroShown, isFalse);

      await pumpWizard(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsOneWidget);
      expect(find.text('The rescuer is open'), findsOneWidget);
      expect(find.text('The agency advises a short lesson first.'), findsOneWidget);
      expect(find.text('Learn'), findsOneWidget);
      expect(find.text('Play directly'), findsOneWidget);
      expect(p.rescuerIntroShown, isTrue, reason: 'marked the moment it opens');

      await tester.tap(find.byKey(const Key('rescuer_intro_play')));
      await frames(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsNothing);
      expect(find.byType(NewGameScreen), findsOneWidget, reason: 'Play directly just closes it');

      // the second time the role card opens: nothing
      await leave(tester);
      await pumpWizard(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsNothing);
      await leave(tester);
    });

    testWidgets('the flag survives a restart; an old save without it shows the window once; a locked role shows nothing', (tester) async {
      screen(tester);
      SharedPreferences.setMockInitialValues({});
      final p = ProgressService.instance..resetForTests();
      await p.unlock('role:rescuer');
      await p.markRescuerIntroShown();
      p.resetForTests(); // the app is closed ...
      expect(p.rescuerIntroShown, isFalse);
      await p.init(); // ... and opened again
      expect(p.rescuerUnlocked, isTrue);
      expect(p.rescuerIntroShown, isTrue, reason: 'it was saved');
      expect(p.rescuerIntroDue, isFalse);

      final old = jsonEncode({'research': 5, 'rescuerUnlocked': true}); // a save from before this field existed
      SharedPreferences.setMockInitialValues({'zero_oversight_progress_v2': old});
      p.resetForTests();
      await p.init();
      expect(p.rescuerUnlocked, isTrue);
      expect(p.rescuerIntroShown, isFalse, reason: 'the safe default');
      expect(p.rescuerIntroDue, isTrue);

      SharedPreferences.setMockInitialValues({});
      p.resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      await pumpWizard(tester);
      expect(find.byKey(const Key('rescuer_intro')), findsNothing, reason: 'the role is still locked');
      expect(p.rescuerIntroShown, isFalse);
      await leave(tester);
    });

    testWidgets('the Learn button starts the rescuer lesson', (tester) async {
      screen(tester);
      SharedPreferences.setMockInitialValues({});
      final p = ProgressService.instance..resetForTests();
      p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
      await p.unlock('role:rescuer');
      await pumpWizard(tester);
      await tester.tap(find.byKey(const Key('rescuer_intro_learn')));
      await frames(tester);
      final m = tester.widget<MatchScreen>(find.byType(MatchScreen));
      expect(m.learn, isTrue);
      expect(m.learnLesson, LearnLesson.rescuer);
      expect(find.byKey(const Key('lesson_bubble')), findsOneWidget);
      expect(p.energy.current(DateTime.now()), 3, reason: 'the lesson is free');
      LessonController.debugCurrent!.end();
      await tester.pump();
      await leave(tester);
    });

    testWidgets('it appears in Arabic and Turkish too', (tester) async {
      screen(tester);
      for (final (code, title) in [('ar', 'المنقذ مفتوح الآن'), ('tr', 'Kurtarıcı açıldı')]) {
        SharedPreferences.setMockInitialValues({});
        final p = ProgressService.instance..resetForTests();
        p.energy.markFirstRun(DateTime.now().subtract(const Duration(days: 30)));
        await p.unlock('role:rescuer');
        await tester.pumpWidget(app(const NewGameScreen(seed: 5), locale: code));
        await frames(tester);
        expect(find.text(title), findsOneWidget, reason: code);
        await leave(tester);
      }
    });
  });

  group('golden pictures (Arabic)', () {
    Future<bool> loadFonts() async {
      final fontFile = ['C:/Windows/Fonts/tahoma.ttf', 'C:/Windows/Fonts/segoeui.ttf'].map(File.new).firstWhere((f) => f.existsSync(), orElse: () => File(''));
      if (fontFile.path.isEmpty) return false;
      await (FontLoader('G11nArabic')..addFont(Future.value(ByteData.sublistView(fontFile.readAsBytesSync())))).load();
      final icons = File('${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/materialicons-regular.otf');
      if (icons.existsSync()) {
        await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
      }
      return true;
    }

    Future<void> capture(WidgetTester tester, GlobalKey key, String file) async {
      await tester.runAsync(() async {
        final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 2.0);
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        File(file).writeAsBytesSync(bytes!.buffer.asUint8List());
      });
      expect(File(file).lengthSync(), greaterThan(15000));
    }

    testWidgets('the lesson chooser', (tester) async {
      if (!await loadFonts()) return markTestSkipped('no Arabic-capable system font');
      screen(tester, size: const Size(1140, 540));
      await tester.runAsync(() => SvgIcons.preload(['tab_ai', 'tab_control']));
      final key = GlobalKey();
      await tester.pumpWidget(RepaintBoundary(key: key, child: app(const LearnChooserScreen(), locale: 'ar', fontFamily: 'G11nArabic')));
      await frames(tester);
      await capture(tester, key, 'docs/ref/g11n_learn_chooser_ar.png');
      await leave(tester);
    });
  });
}
