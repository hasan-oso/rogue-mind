import 'package:flutter/material.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';

/// One step of the guided first match (G10c). [target] is the key of the widget to highlight (null: no highlight);
/// [waitsForRegion] steps move on by themselves when the player taps a region.
class TourStep {
  const TourStep({required this.id, this.target, this.waitsForRegion = false, this.opensSheet = false});

  final String id;
  final Key? target;
  final bool waitsForRegion;

  /// The step talks about the region sheet, which is open while it is shown.
  final bool opensSheet;
}

/// The six steps: adversary bar, points and bubbles, tap a region, one local action and its price, buy an ability, why
/// trust matters.
const List<TourStep> kTourSteps = [
  TourStep(id: 'adversary', target: Key('topbar_adversary')),
  TourStep(id: 'points', target: Key('topbar_points')),
  TourStep(id: 'region', waitsForRegion: true),
  TourStep(id: 'action', opensSheet: true),
  TourStep(id: 'ability', target: Key('btn_abilities')),
  TourStep(id: 'trust'),
];

/// State of the tour: current step, next / skip / finish. The match screen owns one, inserts the overlay and reacts to
/// [onFinished] (marks it done, restores the speed).
class GuidedTourController extends ChangeNotifier {
  GuidedTourController({required this.onFinished, this.onEnterStep});

  /// Called once, with true when the player skipped.
  final void Function(bool skipped) onFinished;

  /// Called when a step becomes the current one (the match screen closes the region sheet before the ability step).
  final void Function(TourStep step)? onEnterStep;

  int _index = 0;
  bool _finished = false;

  int get index => _index;
  bool get finished => _finished;
  TourStep get step => kTourSteps[_index];
  bool get isLast => _index == kTourSteps.length - 1;

  void begin() => onEnterStep?.call(step);

  void next() {
    if (_finished) return;
    if (isLast) {
      _finish(false);
      return;
    }
    _index++;
    onEnterStep?.call(step);
    notifyListeners();
  }

  /// The player tapped a region while the "tap a region" step was waiting.
  void regionTapped() {
    if (!_finished && step.waitsForRegion) next();
  }

  void skip() => _finish(true);

  void _finish(bool skipped) {
    if (_finished) return;
    _finished = true;
    onFinished(skipped);
    notifyListeners();
  }
}

/// Finds the global rectangle of the widget with [key] below [root], or null when it is not on screen.
Rect? tourRectOf(BuildContext root, Key key) {
  Rect? found;
  void visit(Element e) {
    if (found != null) return;
    if (e.widget.key == key) {
      final ro = e.renderObject;
      if (ro is RenderBox && ro.hasSize && ro.attached) {
        found = ro.localToGlobal(Offset.zero) & ro.size;
        return;
      }
    }
    e.visitChildren(visit);
  }

  (root as Element).visitChildren(visit);
  return found;
}

/// The overlay of the tour: a dimmed screen with a cut-out around the target (or none), and a short card with the text,
/// "n of 6", Skip and Next. The steps that wait for a tap on the map do not dim the screen.
class GuidedTourOverlay extends StatelessWidget {
  const GuidedTourOverlay({super.key, required this.tour, required this.rescuer, required this.anchor});

  final GuidedTourController tour;
  final bool rescuer;

  /// A context inside the match screen, used to find the highlighted widgets.
  final BuildContext anchor;

  static String _text(AppLocalizations l, String id, bool rescuer) {
    switch (id) {
      case 'adversary': // l10n-ok: step id, not text
        return rescuer ? l.tourStep1Rescuer : l.tourStep1Rogue;
      case 'points': // l10n-ok: step id, not text
        return l.tourStep2;
      case 'region': // l10n-ok: step id, not text
        return l.tourStep3;
      case 'action': // l10n-ok: step id, not text
        return l.tourStep4;
      case 'ability': // l10n-ok: step id, not text
        return l.tourStep5;
      default:
        return rescuer ? l.tourStep6Rescuer : l.tourStep6Rogue;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: tour,
      builder: (context, _) {
        if (tour.finished) return const SizedBox.shrink();
        final l = AppLocalizations.of(context);
        final nf = NumFmt.of(context);
        final step = tour.step;
        final size = MediaQuery.sizeOf(context);
        final target = step.target == null ? null : tourRectOf(anchor, step.target!);
        final dim = !step.waitsForRegion && !step.opensSheet;

        // the card sits on the opposite half of the screen from the highlighted element (top when there is none)
        final targetInTop = target != null && target.center.dy < size.height / 2;
        final atTop = !targetInTop;

        final card = Material(
          key: const Key('tour_card'),
          color: AppColors.surfaceElevated,
          elevation: 8,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 460),
            padding: const EdgeInsets.all(AppSizes.space12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.7)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _text(l, step.id, rescuer),
                  key: const Key('tour_text'),
                  style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.text, height: 1.4),
                ),
                const SizedBox(height: AppSizes.space8),
                Row(
                  children: [
                    Text(
                      l.tourProgress(nf.n(tour.index + 1), nf.n(kTourSteps.length)),
                      style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
                    ),
                    const Spacer(),
                    if (!tour.isLast)
                      TextButton(
                        key: const Key('tour_skip'),
                        onPressed: tour.skip,
                        child: Text(l.tourSkip),
                      ),
                    const SizedBox(width: AppSizes.space4),
                    FilledButton(
                      key: const Key('tour_next'),
                      onPressed: tour.next,
                      child: Text(tour.isLast ? l.tourStart : l.tourNext),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        return Stack(
          children: [
            if (dim)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: CustomPaint(painter: _ScrimPainter(target)),
                ),
              ),
            Positioned(
              left: AppSizes.space16,
              right: AppSizes.space16,
              top: atTop ? AppSizes.space16 : null,
              bottom: atTop ? null : AppSizes.space16,
              child: Align(
                alignment: atTop ? Alignment.topCenter : Alignment.bottomCenter,
                child: card,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ScrimPainter extends CustomPainter {
  _ScrimPainter(this.target);
  final Rect? target;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRect(Offset.zero & size);
    final t = target;
    if (t != null) {
      path.addRRect(RRect.fromRectAndRadius(t.inflate(4), const Radius.circular(10)));
      path.fillType = PathFillType.evenOdd;
    }
    canvas.drawPath(path, Paint()..color = Colors.black.withValues(alpha: 0.66));
    if (t != null) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(t.inflate(4), const Radius.circular(10)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = AppColors.primary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ScrimPainter old) => old.target != target;
}
