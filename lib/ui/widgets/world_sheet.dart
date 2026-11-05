import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:engine/engine.dart' show RegionState;
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/containment_eta.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import 'glass_panel.dart';

/// The "World" screen of the AI role (docs/G11_SPEC.md 4.1, G11i): a big ring with the healthy share of the world (what is not
/// breached, weighted by population), three numbers (regions breached, regions contained, days left) and the strip of the human
/// containment: "not discovered yet" / "being prepared" / "> 10 years" / the expected time. The old line chart is gone.
/// A scenario match of the rescuer opens the same screen with its own opponent strip.
class WorldSheet extends StatelessWidget {
  const WorldSheet({super.key, required this.controller});

  final MatchController controller;

  /// Share of the world that is healthy, by population: every country counts (the AI sees them all).
  static double healthyShareOf(Iterable<RegionState> regions) {
    final pop = regions.fold<double>(0, (a, r) => a + r.pop);
    if (pop == 0) return 1.0;
    final taken = regions.fold<double>(0, (a, r) => a + r.pop * (r.aiPresence / 100.0).clamp(0.0, 1.0));
    return (1.0 - taken / pop).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Material(
      key: const Key('aiworld_screen'),
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space8),
              child: Row(
                children: [
                  const Icon(Icons.public, color: AppColors.primary, size: AppSizes.iconSmall),
                  const SizedBox(width: AppSizes.space8),
                  Text(l.worldSheetTitle, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody, color: AppColors.text)),
                  const Spacer(),
                  IconButton(
                    key: const Key('aiworld_close'),
                    tooltip: l.commonCloseBtn,
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) => Padding(
                  padding: const EdgeInsets.all(AppSizes.space12),
                  child: _Body(controller: controller),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final c = controller;
    final regions = c.state.regions.values.toList();
    final healthy = WorldSheet.healthyShareOf(regions);
    final repo = GameRepository.instance;
    final t = (repo.actionsRaw['rules']['breachPresence'] as num).toDouble();
    final breached = regions.where((r) => r.aiPresence >= t).length;
    final contained = regions.where((r) => c.state.breachedRegionIds.contains(r.id) && r.aiPresence < t).length;
    final duration = (repo.getScenario(c.scenarioId)?['durationDays'] as num? ?? 240).toInt();
    final daysLeft = math.max(0, duration - c.state.day);

    Widget number(Key k, String label, String value, Color color) => Expanded(
          child: GlassPanel(
            key: k,
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold, color: color))),
                const SizedBox(height: AppSizes.space4),
                Text(label, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary)),
              ],
            ),
          ),
        );

    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: GlassPanel(
                  child: Center(
                    child: AspectRatio(
                      aspectRatio: 1,
                      child: CustomPaint(
                        painter: _RingPainter(healthy, AppColors.success, AppColors.presence),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.space32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(nf.pct(healthy * 100), key: const Key('aiworld_healthy'), style: const TextStyle(fontSize: 44, fontWeight: FontWeight.bold, color: AppColors.text)),
                                Text(l.aiworldHealthy, style: const TextStyle(fontSize: AppSizes.fontBodyLarge, color: AppColors.success, fontWeight: FontWeight.bold)),
                                Text(l.aiworldHealthyNote, textAlign: TextAlign.center, maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted)),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.space12),
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    number(const Key('aiworld_breached'), l.aiworldBreached, nf.n(breached), AppColors.presence),
                    const SizedBox(height: AppSizes.space8),
                    number(const Key('aiworld_contained'), l.aiworldContained, nf.n(contained), AppColors.primary),
                    const SizedBox(height: AppSizes.space8),
                    number(const Key('aiworld_days'), l.aiworldDaysLeft, nf.n(daysLeft), AppColors.text),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSizes.space12),
        _OpponentStrip(controller: c),
      ],
    );
  }
}

/// The strip under the numbers: the human containment of the AI role (four states) - or, in a scenario match of the rescuer, the
/// progress of the AI.
class _OpponentStrip extends StatelessWidget {
  const _OpponentStrip({required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final c = controller;
    final p = c.opponentProgress;
    String status;
    Color color = AppColors.primary;
    if (c.isRescuer) {
      status = nf.pct(p);
    } else {
      final ws = (GameRepository.instance.balanceConstants['worldScreen'] as Map).cast<String, dynamic>();
      final v = containmentView(
        discovered: !c.adversaryUndetected,
        progress: p,
        history: c.progressHistory,
        rateWindowDays: (ws['rateWindowDays'] as num).toInt(),
        preparingBelowRate: (ws['preparingBelowRate'] as num).toDouble(),
        farHorizonDays: (ws['farHorizonDays'] as num).toInt(),
      );
      switch (v.state) {
        case ContainmentState.notDiscovered:
          status = l.aiworldContainNone;
          color = AppColors.success;
        case ContainmentState.preparing:
          status = l.aiworldContainPreparing;
          color = AppColors.bubble;
        case ContainmentState.far:
          status = l.aiworldContainFar;
          color = AppColors.bubble;
        case ContainmentState.eta:
          status = l.aiworldContainEta(nf.n(v.days));
          color = AppColors.warning;
      }
    }
    return GlassPanel(
      key: const Key('aiworld_containment'),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Expanded(child: Text(c.isRescuer ? l.aiworldOpponentTitle : l.aiworldContainmentTitle, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.text))),
            Text(status, key: const Key('aiworld_containment_status'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge, color: color)),
          ]),
          const SizedBox(height: AppSizes.space8),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            child: LinearProgressIndicator(value: p / 100.0, minHeight: 10, backgroundColor: Colors.white12, valueColor: AlwaysStoppedAnimation(color)),
          ),
        ],
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.healthy, this.good, this.bad);
  final double healthy;
  final Color good;
  final Color bad;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.min(size.width, size.height) / 2 - 12;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: r);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 22
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(rect, 0, 2 * math.pi, false, base..color = bad.withValues(alpha: 0.6));
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * healthy, false, base..color = good);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.healthy != healthy;
}
