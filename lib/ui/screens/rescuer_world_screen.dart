import 'dart:math' as math;
import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import '../widgets/hook_ad_button.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../map/world_geometry.dart';
import '../map/world_network.dart';

/// The five filters of the intelligence map (docs/G11_SPEC.md 4.2).
enum IntelFilter { presence, oversight, trust, cables, teams }

/// The rescuer's World screen (docs/G11_SPEC.md 4.2), four tabs: World (the healthy share of the known world and the main
/// numbers), Authority (the number, why it fell last, what it loses each day by cause), Intelligence (a map with five
/// filters: presence, oversight, trust, cables, teams - grey means no information) and Data (a table of the known countries).
class RescuerWorldScreen extends StatefulWidget {
  const RescuerWorldScreen({super.key, required this.controller, this.initialTab = 0, this.initialFilter = IntelFilter.presence, this.onClose});
  final MatchController controller;
  final int initialTab;
  final IntelFilter initialFilter;
  final VoidCallback? onClose;

  @override
  State<RescuerWorldScreen> createState() => _RescuerWorldScreenState();
}

class _RescuerWorldScreenState extends State<RescuerWorldScreen> {
  late int _tab = widget.initialTab;
  late IntelFilter _filter = widget.initialFilter;

  MatchController get c => widget.controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final tabs = [
      ('globe', l.rworldTabWorld),
      ('authority', l.rworldTabAuthority),
      ('intel', l.rworldTabIntel),
      ('research', l.rworldTabData),
    ];
    return Material(
      key: const Key('rworld_screen'),
      color: AppColors.sea.withValues(alpha: 0.95),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space12, AppSizes.space8, AppSizes.space12, AppSizes.space8),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    key: const Key('rworld_close'),
                    tooltip: l.aiClose,
                    onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, color: AppColors.text),
                  ),
                  const SizedBox(width: AppSizes.space4),
                  Expanded(
                    child: Row(
                      children: [
                        for (var i = 0; i < tabs.length; i++) ...[
                          Expanded(child: _Tab(key: Key('rworld_tab_$i'), iconId: tabs[i].$1, label: tabs[i].$2, selected: i == _tab, onTap: () => setState(() => _tab = i))),
                          if (i < tabs.length - 1) const SizedBox(width: AppSizes.space4),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSizes.space8),
              Expanded(
                child: switch (_tab) {
                  0 => WorldTab(controller: c),
                  1 => AuthorityTab(controller: c),
                  2 => IntelTab(controller: c, filter: _filter, onFilter: (f) => setState(() => _filter = f)),
                  _ => DataTab(controller: c),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({super.key, required this.iconId, required this.label, required this.selected, required this.onTap});
  final String iconId;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.sea : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: selected ? AppColors.primary : AppColors.cardBorder),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            SvgIcon(iconId, size: 20, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: color)),
          ]),
        ),
      ),
    );
  }
}

BoxDecoration _card() => BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.cardBorder));

/// Healthy share of the known world, by population (the unknown countries are not guessed at).
double healthyShare(Iterable<RegionState> regions) {
  final known = regions.where((r) => r.isRevealed).toList();
  final pop = known.fold<double>(0, (a, r) => a + r.pop);
  if (pop == 0) return 1.0;
  final infected = known.fold<double>(0, (a, r) => a + r.pop * (r.aiPresence / 100.0).clamp(0.0, 1.0));
  return (1.0 - infected / pop).clamp(0.0, 1.0);
}

/// World tab: the ring of the healthy share and the main numbers.
class WorldTab extends StatelessWidget {
  const WorldTab({super.key, required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final c = controller;
    final regions = c.state.regions.values;
    final healthy = healthyShare(regions);
    final threshold = (GameRepository.instance.actionsRaw['rules']['breachPresence'] as num).toDouble();
    final infectedKnown = regions.where((r) => r.isRevealed && r.aiPresence >= threshold).length;
    final daysLeft = (GameRepository.instance.getScenario(c.scenarioId)?['durationDays'] as num? ?? 240).toInt() - c.state.day;

    Widget stat(Key k, String label, String value, Color color) => Container(
          key: k,
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space8),
          decoration: _card(),
          child: Row(children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary))),
            Text(value, style: TextStyle(fontSize: AppSizes.fontBodyLarge, fontWeight: FontWeight.bold, color: color)),
          ]),
        );

    return Row(
      key: const Key('rworld_world'),
      children: [
        Expanded(
          flex: 4,
          child: Container(
            decoration: _card(),
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: Padding(
                  padding: const EdgeInsets.all(AppSizes.space16),
                  child: CustomPaint(
                    painter: _RingPainter(healthy, AppColors.success, AppColors.warning),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(nf.pct(healthy * 100), key: const Key('rworld_healthy'), style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: AppColors.text)),
                          Text(l.rworldHealthy, style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.success, fontWeight: FontWeight.bold)),
                          Text(l.rworldHealthyNote, textAlign: TextAlign.center, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted)),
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
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              stat(const Key('rworld_known'), l.rworldKnown, '${nf.n(regions.where((r) => r.isRevealed).length)}/${nf.n(regions.length)}', AppColors.primary), // l10n-ok: numbers
              stat(const Key('rworld_infected'), l.rworldInfectedKnown, nf.n(infectedKnown), AppColors.presence),
              stat(const Key('rworld_days'), l.rworldDaysLeft, nf.n(daysLeft), AppColors.text),
              stat(const Key('rworld_danger'), l.rworldDanger, nf.pct(c.state.globalVars.lossOfControl), AppColors.warning),
              stat(const Key('rworld_contain'), l.rworldContainment, nf.pct(c.state.globalVars.containmentProgress), AppColors.success),
            ],
          ),
        ),
      ],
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
    final r = math.min(size.width, size.height) / 2 - 8;
    final center = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: center, radius: r);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 16
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(rect, 0, 2 * math.pi, false, base..color = bad.withValues(alpha: 0.55));
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * healthy, false, base..color = good);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) => old.healthy != healthy;
}

/// Authority tab: the number with its bar, why it fell last, and what it loses each day by cause.
class AuthorityTab extends StatelessWidget {
  const AuthorityTab({super.key, required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final c = controller;
    final b = c.authorityBreakdown;
    final loss = c.authorityLoss;
    final lossText = loss == null
        ? l.controlLossNone
        : switch (loss.kind) {
            'panic_attention' => l.lossPanicAttention,
            'panic_spread' => l.lossPanicSpread,
            'panic_isolation' => l.lossPanicIsolation,
            _ => l.lossRebellion(loss.regionId == null ? '' : MatchController.regionNameFor(loss.regionId!, lang)),
          };
    Widget drain(Key k, String label, double v, Color color) => Row(
          key: k,
          children: [
            Expanded(flex: 3, child: Text(label, style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary))),
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: (v / 0.5).clamp(0.0, 1.0), minHeight: 8, backgroundColor: AppColors.card, valueColor: AlwaysStoppedAnimation<Color>(color)),
              ),
            ),
            const SizedBox(width: AppSizes.space8),
            SizedBox(width: 48, child: Text(v == 0 ? '0' : '−${nf.d1(v)}', textAlign: TextAlign.end, style: TextStyle(fontWeight: FontWeight.bold, color: v == 0 ? AppColors.textMuted : color))), // l10n-ok: sign and number
          ],
        );

    return Row(
      key: const Key('rworld_authority'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          flex: 4,
          child: Container(
            padding: const EdgeInsets.all(AppSizes.space16),
            decoration: _card(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l.rworldAuthorityNow, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary)),
                const SizedBox(height: AppSizes.space4),
                Text(nf.n(c.authority), key: const Key('rworld_authority_value'), textAlign: TextAlign.center, style: TextStyle(fontSize: 56, fontWeight: FontWeight.bold, color: c.authority < 30 ? AppColors.warning : AppColors.primary)),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: (c.authority / c.authorityMax).clamp(0.0, 1.0), minHeight: 10, backgroundColor: AppColors.card, valueColor: AlwaysStoppedAnimation<Color>(c.authority < 30 ? AppColors.warning : AppColors.primary)),
                ),
                const SizedBox(height: AppSizes.space12),
                Text(l.controlLastLoss, textAlign: TextAlign.center, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted)),
                Text(lossText, key: const Key('rworld_loss'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.warning)),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppSizes.space12),
        Expanded(
          flex: 5,
          child: Container(
            padding: const EdgeInsets.all(AppSizes.space16),
            decoration: _card(),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(b == null || b.total == 0 ? l.rworldDrainNone : l.rworldAuthorityDaily, key: const Key('rworld_drain_title'), style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: AppSizes.space12),
                drain(const Key('drain_attention'), l.rworldDrainAttention, b?.attention ?? 0, AppColors.warning),
                const SizedBox(height: AppSizes.space8),
                drain(const Key('drain_spread'), l.rworldDrainSpread, b?.spread ?? 0, AppColors.presence),
                const SizedBox(height: AppSizes.space8),
                drain(const Key('drain_isolation'), l.rworldDrainIsolation, b?.isolation ?? 0, AppColors.secondary),
                const SizedBox(height: AppSizes.space16),
                Text(l.rworldAuthorityHint, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.4)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The colour of one country on the intelligence map for [filter]; null = no information (grey).
Color? intelColor(RegionState r, IntelFilter filter) {
  if (!r.isRevealed) return null;
  switch (filter) {
    case IntelFilter.presence:
      return Color.lerp(const Color(0xFF16243A), AppColors.presence, (r.aiPresence / 100.0).clamp(0.0, 1.0) * 0.9 + 0.1);
    case IntelFilter.oversight:
      return Color.lerp(const Color(0xFF16243A), AppColors.oversight, (r.oversight / 100.0).clamp(0.0, 1.0) * 0.9 + 0.1);
    case IntelFilter.trust:
      return Color.lerp(AppColors.warning, AppColors.success, (r.trust / 100.0).clamp(0.0, 1.0));
    case IntelFilter.cables:
    case IntelFilter.teams:
      return const Color(0xFF1E314F);
  }
}

/// Intelligence tab: the map coloured by the chosen filter, with five filter chips and a legend. Grey = no information.
class IntelTab extends StatelessWidget {
  const IntelTab({super.key, required this.controller, required this.filter, required this.onFilter});
  final MatchController controller;
  final IntelFilter filter;
  final ValueChanged<IntelFilter> onFilter;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = {
      IntelFilter.presence: l.rworldFilterPresence,
      IntelFilter.oversight: l.rworldFilterOversight,
      IntelFilter.trust: l.rworldFilterTrust,
      IntelFilter.cables: l.rworldFilterCables,
      IntelFilter.teams: l.rworldFilterTeams,
    };
    final repo = GameRepository.instance;
    final geo = WorldGeometry.fromJson(repo.regionsRaw);
    final net = WorldNetwork.fromJson(repo.networkRaw, geo);
    return Column(
      key: const Key('rworld_intel'),
      children: [
        Row(
          children: [
            for (final f in IntelFilter.values) ...[
              ChoiceChip(key: Key('filter_${f.name}'), label: Text(labels[f]!), selected: filter == f, onSelected: (_) => onFilter(f)),
              const SizedBox(width: AppSizes.space8),
            ],
            const Spacer(),
            HookAdButton(controller: controller, hookId: 'intel_report', label: l.adIntel, enabled: controller.state.regions.values.any((r) => !r.isRevealed)),
            const SizedBox(width: AppSizes.space8),
            Flexible(child: Text(l.rworldGrayNote, key: const Key('intel_gray_note'), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted))),
          ],
        ),
        const SizedBox(height: AppSizes.space8),
        Expanded(
          child: Container(
            decoration: BoxDecoration(color: AppColors.sea, borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.cardBorder)),
            clipBehavior: Clip.antiAlias,
            child: FittedBox(
              fit: BoxFit.contain,
              child: SizedBox(
                width: WorldGeometry.size.width,
                height: WorldGeometry.size.height,
                child: CustomPaint(
                  key: Key('intel_map_${filter.name}'),
                  painter: IntelMapPainter(geometry: geo, network: net, controller: controller, filter: filter),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSizes.space4),
        _Legend(filter: filter),
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.filter});
  final IntelFilter filter;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    Widget swatch(Color c, String t) => Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 14, height: 10, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 4),
          Text(t, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
        ]);
    final items = switch (filter) {
      IntelFilter.cables => [swatch(AppColors.primary, l.rworldCableOk), swatch(AppColors.warning, l.rworldCableCut)],
      IntelFilter.teams => [swatch(AppColors.bubble, l.rworldTeamGoing)],
      _ => [
          swatch(intelColor(_sample(0), filter) ?? Colors.grey, l.rworldLegendLow),
          swatch(intelColor(_sample(100), filter) ?? Colors.grey, l.rworldLegendHigh),
        ],
    };
    return Row(key: const Key('intel_legend'), mainAxisAlignment: MainAxisAlignment.center, children: [for (final w in items) Padding(padding: const EdgeInsets.symmetric(horizontal: 8), child: w)]);
  }

  RegionState _sample(double v) => RegionState(id: 'x', continent: 'x', tags: const [], compute: 0, connectivity: 0, pop: 1, col: 0, row: 0, aiPresence: v, oversight: v, trust: v, isRevealed: true);
}

/// Paints the countries in the colour of the filter (grey when unknown), the cables with their cut state, and the teams.
class IntelMapPainter extends CustomPainter {
  IntelMapPainter({required this.geometry, required this.network, required this.controller, required this.filter});
  final WorldGeometry geometry;
  final WorldNetwork network;
  final MatchController controller;
  final IntelFilter filter;

  static const Color unknown = Color(0xFF3A4252);

  @override
  void paint(Canvas canvas, Size size) {
    final s = controller.state;
    final fill = Paint();
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..color = const Color(0x55A5B8D8);
    for (final wr in geometry.regions.values) {
      final r = s.regions[wr.id];
      final color = r == null ? null : intelColor(r, filter);
      canvas.drawPath(wr.coarsePath, fill..color = color ?? unknown);
      canvas.drawPath(wr.coarsePath, border);
    }

    if (filter == IntelFilter.cables) {
      final ok = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = AppColors.primary.withValues(alpha: 0.9);
      final cut = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..color = AppColors.warning;
      for (final cable in network.cables) {
        final isCut = (s.isolations[cable.a]?.contains('cable') ?? false) || (s.isolations[cable.b]?.contains('cable') ?? false);
        canvas.drawPath(cable.path, isCut ? cut : ok);
      }
      for (final p in network.landings) {
        canvas.drawCircle(p, 3, Paint()..color = const Color(0xFFEAF2FF));
      }
    }

    if (filter == IntelFilter.teams) {
      final base = s.baseRegionId == null ? null : geometry.regions[s.baseRegionId!];
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = AppColors.bubble.withValues(alpha: 0.85);
      final dot = Paint()..color = AppColors.bubble;
      if (base != null) canvas.drawCircle(base.centroid, 7, Paint()..color = AppColors.primary);
      for (final t in s.teams) {
        final target = t.targetId == null ? null : geometry.regions[t.targetId!];
        if (target == null) continue;
        if (base != null) canvas.drawLine(base.centroid, target.centroid, line);
        canvas.drawCircle(target.centroid, 9, dot);
        final tp = TextPainter(
          text: TextSpan(text: '${t.id + 1}', style: const TextStyle(color: AppColors.sea, fontSize: 11, fontWeight: FontWeight.bold)), // l10n-ok: team number
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, target.centroid - Offset(tp.width / 2, tp.height / 2));
      }
    }
  }

  @override
  bool shouldRepaint(covariant IntelMapPainter old) => true;
}

/// Data tab: the known countries as a table (the unknown ones are only counted).
class DataTab extends StatelessWidget {
  const DataTab({super.key, required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final c = controller;
    final known = c.state.regions.values.where((r) => r.isRevealed).toList()..sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
    final unknownCount = c.state.regions.length - known.length;
    const hs = TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: AppColors.textSecondary);
    Widget cell(String t, {int flex = 1, TextStyle? style, TextAlign align = TextAlign.center}) =>
        Expanded(flex: flex, child: Text(t, textAlign: align, maxLines: 1, overflow: TextOverflow.ellipsis, style: style ?? const TextStyle(fontSize: AppSizes.fontBodySmall)));
    return Container(
      key: const Key('rworld_data'),
      padding: const EdgeInsets.all(AppSizes.space8),
      decoration: _card(),
      child: Column(
        children: [
          Row(children: [
            cell(l.rworldColRegion, flex: 3, style: hs, align: TextAlign.start),
            cell(l.rworldColPresence, style: hs),
            cell(l.rworldColOversight, style: hs),
            cell(l.rworldColTrust, style: hs),
            cell(l.rworldColEconomy, style: hs),
          ]),
          const Divider(height: 8),
          Expanded(
            child: ListView.builder(
              itemCount: known.length,
              itemBuilder: (context, i) {
                final r = known[i];
                return Padding(
                  key: Key('data_${r.id}'),
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    cell(MatchController.regionNameFor(r.id, lang), flex: 3, align: TextAlign.start, style: const TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold)),
                    cell(nf.n(r.aiPresence), style: TextStyle(fontSize: AppSizes.fontBodySmall, color: r.aiPresence > 0 ? AppColors.presence : AppColors.textMuted, fontWeight: FontWeight.bold)),
                    cell(nf.n(r.oversight)),
                    cell(nf.n(r.trust)),
                    cell(nf.n(r.economy)),
                  ]),
                );
              },
            ),
          ),
          if (unknownCount > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(l.rworldDataUnknown(nf.n(unknownCount)), key: const Key('data_unknown'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted)),
            ),
        ],
      ),
    );
  }
}
