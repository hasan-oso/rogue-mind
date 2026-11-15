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
import '../../services/containment_notes.dart';
import 'glass_panel.dart';
import 'world_tabs_kit.dart';
import '../../core/plurals.dart';

/// The "World" screen of the AI role (docs/G11_SPEC.md 4.1, G11i, G11m): three tabs.
///  1. World: a big ring with the healthy share of the world (what is not breached, weighted by population) and three numbers
///     (regions breached, regions contained, days left).
///  2. Containment: who works against the AI - a mini map with the contributing countries, the expected time (not discovered yet /
///     being prepared / > 10 years / N days), what speeds it up and what slows it down, and the "delay the opponent" ad.
///  3. Data: the countries by AI presence and a chart of the presence over the days.
/// A scenario match of the rescuer opens the same widget as one page with its own opponent strip (no tabs).
class WorldSheet extends StatefulWidget {
  const WorldSheet({super.key, required this.controller, this.initialTab = 0, this.tabNotifier});

  final MatchController controller;
  final int initialTab;

  /// G12a: the open tab shared with the AI lesson (its value replaces [initialTab]).
  final ValueNotifier<int>? tabNotifier;

  /// Share of the world that is healthy, by population: every country counts (the AI sees them all).
  static double healthyShareOf(Iterable<RegionState> regions) {
    final pop = regions.fold<double>(0, (a, r) => a + r.pop);
    if (pop == 0) return 1.0;
    final taken = regions.fold<double>(0, (a, r) => a + r.pop * (r.aiPresence / 100.0).clamp(0.0, 1.0));
    return (1.0 - taken / pop).clamp(0.0, 1.0);
  }

  @override
  State<WorldSheet> createState() => _WorldSheetState();
}

class _WorldSheetState extends State<WorldSheet> {
  late int _tab = widget.tabNotifier?.value ?? widget.initialTab;

  @override
  void initState() {
    super.initState();
    widget.tabNotifier?.addListener(_followNotifier);
  }

  @override
  void dispose() {
    widget.tabNotifier?.removeListener(_followNotifier);
    super.dispose();
  }

  void _followNotifier() {
    final t = widget.tabNotifier!.value;
    if (mounted && t != _tab) setState(() => _tab = t);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = widget.controller;
    final tabbed = !controller.isRescuer;
    return Material(
      key: const Key('aiworld_screen'),
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            if (tabbed)
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSizes.space12, AppSizes.space8, AppSizes.space12, 0),
                child: WorldTabBar(
                  prefix: 'aiworld', // l10n-ok: key prefix
                  closeKey: const Key('aiworld_close'),
                  tabs: [('globe', l.worldtabsTabWorld), ('tab_isolate', l.worldtabsTabContain), ('research', l.worldtabsTabData)], // l10n-ok: icon ids
                  selected: _tab,
                  onSelect: (i) {
                    setState(() => _tab = i);
                    widget.tabNotifier?.value = i;
                  },
                  onClose: () => Navigator.of(context).pop(),
                ),
              )
            else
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
                  child: !tabbed
                      ? _Body(controller: controller)
                      : switch (_tab) {
                          0 => _Body(controller: controller),
                          1 => _ContainPage(controller: controller),
                          _ => _DataPage(controller: controller),
                        },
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
    final duration = c.durationDays;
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
      key: const Key('aiworld_world'),
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: GlassPanel(
                  key: const Key('aiworld_ring'),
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
        if (c.isRescuer) ...[
          const SizedBox(height: AppSizes.space12),
          _OpponentStrip(controller: c),
        ],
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
          status = l.aiworldContainEta(Plurals.days(l, v.days));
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

/// Tab 2 (AI role): who works on the containment of the AI. The map lights the countries that carry the humans' work (the rule
/// is [contributionOf]); the right side has the expected time (the four states of [containmentView]), the two lines of
/// [rogueNotes] and the "delay the opponent" ad.
class _ContainPage extends StatelessWidget {
  const _ContainPage({required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final repo = GameRepository.instance;
    final c = controller;
    final s = c.state;
    final exposed = (repo.balanceConstants['exposedPresenceThreshold'] as num).toDouble();
    final alert = (repo.actionsRaw['rules']['statusAlertOversight'] as num).toDouble();
    final stealth = s.globalVars.aiStealth;
    final contributions = {
      for (final r in s.regions.values) r.id: contributionOf(r, stealth: stealth, exposedThreshold: exposed, alertOversight: alert),
    };
    final notes = rogueNotes(
      attention: s.globalVars.attention,
      breached: c.breachedCount,
      oversightGlobal: s.globalVars.oversightGlobal,
      stealth: stealth,
      delayDays: s.cooldowns['opponent_paused_days'] ?? 0,
      th: (repo.freePlayRaw['worldTabs'] as Map).cast<String, dynamic>(),
    );
    final texts = noteTexts(l, notes, rescuer: false);
    return Row(
      key: const Key('aiworld_contain'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 6,
          child: GlassPanel(
            padding: const EdgeInsets.all(AppSizes.space12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.worldtabsContainMapTitle, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.text)),
                const SizedBox(height: AppSizes.space8),
                Expanded(child: MiniWorldMap(mapKey: const Key('aiworld_contain_map'), painter: ContributionMapPainter(geometry: MiniWorldMap.geometry, contributions: contributions))),
                const SizedBox(height: AppSizes.space8),
                Row(
                  key: const Key('aiworld_contain_legend'),
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Flexible(child: LegendSwatch(color: ContributionMapPainter.campaign, text: l.worldtabsLegendCampaign)),
                    Flexible(child: LegendSwatch(color: ContributionMapPainter.oversight, text: l.worldtabsLegendOversight)),
                    Flexible(child: LegendSwatch(color: ContributionMapPainter.quiet, text: l.worldtabsLegendQuiet)),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSizes.space12),
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OpponentStrip(controller: c),
                const SizedBox(height: AppSizes.space8),
                NotesCard(upTitle: l.worldtabsSpeedsTitle, upText: texts.up, downTitle: l.worldtabsSlowsTitle, downText: texts.down, upGood: false),
                const SizedBox(height: AppSizes.space8),
                DelayOpponentSection(controller: c),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Tab 3 (AI role): the countries by AI presence (strongest first) and the chart of the presence over the days.
class _DataPage extends StatelessWidget {
  const _DataPage({required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final repo = GameRepository.instance;
    final c = controller;
    final t = (repo.actionsRaw['rules']['breachPresence'] as num).toDouble();
    final rows = byPresence(c.state.regions.values);
    final duration = c.durationDays;
    return Row(
      key: const Key('aiworld_data'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 6,
          child: GlassPanel(
            padding: const EdgeInsets.all(AppSizes.space8),
            child: Column(
              children: [
                Row(children: [
                  tableCell(l.worldtabsColCountry, flex: 4, style: tableHeaderStyle, align: TextAlign.start),
                  tableCell(l.worldtabsColContinent, flex: 3, style: tableHeaderStyle, align: TextAlign.start),
                  tableCell(l.worldtabsColPresence, flex: 2, style: tableHeaderStyle),
                  tableCell(l.worldtabsColStatus, flex: 3, style: tableHeaderStyle),
                ]),
                const Divider(height: 8),
                Expanded(
                  child: ListView.builder(
                    key: const Key('aiworld_table'),
                    itemCount: rows.length,
                    itemBuilder: (context, i) {
                      final r = rows[i];
                      final breached = r.aiPresence >= t;
                      final contained = !breached && c.state.breachedRegionIds.contains(r.id);
                      return Padding(
                        key: Key('aiworld_row_${r.id}'),
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(children: [
                          tableCell(MatchController.regionNameFor(r.id, lang), flex: 4, align: TextAlign.start, style: const TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold)),
                          tableCell(continentNameFor(r.continent, lang), flex: 3, align: TextAlign.start, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
                          tableCell(nf.pct(r.aiPresence), flex: 2, style: TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: r.aiPresence > 0 ? AppColors.presence : AppColors.textMuted)),
                          tableCell(
                            breached ? l.worldtabsStatusBreached : (contained ? l.worldtabsStatusContained : '–'), // l10n-ok: empty mark
                            flex: 3,
                            style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: breached ? AppColors.presence : (contained ? AppColors.success : AppColors.textMuted)),
                          ),
                        ]),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSizes.space12),
        Expanded(
          flex: 5,
          child: ChartPanel(
            chartKey: const Key('aiworld_chart'),
            title: l.worldtabsChartTitle,
            points: [for (final p in c.presenceHistory) (p.day, p.presence)],
            totalDays: duration,
            color: AppColors.presence,
          ),
        ),
      ],
    );
  }
}
