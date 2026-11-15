import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../map/world_geometry.dart';

/// The two lessons of "Learn" (G12a): the AI's and the rescuer's, each an interactive spotlight lesson played in a short real match.
enum LearnLesson { ai, rescuer }

/// What a lesson step lights. [resolve] gives the cut-out (in screen coordinates) or null when the element is not on screen now.
abstract class LitTarget {
  const LitTarget();
  LitShape? resolve(LessonCtx x);
}

/// The cut-out of one lit element: the exact [hole] (its outline) and its [bounds].
class LitShape {
  const LitShape(this.hole, this.bounds, {Rect? touch}) : touch = touch ?? bounds;
  final Path hole;
  final Rect bounds;

  /// G12b: the area that really takes the touch (the real element's own box, the bubble's tap circle): an element the lesson asks
  /// the player to tap is at least [AppSizes.minTouch] dp on both sides (a test walks every action step on three screen heights).
  final Rect touch;
}

/// A widget found by its key; [fallbacks] are looked for when it is not on screen (the first one found wins). [keyOf] names a key the
/// step decided when it began (the node to buy, the country to drag onto): then [key] is ignored.
class KeyLit extends LitTarget {
  const KeyLit(this.key, {this.fallbacks = const []}) : keyOf = null;
  const KeyLit.of(this.keyOf)
      : key = const Key(''),
        fallbacks = const [];
  final Key key;
  final List<Key> fallbacks;
  final Key Function(LessonCtx x)? keyOf;

  @override
  LitShape? resolve(LessonCtx x) {
    for (final k in keyOf != null ? [keyOf!(x)] : [key, ...fallbacks]) {
      final box = x.boxOf(k);
      if (box == null) continue;
      x.reveal(k); // inside a scrolling list: brought into view
      final own = (box.localToGlobal(Offset.zero) & box.size).intersect(x.screenRect);
      final r = own.inflate(AppSizes.lessonHolePad).intersect(x.screenRect); // never beyond the screen
      if (r.width <= 0 || r.height <= 0) continue;
      return LitShape(Path()..addRRect(RRect.fromRectAndRadius(r, const Radius.circular(AppSizes.lessonHoleRadius))), r, touch: own);
    }
    return null;
  }
}

/// A country of the map, lit by its own outline (plus a round margin around its centre, as tappable as the map makes it).
class RegionLit extends LitTarget {
  const RegionLit(this.idOf);
  final String Function(LessonCtx x) idOf;

  @override
  LitShape? resolve(LessonCtx x) {
    final content = x.boxOf(const Key('map_content'));
    final region = WorldGeometry.fromJson(GameRepository.instance.regionsRaw).regions[idOf(x)];
    if (content == null || region == null) return null;
    final m = content.getTransformTo(null);
    final scale = m.getMaxScaleOnAxis();
    final outline = region.coarsePath.transform(m.storage);
    final c = MatrixUtils.transformPoint(m, region.centroid);
    final radius = (26.0 * scale).clamp(AppSizes.lessonMinHoleRadius, 90.0);
    final hole = Path.combine(PathOperation.union, outline, Path()..addOval(Rect.fromCircle(center: c, radius: radius)));
    return LitShape(hole, hole.getBounds(), touch: outline.getBounds());
  }
}

/// The first bubble on the map (over its country's centre, where the map draws it and takes its taps).
class BubbleLit extends LitTarget {
  const BubbleLit(this.idOf);
  final String Function(LessonCtx x) idOf;

  @override
  LitShape? resolve(LessonCtx x) {
    final content = x.boxOf(const Key('map_content'));
    final id = idOf(x);
    final bubble = x.c.state.bubbles.where((b) => b.id == id).firstOrNull;
    final region = bubble == null ? null : WorldGeometry.fromJson(GameRepository.instance.regionsRaw).regions[bubble.regionId];
    if (content == null || region == null) return null;
    final m = content.getTransformTo(null);
    final c = MatrixUtils.transformPoint(m, region.centroid + const Offset(0, -22));
    final radius = (30.0 * m.getMaxScaleOnAxis()).clamp(AppSizes.lessonMinHoleRadius, 90.0);
    final r = Rect.fromCircle(center: c, radius: radius);
    // G12b: the map takes a tap within max(30 map units, minTouch / 2 dp) of the bubble: the real touch zone of the lesson's bubble
    final tap = Rect.fromCircle(center: c, radius: math.max(30.0 * m.getMaxScaleOnAxis(), AppSizes.minTouch / 2));
    return LitShape(Path()..addOval(r), r, touch: tap);
  }
}

/// What a lesson step can see and do: the real match, the screen that is open, what the player picked, and the few things a step
/// does when it begins (open or close a screen, switch a tab, zoom the map). The match screen fills it in.
class LessonCtx {
  LessonCtx({
    required this.c,
    required this.tab,
    required this.showScreen,
    required this.closeScreens,
    required this.focusOn,
  });

  /// The real match.
  final MatchController c;

  /// The open tab, shared with the AI / Control / World screen the lesson opened (they follow it and report the player's taps).
  final ValueNotifier<int> tab;

  /// Opens the AI, Control or World screen ('ai' / 'control' / 'world') on [tab] (switches the tab when it is already open).
  final void Function(String screen, {int tab}) showScreen;
  final void Function() closeScreens;
  final void Function(List<String> regionIds) focusOn;

  /// 'none' (the map), 'ai', 'control' or 'world'.
  String screen = 'none';

  /// The country the player touched while choosing the start country (before confirming), and the node last touched on a node tab.
  String? pendingBase;
  String? selectedNode;

  /// Values a step decided when it began (the node to buy, the country to investigate, ...), read by its own text and conditions.
  final Map<String, Object?> vars = {};

  String varS(String k) => (vars[k] as String?) ?? '';

  /// The screen, in logical pixels.
  Rect get screenRect => Offset.zero & WidgetsBinding.instance.renderViews.first.size;

  final Map<Key, Element> _cache = {};
  final Set<Key> _revealed = {};

  /// Scrolls the widget with [key] into view once (a lit card may sit below the fold of a scrolling tab).
  void reveal(Key key) {
    final e = _cache[key];
    if (e == null || !_revealed.add(key)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (e.mounted) Scrollable.ensureVisible(e, alignment: 0.5, duration: Duration.zero);
    });
  }

  /// The render box of the widget with [key] anywhere in the app (the dialogs are beside the match screen, not below it), or null.
  RenderBox? boxOf(Key key) {
    final cached = _cache[key];
    if (cached != null && cached.mounted) {
      final ro = cached.renderObject;
      if (ro is RenderBox && ro.attached && ro.hasSize) return ro;
    }
    Element? found;
    void visit(Element e) {
      if (found != null) return;
      if (e.widget.key == key) {
        final ro = e.renderObject;
        if (ro is RenderBox && ro.hasSize && ro.attached) {
          found = e;
          return;
        }
      }
      e.visitChildren(visit);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(visit);
    final e = found;
    if (e == null) {
      _cache.remove(key);
      return null;
    }
    _cache[key] = e;
    return e.renderObject! as RenderBox;
  }
}

/// How a step talks: the localizations, the number format and the lesson's context (for the numbers it reads from the match).
typedef LessonText = String Function(AppLocalizations l, NumFmt nf, LessonCtx x);

/// One step of a lesson. A step that has a [done] condition is an ACTION step: the lit element gets the real touch and the step moves
/// on only when [done] holds (the match really changed); a step without one only explains and has a "Got it" button.
class LessonStep {
  LessonStep({
    required this.id,
    required this.group,
    required this.text,
    this.lit = const [],
    this.done,
    this.runUntil,
    this.onEnter,
    this.onReady,
    this.onlyRegion,
  });

  final String id;

  /// Steps of one group share a number in the "n / N" counter (a tap and the follow-up tap are one thing to learn).
  final int group;
  final LessonText text;
  final List<LitTarget> lit;
  final bool Function(LessonCtx x)? done;

  /// The clock runs (at the lesson's pace) until this holds, then the step shows; the days between steps pass this way.
  final bool Function(LessonCtx x)? runUntil;
  final void Function(LessonCtx x)? onEnter;

  /// Called when the step is shown (after the days of [runUntil] have passed).
  final void Function(LessonCtx x)? onReady;

  /// While the step waits for a country on the map: the only country a touch counts for.
  final String Function(LessonCtx x)? onlyRegion;

  bool get isAction => done != null;
}

/// A lesson: its seed, its match script, and its steps.
class LessonPlan {
  LessonPlan({required this.kind, required this.steps});
  final LearnLesson kind;
  final List<LessonStep> steps;

  /// The number of things the lesson teaches (the counter's total).
  int get groups => steps.map((s) => s.group).toSet().length;
}

/// The state of a running lesson: the current step, whether the clock is running towards it, and the closing run.
class LessonController extends ChangeNotifier {
  LessonController({required this.plan, required this.ctx, required this.onFinish});

  final LessonPlan plan;
  final LessonCtx ctx;

  /// The lesson that is running now (the tests read it; null when none).
  static LessonController? debugCurrent;

  /// The explained part is over: the rest of the match is played out (the overlay keeps only the Skip button).
  final VoidCallback onFinish;

  int _index = 0;
  bool _pending = false;
  bool _closing = false;
  bool _ended = false;
  bool _entered = false;

  int get index => _index;
  LessonStep get step => plan.steps[_index];
  bool get pending => _pending;
  bool get closing => _closing;
  bool get ended => _ended;
  bool get isLast => _index == plan.steps.length - 1;

  /// "n" of the counter: the position of the current step's group.
  int get groupNumber => plan.steps.take(_index + 1).map((s) => s.group).toSet().length;

  /// Begins the first step.
  void begin() => _enter();

  /// G18: a step's button takes no touch for this long after the step appears (a tap meant for the previous step cannot skip this one).
  static int settleMs = 450;
  DateTime _enteredAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _enter() {
    _entered = true;
    _enteredAt = DateTime.now();
    final s = step;
    ctx._revealed.clear();
    s.onEnter?.call(ctx);
    _pending = s.runUntil != null && !s.runUntil!(ctx);
    ctx.c.setSpeed(_pending ? 1 : 0);
    if (!_pending) s.onReady?.call(ctx);
    notifyListeners();
    poke();
  }

  /// The match, a screen or a tab changed: look again at what the step waits for.
  void poke() {
    if (_ended || _closing || !_entered) return;
    final s = step;
    if (_pending) {
      if (s.runUntil!(ctx)) {
        _pending = false;
        ctx.c.setSpeed(0);
        s.onReady?.call(ctx);
        notifyListeners();
      } else {
        return;
      }
    }
    if (s.done != null && s.done!(ctx)) {
      advance();
      return;
    }
    // G17: the clock stands still in every step that is showing; it moves only while a step waits for days to pass (pending) or
    // when the step itself asks for it (the "tap x1" step ends the moment it runs). A window that closed and gave the old speed
    // back, or any other touch of the speed, is undone here.
    if (!_pending && ctx.c.speed != 0) ctx.c.setSpeed(0);
  }

  /// The "Got it" button of an explaining step.
  void gotIt() {
    if (_ended || _closing || _pending || step.isAction) return;
    if (DateTime.now().difference(_enteredAt).inMilliseconds < settleMs) return;
    advance();
  }

  void advance() {
    if (_ended || _closing) return;
    if (isLast) {
      _closing = true;
      notifyListeners();
      onFinish();
      return;
    }
    _index++;
    _enter();
  }

  /// Whether a touch on [regionId] counts now (a step may wait for one country only).
  bool allowsRegion(String regionId) {
    if (_ended || _closing) return true;
    final only = step.onlyRegion;
    return only != null && !_pending && only(ctx) == regionId;
  }

  /// Ends the lesson (skipped, or left).
  void end() {
    if (_ended) return;
    _ended = true;
    notifyListeners();
  }

  /// A re-draw request (a screen opened or closed under the overlay).
  void refresh() {
    if (!_ended) notifyListeners();
  }
}
