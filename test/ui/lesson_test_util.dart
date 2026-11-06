import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/core/theme.dart';
import 'package:zerooversight/l10n/gen/app_localizations.dart';
import 'package:zerooversight/services/match_controller.dart';
import 'package:zerooversight/services/new_game_config.dart';
import 'package:zerooversight/ui/lesson/lesson.dart';
import 'package:zerooversight/ui/lesson/lesson_overlay.dart';
import 'package:zerooversight/ui/lesson/lesson_plans.dart';
import 'package:zerooversight/ui/screens/match_screen.dart';

/// Drives an interactive lesson (G12a) in a widget test: the same real match, the real screens, the real touches.
class LessonDriver {
  LessonDriver(this.tester, this.kind);

  final WidgetTester tester;
  final LearnLesson kind;
  late final MatchController c;

  LessonController get lesson => LessonController.debugCurrent!;
  LessonStep get step => lesson.step;
  String get stepId => lesson.step.id;
  Size get screen => tester.view.physicalSize / tester.view.devicePixelRatio;

  static Future<void> frames(WidgetTester tester, {int n = 4, int ms = 400}) async {
    await tester.pump();
    for (var i = 0; i < n; i++) {
      await tester.pump(Duration(milliseconds: ms));
    }
  }

  Future<void> frame() => frames(tester);

  /// The lesson match as the app builds it (fixed seed, the lesson's script), shown by the real match screen.
  Future<void> start({String locale = 'en', Size size = const Size(1140, 540), String? fontFamily, bool introZoom = false, Widget Function(Widget child)? wrap}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final config = kind == LearnLesson.rescuer
        ? NewGameConfig(role: 'rescuer', aiName: 'Agency')
        : NewGameConfig(role: 'rogue_ai', aiTypeId: 'chat', aiName: 'Zevex-42');
    c = MatchController(
      scenarioId: config.scenarioId,
      difficulty: 'normal',
      seed: LessonPlans.seedOf(kind),
      config: config,
      learn: true,
      tutorial: LessonPlans.scriptOf(kind),
    )..init();
    addTearDown(c.dispose);
    c.setSpeed(0);
    final base = AppTheme.darkTheme;
    Widget app = MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: fontFamily == null ? base : base.copyWith(textTheme: base.textTheme.apply(fontFamily: fontFamily)),
      locale: Locale(locale),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: MatchScreen(scenarioId: c.scenarioId, difficulty: 'normal', controller: c, learn: true, learnLesson: kind, startSequence: false, askStartRegion: true, introZoom: introZoom ? true : null),
    );
    if (wrap != null) app = wrap(app);
    await tester.pumpWidget(app);
    await frame();
  }

  /// Stops the clock and leaves the screen (a running day timer would fail the test).
  Future<void> leave() async {
    c.setSpeed(0);
    await tester.pumpWidget(const SizedBox());
    LessonController.debugCurrent = null;
  }

  // ---------- what the lesson lights ----------

  List<LitShape> shapes() => [for (final t in step.lit) ?t.resolve(lesson.ctx)];

  /// A point inside a cut-out (the hole's own centre when it is inside, else the nearest point of a grid).
  Offset pointIn(LitShape s) {
    final centre = s.bounds.center;
    if (s.hole.contains(centre)) return centre;
    Offset? best;
    var bestD = double.infinity;
    for (var i = 1; i < 24; i++) {
      for (var j = 1; j < 24; j++) {
        final p = Offset(s.bounds.left + s.bounds.width * i / 24, s.bounds.top + s.bounds.height * j / 24);
        if (!s.hole.contains(p)) continue;
        final d = (p - centre).distance;
        if (d < bestD) {
          bestD = d;
          best = p;
        }
      }
    }
    return best!;
  }

  HitTestResult hitAt(Offset p) {
    final result = HitTestResult();
    tester.binding.hitTestInView(result, p, tester.view.viewId);
    return result;
  }

  bool absorbedAt(Offset p) => hitAt(p).path.any((e) => e.target is RenderLessonSpotlight);

  /// The lit elements of the current step exist and are on screen with a real size; on an action step nothing covers them either (a touch
  /// inside them reaches the lit widget itself, not the lesson's layer).
  void expectLitReachable() {
    final lit = step.lit;
    expect(lit, isNotEmpty, reason: 'step $stepId lights something');
    final area = Offset.zero & screen;
    for (final t in lit) {
      final s = t.resolve(lesson.ctx);
      expect(s, isNotNull, reason: 'step $stepId: the lit element exists');
      final b = s!.bounds;
      expect(b.width, greaterThan(0), reason: '$stepId width');
      expect(b.height, greaterThan(0), reason: '$stepId height');
      expect(b.left >= area.left && b.top >= area.top && b.right <= area.right && b.bottom <= area.bottom, isTrue, reason: 'step $stepId: $b is inside the screen $area');
      if (!step.isAction) continue; // an explaining step only shows the element: its touches are absorbed (the walker checks that)
      final path = hitAt(pointIn(s)).path.map((e) => e.target).toList();
      expect(path.any((x) => x is RenderLessonSpotlight), isFalse, reason: 'step $stepId: nothing of the lesson covers the lit element');
      final RenderBox? box = t is KeyLit
          ? lesson.ctx.boxOf(t.keyOf != null ? t.keyOf!(lesson.ctx) : [t.key, ...t.fallbacks].firstWhere((k) => lesson.ctx.boxOf(k) != null))
          : lesson.ctx.boxOf(const Key('map_content'));
      // a touch somewhere inside the lit hole reaches the lit widget itself (a gap between its children may fall through to what is behind it)
      var reaches = path.contains(box);
      for (var i = 1; i < 12 && !reaches; i++) {
        for (var j = 1; j < 12 && !reaches; j++) {
          final q = Offset(s.bounds.left + s.bounds.width * i / 12, s.bounds.top + s.bounds.height * j / 12);
          if (s.hole.contains(q)) reaches = hitAt(q).path.any((e) => e.target == box);
        }
      }
      expect(reaches, isTrue, reason: 'step $stepId: a touch in the lit hole reaches the lit widget');
    }
  }

  /// A point that is neither lit nor on the bubble nor on the Skip button, so the lesson's layer must absorb a touch there.
  Offset? darkPoint() {
    final shapesNow = shapes();
    final bubble = find.byKey(const Key('lesson_bubble'));
    final skip = find.byKey(const Key('lesson_skip'));
    final area = Offset.zero & screen;
    for (var i = 1; i < 30; i++) {
      for (var j = 1; j < 30; j++) {
        final p = Offset(area.width * i / 30, area.height * j / 30);
        if (shapesNow.any((s) => s.bounds.inflate(24).contains(p))) continue;
        if (bubble.evaluate().isNotEmpty && tester.getRect(bubble).inflate(8).contains(p)) continue;
        if (skip.evaluate().isNotEmpty && tester.getRect(skip).inflate(8).contains(p)) continue;
        return p;
      }
    }
    return null;
  }

  // ---------- doing what the step asks ----------

  Future<void> tapKey(String key) async {
    await tester.tap(find.byKey(Key(key)));
    await frame();
  }

  Future<void> tapShape(int i) async {
    await tester.tapAt(pointIn(shapes()[i]));
    await frame();
  }

  /// Lets the days pass until the current step is shown (a step waits for its days first).
  Future<void> waitShown({int maxFrames = 120}) async {
    for (var i = 0; i < maxFrames && lesson.pending; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();
    expect(lesson.pending, isFalse, reason: 'step $stepId waited for its days too long');
  }

  /// "Got it".
  Future<void> gotIt() async {
    await tester.tap(find.byKey(const Key('lesson_gotit')));
    await frame();
  }

  /// Performs the real action of the current step.
  Future<void> act() async {
    await waitShown();
    switch (stepId) {
      case 'a_country':
      case 'r_base':
      case 'a_bubble':
        await tapShape(0);
      case 'a_start':
      case 'r_confirm':
        await tapKey('start_choice_confirm');
      case 'a_speed':
        await tapKey('speed_1');
      case 'a_ai_btn':
      case 'r_control':
        await tapKey('btn_ai');
      case 'a_node':
      case 'r_node':
        await tester.tapAt(pointIn(shapes().first));
        await frame();
      case 'a_upgrade':
      case 'r_buy':
        await tapKey('ai_upgrade');
      case 'a_close':
        await tapKey('ai_close');
      case 'a_world_btn':
      case 'r_world_btn':
        await tapKey('btn_world');
      case 'r_ops_tab':
        await tapKey('ai_tab_3');
      case 'r_resp_tab':
        await tapKey('ai_tab_2');
      case 'r_drag':
        await drag(from: shapes()[0], to: shapes()[1]);
      case 'r_isolate':
        await tester.tapAt(pointIn(shapes().first));
        await frame();
      default:
        throw StateError('no action for $stepId');
    }
  }

  Future<void> drag({required LitShape from, required LitShape to, Offset? dropAt}) async {
    final g = await tester.startGesture(pointIn(from));
    await tester.pump(const Duration(milliseconds: 100));
    final end = dropAt ?? pointIn(to);
    await g.moveTo(end);
    await tester.pump(const Duration(milliseconds: 100));
    await g.up();
    await frame();
  }

  /// Goes on to the step with [id] doing what every step before it asks.
  Future<void> goTo(String id) async {
    var guard = 0;
    while (stepId != id) {
      if (guard++ > 40) fail('never reached $id (stuck at $stepId)');
      await waitShown();
      if (step.isAction) {
        await act();
      } else {
        await gotIt();
      }
    }
    await waitShown();
  }

  String get bubbleText => tester.widget<Text>(find.byKey(const Key('lesson_text'))).data!;
}
