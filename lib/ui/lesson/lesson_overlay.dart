import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'lesson.dart';

/// The spotlight of a lesson step (G12a): the WHOLE screen dimmed (75%) except the lit element, which shows through an exact cut-out
/// with a pulsing halo and an arrow pointing at it, and a short text in a bubble beside it. Every touch outside the cut-out is
/// absorbed; on an action step a touch inside it goes through to the real element (the real tap, the real drag), on an explaining step
/// the "Got it" button is the only way on. The small Skip button is always there.
class LessonOverlay extends StatefulWidget {
  const LessonOverlay({super.key, required this.lesson, required this.onSkip});

  final LessonController lesson;
  final VoidCallback onSkip;

  @override
  State<LessonOverlay> createState() => _LessonOverlayState();
}

class _LessonOverlayState extends State<LessonOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  static const Size _skipSize = Size(150, 40);

  /// The corner for the Skip button that covers neither a lit element nor the bubble's side: top end, top start, bottom end, bottom start.
  Rect _skipRect(Size screen, EdgeInsets pad, TextDirection dir, List<Rect> lit) {
    final m = AppSizes.space8;
    final top = pad.top + m;
    final bottom = screen.height - pad.bottom - m - _skipSize.height;
    final right = screen.width - pad.right - m - _skipSize.width;
    final left = pad.left + m;
    final endIsRight = dir == TextDirection.ltr;
    final corners = [
      Offset(endIsRight ? right : left, top),
      Offset(endIsRight ? left : right, top),
      Offset(endIsRight ? right : left, bottom),
      Offset(endIsRight ? left : right, bottom),
    ];
    for (final c in corners) {
      final r = c & _skipSize;
      if (lit.every((h) => !h.inflate(AppSizes.space8).overlaps(r))) return r;
    }
    return corners.first & _skipSize;
  }

  @override
  Widget build(BuildContext context) {
    final lesson = widget.lesson;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final media = MediaQuery.of(context);
    final dir = Directionality.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([lesson, _pulse]),
      builder: (context, _) {
        if (lesson.ended) return const SizedBox.shrink();
        final closing = lesson.closing;
        final step = closing ? null : lesson.step;
        final shapes = <LitShape>[
          if (step != null && !lesson.pending)
            for (final t in step.lit) ?t.resolve(lesson.ctx),
        ];
        final skip = _skipRect(media.size, media.padding, dir, [for (final s in shapes) s.bounds]);
        final skipButton = Positioned.fromRect(
          rect: skip,
          child: FilledButton.tonalIcon(
            key: const Key('lesson_skip'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12),
              backgroundColor: AppColors.surfaceElevated,
              foregroundColor: AppColors.text,
              side: BorderSide(color: AppColors.textMuted.withValues(alpha: 0.6)),
            ),
            onPressed: widget.onSkip,
            icon: const Icon(Icons.close, size: AppSizes.iconSmall),
            label: Text(l.lessonSkip, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold)),
          ),
        );
        if (closing) return Stack(children: [skipButton]); // the closing run: the match is played out, only Skip stays

        final showBubble = !lesson.pending;
        final bubble = showBubble ? _bubble(context, l, nf, lesson, step!) : const SizedBox.shrink();
        return Stack(
          children: [
            Positioned.fill(
              child: _Spotlight(
                shapes: shapes,
                dim: !lesson.pending,
                passThrough: step!.isAction, // an action step lets the real touch through; an explaining one only shows the element
                pulse: _pulse.value,
                avoid: [skip],
                child: bubble,
              ),
            ),
            skipButton,
          ],
        );
      },
    );
  }

  Widget _bubble(BuildContext context, AppLocalizations l, NumFmt nf, LessonController lesson, LessonStep step) {
    return Material(
      key: const Key('lesson_bubble'),
      color: AppColors.surfaceElevated,
      elevation: 8,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      child: Container(
        padding: const EdgeInsets.all(AppSizes.space12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.8), width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              step.text(l, nf, lesson.ctx),
              key: const Key('lesson_text'),
              style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.text, height: 1.4),
            ),
            const SizedBox(height: AppSizes.space8),
            Row(
              children: [
                Text(
                  l.lessonProgress(nf.n(lesson.groupNumber), nf.n(lesson.plan.groups)),
                  key: const Key('lesson_progress'),
                  style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
                ),
                const Spacer(),
                if (!step.isAction)
                  FilledButton(
                    key: const Key('lesson_gotit'),
                    onPressed: lesson.gotIt,
                    child: Text(lesson.isLast ? l.lessonFinish : l.lessonGotIt),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Spotlight extends SingleChildRenderObjectWidget {
  const _Spotlight({required this.shapes, required this.dim, required this.passThrough, required this.pulse, required this.avoid, required super.child});

  final List<LitShape> shapes;
  final bool dim;
  final bool passThrough;
  final double pulse;
  final List<Rect> avoid;

  @override
  RenderLessonSpotlight createRenderObject(BuildContext context) => RenderLessonSpotlight(shapes: shapes, dim: dim, passThrough: passThrough, pulse: pulse, avoid: avoid);

  @override
  void updateRenderObject(BuildContext context, RenderLessonSpotlight ro) {
    ro
      ..shapes = shapes
      ..dim = dim
      ..passThrough = passThrough
      ..pulse = pulse
      ..avoid = avoid;
  }
}

/// Paints the dim layer, the halos and the arrow, places the bubble beside the lit element, and decides who gets a touch: the bubble,
/// then the lit elements (the touch goes through to the app below), and nothing else (absorbed).
class RenderLessonSpotlight extends RenderBox with RenderObjectWithChildMixin<RenderBox> {
  RenderLessonSpotlight({required List<LitShape> shapes, required bool dim, required bool passThrough, required double pulse, required List<Rect> avoid})
      : _shapes = shapes,
        _dim = dim,
        _passThrough = passThrough,
        _pulse = pulse,
        _avoid = avoid;

  List<LitShape> _shapes;
  bool _dim;
  bool _passThrough;
  double _pulse;
  List<Rect> _avoid;
  Offset _bubbleAt = Offset.zero;

  /// Where the arrow's tip touches the lit element and the direction it points (null: no arrow).
  Offset? _tip;
  Offset _dir = Offset.zero;

  /// The bubble's rectangle after the last layout (tests read it).
  Rect get bubbleRect => child == null ? Rect.zero : _bubbleAt & child!.size;

  set shapes(List<LitShape> v) {
    _shapes = v;
    markNeedsLayout();
  }

  set dim(bool v) {
    if (v == _dim) return;
    _dim = v;
    markNeedsPaint();
  }

  set passThrough(bool v) {
    _passThrough = v;
  }

  set pulse(double v) {
    if (v == _pulse) return;
    _pulse = v;
    markNeedsPaint();
  }

  set avoid(List<Rect> v) {
    _avoid = v;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderObject child) {
    if (child.parentData is! BoxParentData) child.parentData = BoxParentData();
  }

  @override
  bool get sizedByParent => true;

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.biggest;

  Offset get _origin => localToGlobal(Offset.zero);

  @override
  void performLayout() {
    final c = child;
    if (c == null) return;
    c.layout(BoxConstraints(maxWidth: math.min(AppSizes.lessonBubbleMaxWidth, size.width - 2 * AppSizes.lessonMargin)), parentUsesSize: true);
    _place(c.size);
    (c.parentData! as BoxParentData).offset = _bubbleAt;
  }

  /// The rectangles (in this layer's coordinates) of the text the app draws under the lesson: what the bubble must not hide.
  List<Rect> _textRects(Offset origin) {
    final out = <Rect>[];
    void visit(RenderObject r) {
      if (identical(r, this)) return;
      if (r is RenderOffstage && r.offstage) return;
      if (r is RenderParagraph && r.hasSize && r.size.width > 6 && r.size.height > 4 && r.text.toPlainText().trim().isNotEmpty) {
        try {
          out.add((r.localToGlobal(Offset.zero) & r.size).shift(-origin));
        } catch (_) {}
      }
      r.visitChildren(visit);
    }

    try {
      for (final v in RendererBinding.instance.renderViews) {
        visit(v);
      }
    } catch (_) {}
    return out;
  }

  void _place(Size cs) {
    const m = AppSizes.lessonMargin;
    const gap = AppSizes.lessonBubbleGap;
    final o = _origin;
    final holes = [for (final s in _shapes) s.bounds.shift(-o)];
    _tip = null;
    if (holes.isEmpty) {
      _bubbleAt = Offset((size.width - cs.width) / 2, (size.height - cs.height) / 2);
      return;
    }
    final u = holes.reduce((a, b) => a.expandToInclude(b));
    double cx(double x) => x.clamp(m, math.max(m, size.width - m - cs.width)).toDouble();
    double cy(double y) => y.clamp(m, math.max(m, size.height - m - cs.height)).toDouble();
    final below = Rect.fromLTWH(cx(u.center.dx - cs.width / 2), u.bottom + gap, cs.width, cs.height);
    final above = Rect.fromLTWH(cx(u.center.dx - cs.width / 2), u.top - gap - cs.height, cs.width, cs.height);
    final right = Rect.fromLTWH(u.right + gap, cy(u.center.dy - cs.height / 2), cs.width, cs.height);
    final left = Rect.fromLTWH(u.left - gap - cs.width, cy(u.center.dy - cs.height / 2), cs.width, cs.height);
    final cands = [
      (size.height - u.bottom, below),
      (u.top, above),
      (size.width - u.right, right),
      (u.left, left),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    // G17: an element in the top band (the tabs, the points, the day) gets its bubble UNDER it: beside it the bubble would sit on the
    // rest of the top row (the tabs of the AI screen) and above it there is no room
    if (u.center.dy < size.height * 0.30) cands.sort((a, b) => (identical(a.$2, below) ? 0 : 1).compareTo(identical(b.$2, below) ? 0 : 1));
    final obstacles = [...holes.map((h) => h.inflate(AppSizes.space8)), ..._avoid.map((r) => r.shift(-o))];
    final screen = Offset.zero & size;
    bool fits(Rect r) => screen.deflate(m - 0.5).contains(r.topLeft) && screen.deflate(m - 0.5).contains(r.bottomRight) && obstacles.every((h) => !h.overlaps(r));
    Rect? chosen;
    // G18: the bubble never covers text of the screen under it (the text it explains included): among every position that is clear of the
    // lit elements and of the Skip button, the one that hides the least text and is nearest to the element wins
    final texts = _textRects(o);
    var bestCost = double.infinity;
    for (var y = m; y <= size.height - m - cs.height + 0.5; y += 16) {
      for (var x = m; x <= size.width - m - cs.width + 0.5; x += 16) {
        final r = Rect.fromLTWH(x, y, cs.width, cs.height);
        if (obstacles.any((h) => h.overlaps(r))) continue;
        var hidden = 0.0;
        for (final t in texts) {
          final i = t.intersect(r);
          if (i.width > 0 && i.height > 0) hidden += i.width * i.height;
        }
        final cost = hidden * 4 + (r.center - u.center).distance;
        if (cost < bestCost) {
          bestCost = cost;
          chosen = r;
        }
      }
    }
    if (chosen == null) {
      for (final (_, r) in cands) {
        if (fits(r)) {
          chosen = r;
          break;
        }
      }
    }
    if (chosen == null) {
      // nothing is clear of every obstacle: the candidate that is inside the screen and hides the least of the lit elements
      double hidden(Rect r) => holes.fold(0.0, (a, h) => a + (h.intersect(r).width > 0 && h.intersect(r).height > 0 ? h.intersect(r).width * h.intersect(r).height : 0.0));
      final inside = [for (final (_, r) in cands) r.shift(Offset(r.left < m ? m - r.left : 0, r.top < m ? m - r.top : 0))];
      inside.sort((a, b) => hidden(a).compareTo(hidden(b)));
      chosen = inside.first;
    }
    _bubbleAt = chosen.topLeft;
    // the arrow: from the bubble towards the first lit element, its tip on that element's edge
    final first = holes.first;
    final from = chosen.center;
    final to = first.center;
    var d = to - from;
    if (d.distance == 0) return;
    d = d / d.distance;
    // the point of the element's rectangle on the line from its centre back towards the bubble
    final half = Offset(first.width / 2, first.height / 2);
    final tx = d.dx == 0 ? double.infinity : half.dx / d.dx.abs();
    final ty = d.dy == 0 ? double.infinity : half.dy / d.dy.abs();
    final t = math.min(tx, ty);
    _tip = to - d * (t + 2);
    _dir = d;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final canvas = context.canvas;
    final o = _origin;
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    if (_dim) {
      canvas.saveLayer(Offset.zero & size, Paint());
      canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black.withValues(alpha: AppSizes.lessonDimAlpha));
      for (final s in _shapes) {
        canvas.drawPath(s.hole.shift(-o), Paint()..blendMode = BlendMode.clear);
      }
      canvas.restore();
      final wave = Curves.easeInOut.transform(_pulse < 0.5 ? _pulse * 2 : 2 - _pulse * 2); // 0..1..0
      for (final s in _shapes) {
        final p = s.hole.shift(-o);
        canvas.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = AppSizes.lessonHaloWidth + 7 * wave
            ..color = AppColors.primary.withValues(alpha: 0.45 * (1 - wave) + 0.1)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
        );
        canvas.drawPath(
          p,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = AppSizes.lessonHaloWidth
            ..color = AppColors.primary,
        );
      }
      final tip = _tip;
      if (tip != null) {
        final bob = 8 * wave;
        final tp = tip - _dir * bob;
        final base = tp - _dir * AppSizes.lessonArrowSize;
        final side = Offset(-_dir.dy, _dir.dx) * (AppSizes.lessonArrowSize * 0.62);
        final arrow = Path()
          ..moveTo(tp.dx, tp.dy)
          ..lineTo(base.dx + side.dx, base.dy + side.dy)
          ..lineTo(base.dx - side.dx, base.dy - side.dy)
          ..close();
        canvas.drawPath(arrow, Paint()..color = AppColors.primary);
        canvas.drawPath(
          arrow,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..strokeJoin = StrokeJoin.round
            ..color = Colors.black.withValues(alpha: 0.7),
        );
      }
    } else {
      // waiting for the days to pass: a light veil, nothing is lit
      canvas.drawRect(Offset.zero & size, Paint()..color = Colors.black.withValues(alpha: 0.0));
    }
    canvas.restore();
    final c = child;
    if (c != null) context.paintChild(c, offset + (c.parentData! as BoxParentData).offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position)) return false;
    final c = child;
    if (c != null) {
      final pd = c.parentData! as BoxParentData;
      final hit = result.addWithPaintOffset(offset: pd.offset, position: position, hitTest: (r, p) => c.hitTest(r, position: p));
      if (hit) return true;
    }
    final g = position + _origin;
    if (_passThrough) {
      for (final s in _shapes) {
        if (s.hole.contains(g)) return false; // the lit element gets the real touch
      }
    }
    result.add(BoxHitTestEntry(this, position)); // everything else is absorbed
    return true;
  }
}
