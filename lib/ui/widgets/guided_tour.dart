import 'package:flutter/material.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';

/// What lets a step move on by itself. [teamSent]: a team of the rescuer was sent to a country (drag or the Send button).
enum TourWait { none, region, aiOpen, aiClose, teamSent }

/// The two lessons of "Learn" (G11n): the AI's (G11f, nine hints) and the rescuer's (nine hints on a seeded free_rescuer match).
enum LearnLesson { ai, rescuer }

/// The full screen a step of the rescuer's lesson talks about; the match screen opens it (at [TourStep.tab]) when the step
/// begins. [keep] leaves the screens as they are (every step of the AI lesson), [none] closes them all.
enum TourScreen { keep, none, control, world }

/// One step of the "Learn" match (G11f). [target] is the key of the widget to highlight (null: no highlight); a step with a
/// [wait] moves on when the player does the thing (taps a country, opens or closes the AI screen).
class TourStep {
  const TourStep({
    required this.id,
    this.target,
    this.fallbackTargets = const [],
    this.wait = TourWait.none,
    this.opensSheet = false,
    this.screen = TourScreen.keep,
    this.tab = 0,
  });

  final String id;
  final Key? target;

  /// Other widgets to ring when [target] is not on screen (the first one found wins): the ring walks the player on.
  final List<Key> fallbackTargets;
  final TourWait wait;

  /// The full screen this step is about and the tab it opens on (the rescuer's lesson opens them itself).
  final TourScreen screen;
  final int tab;

  /// Every widget the ring may go to, in order of preference.
  List<Key> get candidates => [?target, ...fallbackTargets];

  /// The step talks about the region sheet, which is open while it is shown.
  final bool opensSheet;

  bool get waits => wait != TourWait.none;
}

/// The nine steps of "Learn", in the order of the real screens: the clock and speeds, points, the opponent bar, tap a country,
/// its state, the AI button, the AI screen's nodes, close it, and the end.
const List<TourStep> kTourSteps = [
  TourStep(id: 'day', target: Key('topbar_day')),
  TourStep(id: 'points', target: Key('topbar_points')),
  TourStep(id: 'adversary', target: Key('topbar_adversary')),
  TourStep(id: 'region', wait: TourWait.region),
  TourStep(id: 'region_sheet', opensSheet: true),
  TourStep(id: 'ai_button', target: Key('btn_ai'), wait: TourWait.aiOpen),
  TourStep(id: 'ai_nodes', target: Key('ai_details')),
  TourStep(id: 'ai_close', target: Key('ai_close'), wait: TourWait.aiClose),
  TourStep(id: 'finish'),
];

/// The nine steps of the rescuer's lesson (G11n), in the order of its screens: authority, an unknown country, sending a team,
/// the result of the investigation, isolation (the continent cards), the response tab, what drains authority and the AI tab
/// of the World screen, and the end. The tab numbers are those of [ControlScreen] (0 control, 1 isolate, 2 response, 3
/// operations) and of [RescuerWorldScreen] (0 world, 1 AI, 2 data).
const List<TourStep> kRescuerTourSteps = [
  TourStep(id: 'r_authority', target: Key('topbar_authority'), screen: TourScreen.none),
  TourStep(id: 'r_unknown', opensSheet: true, screen: TourScreen.none),
  TourStep(id: 'r_send', target: Key('drag_team_0'), fallbackTargets: [Key('ops_tab')], wait: TourWait.teamSent, screen: TourScreen.control, tab: 3),
  TourStep(id: 'r_result', screen: TourScreen.none),
  TourStep(id: 'r_isolate', target: Key('continent_europe'), fallbackTargets: [Key('ai_tab_1')], screen: TourScreen.control, tab: 1),
  TourStep(id: 'r_response', target: Key('ai_tab_2'), screen: TourScreen.control, tab: 2),
  TourStep(id: 'r_drain', target: Key('rworld_authority'), screen: TourScreen.world, tab: 0),
  TourStep(id: 'r_ai', target: Key('rworld_ai_eta'), fallbackTargets: [Key('rworld_intel')], screen: TourScreen.world, tab: 1),
  TourStep(id: 'r_finish', screen: TourScreen.none),
];

/// State of the tour: current step, next / skip / finish. The match screen owns one, inserts the overlay and reacts to
/// [onFinished].
class GuidedTourController extends ChangeNotifier {
  GuidedTourController({required this.onFinished, this.onEnterStep, this.steps = kTourSteps});

  /// The steps of the lesson ([kTourSteps] for the AI, [kRescuerTourSteps] for the rescuer).
  final List<TourStep> steps;

  /// The rescuer's lesson: the country the player sent a team to and how many days its mission took (the result step names them).
  String? teamTargetId;
  int teamDays = 0;

  /// Called once, with true when the player skipped.
  final void Function(bool skipped) onFinished;

  /// Called when a step becomes the current one (the match screen closes the region sheet before the AI button step).
  final void Function(TourStep step)? onEnterStep;

  int _index = 0;
  bool _finished = false;

  int get index => _index;
  bool get finished => _finished;
  TourStep get step => steps[_index];
  bool get isLast => _index == steps.length - 1;
  bool get isRescuerLesson => identical(steps, kRescuerTourSteps);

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

  /// The player tapped a country while the "tap a country" step was waiting.
  void regionTapped() {
    if (!_finished && step.wait == TourWait.region) next();
  }

  /// The AI screen opened while the "open the AI screen" step was waiting.
  void aiOpened() {
    if (!_finished && step.wait == TourWait.aiOpen) next();
  }

  /// The AI screen closed while the "close it" step was waiting.
  void aiClosed() {
    if (!_finished && step.wait == TourWait.aiClose) next();
  }

  /// A team of the rescuer was sent to [regionId] while the "send a team" step was waiting.
  void teamSent(String? regionId) {
    if (_finished || step.wait != TourWait.teamSent) return;
    teamTargetId = regionId;
    next();
  }

  /// Tells the overlay to look again (a screen opened or closed under it).
  void refresh() {
    if (!_finished) notifyListeners();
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

  // the AI screen is a dialog route beside the match screen, not below it: search from the root of the app
  (WidgetsBinding.instance.rootElement ?? root as Element).visitChildren(visit);
  return found;
}

/// The rectangle of the first of [keys] that is on screen (the ring of a step follows the player from screen to screen).
Rect? tourRectOfAny(BuildContext root, List<Key> keys) {
  for (final k in keys) {
    final r = tourRectOf(root, k);
    if (r != null) return r;
  }
  return null;
}

/// The overlay of the tour: a dimmed screen with a cut-out around the target (or none), and a short card with the text,
/// "n of 6", Skip and Next. The steps that wait for a tap on the map do not dim the screen.
class GuidedTourOverlay extends StatelessWidget {
  const GuidedTourOverlay({super.key, required this.tour, required this.anchor});

  final GuidedTourController tour;

  /// A context inside the match screen, used to find the highlighted widgets.
  final BuildContext anchor;

  static String _text(AppLocalizations l, String id, {String country = '', String days = ''}) {
    switch (id) {
      case 'r_authority': // l10n-ok: step id, not text
        return l.learnRAuthority;
      case 'r_unknown': // l10n-ok: step id, not text
        return l.learnRUnknown;
      case 'r_send': // l10n-ok: step id, not text
        return l.learnRSend;
      case 'r_result': // l10n-ok: step id, not text
        return country.isEmpty ? l.learnRResultAny : l.learnRResult(country, days);
      case 'r_isolate': // l10n-ok: step id, not text
        return l.learnRIsolate;
      case 'r_response': // l10n-ok: step id, not text
        return l.learnRResponse;
      case 'r_drain': // l10n-ok: step id, not text
        return l.learnRDrain;
      case 'r_ai': // l10n-ok: step id, not text
        return l.learnRAi;
      case 'r_finish': // l10n-ok: step id, not text
        return l.learnRFinish;
      case 'day': // l10n-ok: step id, not text
        return l.tourDay;
      case 'points': // l10n-ok: step id, not text
        return l.tourPoints;
      case 'adversary': // l10n-ok: step id, not text
        return l.tourAdversary;
      case 'region': // l10n-ok: step id, not text
        return l.tourRegion;
      case 'region_sheet': // l10n-ok: step id, not text
        return l.tourRegionSheet;
      case 'ai_button': // l10n-ok: step id, not text
        return l.tourAiButton;
      case 'ai_nodes': // l10n-ok: step id, not text
        return l.tourAiNodes;
      case 'ai_close': // l10n-ok: step id, not text
        return l.tourAiClose;
      default:
        return l.tourFinish;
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
        final target = step.candidates.isEmpty ? null : tourRectOfAny(anchor, step.candidates);
        final lang = Localizations.localeOf(context).languageCode;
        final dim = !step.waits && !step.opensSheet;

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
                  _text(l, step.id,
                      country: tour.teamTargetId == null ? '' : MatchController.regionNameFor(tour.teamTargetId!, lang),
                      days: nf.n(tour.teamDays)),
                  key: const Key('tour_text'),
                  style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.text, height: 1.4),
                ),
                const SizedBox(height: AppSizes.space8),
                Row(
                  children: [
                    Text(
                      l.tourProgress(nf.n(tour.index + 1), nf.n(tour.steps.length)),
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
                      child: Text(tour.isLast ? (tour.isRescuerLesson ? l.learnRBackToMenu : l.tourStart) : l.tourNext),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );

        return Stack(
          children: [
            if (!dim && target != null)
              Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _RingPainter(target)))), // a waiting step only rings its target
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

class _RingPainter extends CustomPainter {
  _RingPainter(this.target);
  final Rect target;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(target.inflate(4), const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.target != target;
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

/// The seeded match of the rescuer's lesson: a fixed seed (the same unknown countries and the same AI every time) and a fixed
/// first base, chosen by the lesson itself. Ids and a seed, not balance numbers.
class RescuerLesson {
  RescuerLesson._();

  static const int seed = 11;
  static const String baseRegionId = 'amavi'; // l10n-ok: region id
}
