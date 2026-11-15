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
import '../widgets/glass_panel.dart';
import 'ai_screen.dart';
import '../../core/plurals.dart';
import '../widgets/glossary.dart';

/// The rescuer's control screen (docs/G11_SPEC.md 4.2), over the map. It is the [AiScreen] with other tabs: Control (what
/// has been found out about the AI + the research and governance tree), Isolate (cut internet / cables, jam satellites
/// per continent + the infrastructure tree; per country on the country sheet), Response (society and response tree) and
/// Operations (teams that travel to a country and investigate it). Its four bars: points, spread rate, danger,
/// rebellion risk - they live here, not on the map (D91).
class ControlScreen extends StatelessWidget {
  const ControlScreen({super.key, required this.controller, this.initialTab = 0, this.onClose, this.tabNotifier, this.onNodeSelected});
  final MatchController controller;

  /// G12a (the lessons): a node was touched.
  final ValueChanged<String>? onNodeSelected;
  final int initialTab;
  final VoidCallback? onClose;

  /// G11n: the open tab shared with the rescuer's lesson.
  final ValueNotifier<int>? tabNotifier;

  @override
  Widget build(BuildContext context) {
    return AiScreen(
      tabNotifier: tabNotifier,
      onNodeSelected: onNodeSelected,
      controller: controller,
      initialTab: initialTab,
      onClose: onClose,
      showAuthority: true,
      tabsBuilder: (l) => [
        AiTabSpec(
          iconId: 'tab_control',
          label: l.controlTabControl,
          branches: const ['research', 'governance'],
          header: (context, c) => DiscoveredInfoStrip(controller: c),
        ),
        AiTabSpec(iconId: 'tab_isolate', label: l.controlTabIsolate, builder: (context, c) => ContinentCuts(controller: c)),
        AiTabSpec(iconId: 'tab_response', label: l.controlTabResponse, branches: const ['infrastructure', 'society', 'response']),
        AiTabSpec(iconId: 'tab_ops', label: l.controlTabOps, builder: (context, c) => OperationsTab(controller: c)),
      ],
      barsBuilder: (l, c) => RescuerBars(controller: c),
    );
  }
}

/// Icon of a channel: the bolt cutter for the internet, the plug for cables, the satellite for jamming.
String _channelIcon(String ch) => switch (ch) { 'fibre' => 'tab_isolate', 'cable' => 'cable', _ => 'satellite' }; // l10n-ok: icon ids

String _t(dynamic m, String lang) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';

/// What the rescuer knows about the AI: its type (after a few investigations), how many countries are known, why authority
/// fell last.
class DiscoveredInfoStrip extends StatelessWidget {
  const DiscoveredInfoStrip({super.key, required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final c = controller;
    final type = c.aiTypeData;
    final typeLine = c.typeRevealed && type != null
        ? l.controlTypeKnown(_t(type['name'], lang))
        : l.controlTypeUnknown;
    final ruleLine = c.typeRevealed && type != null
        ? '${_t((type['rule'] as Map)['name'], lang)}: ${_t((type['rule'] as Map)['description'], lang)}' // l10n-ok: data text
        : l.controlTypeHint(nf.n(c.typeRevealAt));
    final loss = c.authorityLoss;
    String lossText() {
      if (loss == null) return l.controlLossNone;
      return switch (loss.kind) {
        'panic_attention' => l.lossPanicAttention,
        'panic_spread' => l.lossPanicSpread,
        'panic_isolation' => l.lossPanicIsolation,
        _ => l.lossRebellion(loss.regionId == null ? '' : MatchController.regionNameFor(loss.regionId!, lang)),
      };
    }

    return Container(
      key: const Key('control_info'),
      padding: const EdgeInsets.all(AppSizes.space8),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.cardBorder)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(typeLine, key: const Key('control_type'), style: TextStyle(fontWeight: FontWeight.bold, color: c.typeRevealed ? AppColors.primary : AppColors.textSecondary)),
                Text(ruleLine, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.3)),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.space12),
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.controlKnownCount(nf.n(state(c).regions.values.where((r) => r.isRevealed).length), nf.n(state(c).regions.length)),
                    key: const Key('control_known'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall)),
                Text(l.controlLastLoss, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted)),
                Text(lossText(), key: const Key('control_loss'), style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.warning, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  MatchState state(MatchController c) => c.state;
}

/// The isolation tab (G11j): seven big cards, one per continent, each with three clear switches (cut the internet / cut the
/// cables / jam the satellites) showing their daily cost and state - all the countries of the continent, some of them, or
/// open. A continent that is cut is tinted on the map. Cuts of one country stay on its own sheet.
class ContinentCuts extends StatelessWidget {
  const ContinentCuts({super.key, required this.controller});
  final MatchController controller;

  static const List<(String, String)> channels = [('fibre', 'fibre'), ('cable', 'cable'), ('sat', 'sat')];

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final c = controller;
    final continents = (GameRepository.instance.regionsRaw['continents'] as List).cast<Map<String, dynamic>>();

    return Column(
      key: const Key('continent_cuts'),
      children: [
        Row(children: [
          Expanded(child: Text(l.isolateHint, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.3))),
          const SizedBox(width: AppSizes.space8),
          Text(
            c.activeIsolationCount == 0 ? l.isolateNone : l.isolateActive(nf.n(c.activeIsolationCount)),
            key: const Key('isolation_upkeep'),
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall, color: c.activeIsolationCount == 0 ? AppColors.textSecondary : AppColors.warning),
          ),
        ]),
        const SizedBox(height: AppSizes.space8),
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            // wide area: 4 cards over 3; narrow: 2 per row (the page scrolls when the cards need more height than there is)
            final cols = box.maxWidth >= 760 ? 4 : 2;
            final rows = (continents.length / cols).ceil();
            const gap = AppSizes.space8;
            final cardW = (box.maxWidth - gap * (cols - 1)) / cols;
            final cardH = ((box.maxHeight - gap * (rows - 1)) / rows).clamp(IsolationCard.minHeight, 400.0);
            return SingleChildScrollView(
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final k in continents) SizedBox(width: cardW, height: cardH, child: IsolationCard(controller: c, continent: k, lang: lang)),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }
}

/// One continent: its name and colour, how many of its countries are cut at all, and the three switches.
class IsolationCard extends StatelessWidget {
  const IsolationCard({super.key, required this.controller, required this.continent, required this.lang});
  final MatchController controller;
  final Map<String, dynamic> continent;
  final String lang;

  static const double minHeight = 192.0; // G12b: three switch rows of at least 48 dp each

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final c = controller;
    final id = continent['id'] as String;
    final color = Color(int.parse((continent['color'] as String).substring(1), radix: 16) | 0xFF000000);
    final inside = c.state.regions.values.where((r) => r.continent == id).toList();
    final cutAny = inside.where((r) => c.isolationsOf(r.id).isNotEmpty).length;
    String label(String ch) => switch (ch) { 'fibre' => l.isolateFibre, 'cable' => l.isolateCable, _ => l.isolateSat };

    return GlassPanel(
      key: Key('continent_$id'),
      accent: color,
      selected: cutAny > 0,
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(children: [
            Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: AppSizes.space8),
            Expanded(child: Text(_t(continent['name'], lang), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge, color: AppColors.text))),
            Text('${nf.n(cutAny)}/${nf.n(inside.length)}', key: Key('continent_count_$id'), style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall, color: cutAny > 0 ? AppColors.warning : AppColors.textMuted)), // l10n-ok: numbers
          ]),
          const SizedBox(height: AppSizes.space4),
          for (final (ch, _) in ContinentCuts.channels)
            Expanded(
              child: Builder(builder: (context) {
                final on = inside.where((r) => c.isolationsOf(r.id).contains(ch)).length;
                final all = on == inside.length;
                final some = on > 0 && !all;
                // G12: one payment, for the countries not cut yet; a justified continent pays half
                final q = c.isolationQuote(continent: id, channel: ch);
                final payLine = all ? '' : '${l.isolatePay(nf.n(q.payment), nf.n(c.isolationAuthorityPer10Days(ch, countries: inside.length - on, justified: q.justified)))} · '; // l10n-ok: ARB text and separator
                final stateText = all ? l.isolateStateAll : (some ? l.isolateStateSome(nf.n(on), Plurals.countries(l, inside.length)) : l.isolateStateOff);
                final active = all || some;
                final locked = active ? c.isolationLockedDays(id, ch) : 0; // G11o: committed for a week
                var lockNote = '';
                if (locked > 0) lockNote = ' · ${l.isolateLocked(Plurals.days(l, locked))}'; // l10n-ok: separator and ARB text
                if (active && inside.any((r) => c.isolationsOf(r.id).contains(ch) && c.isolationJustified(r.id, ch))) lockNote += ' · ${l.isolateJustified}'; // l10n-ok: separator and ARB text (G11p)
                return InkWell(
                  key: Key('cut_${id}_$ch'),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                  onTap: all && locked > 0 ? null : () => c.setIsolation(continent: id, channel: ch, on: !all),
                  child: Row(children: [
                    SvgIcon(_channelIcon(ch), size: 18, color: active ? AppColors.warning : AppColors.textSecondary),
                    const SizedBox(width: AppSizes.space8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label(ch), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: AppColors.text)),
                          Text(active ? '$payLine$stateText$lockNote' : payLine.replaceAll(RegExp(r' · $'), ''), maxLines: 1, overflow: TextOverflow.ellipsis, key: Key('cut_state_${id}_$ch'), style: TextStyle(fontSize: AppSizes.fontCaption, color: active ? AppColors.warning : AppColors.textMuted)), // l10n-ok: ARB texts
                        ],
                      ),
                    ),
                    _Pill(on: all, partial: some),
                  ]),
                );
              }),
            ),
        ],
      ),
    );
  }
}

/// A switch drawn in code: off (grey), some countries (half, amber), all (on, red).
class _Pill extends StatelessWidget {
  const _Pill({required this.on, required this.partial});
  final bool on;
  final bool partial;

  @override
  Widget build(BuildContext context) {
    final color = on ? AppColors.warning : (partial ? AppColors.bubble : AppColors.textMuted);
    return Container(
      width: 40,
      height: 22,
      padding: const EdgeInsets.all(2),
      alignment: on ? AlignmentDirectional.centerEnd : (partial ? Alignment.center : AlignmentDirectional.centerStart),
      decoration: BoxDecoration(color: color.withValues(alpha: on || partial ? 0.35 : 0.15), borderRadius: BorderRadius.circular(AppSizes.radiusPill), border: Border.all(color: color)),
      child: Container(width: 16, height: 16, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    );
  }
}

String _payText(AppLocalizations l, NumFmt nf, MatchController c, String regionId, String ch) {
  final q = c.isolationQuote(regionId: regionId, channel: ch);
  return l.isolatePay(nf.n(q.payment), nf.n(c.isolationAuthorityPer10Days(ch, countries: 1, justified: q.justified)));
}

/// The three channel toggles of one country (used on the country sheet): cut internet, cut cables, jam satellites.
class CountryCuts extends StatelessWidget {
  const CountryCuts({super.key, required this.controller, required this.regionId});
  final MatchController controller;
  final String regionId;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final c = controller;
    final cuts = c.isolationsOf(regionId);
    String label(String ch) => switch (ch) { 'fibre' => l.isolateFibre, 'cable' => l.isolateCable, _ => l.isolateSat };
    final justified = c.countryJustified(regionId); // G11p: a known infected country
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          key: Key('country_cuts_$regionId'),
          spacing: AppSizes.space8,
          runSpacing: AppSizes.space4,
          children: [
            for (final ch in const ['fibre', 'cable', 'sat'])
              FilterChip(
                key: Key('country_cut_$ch'),
                selected: cuts.contains(ch),
                avatar: SvgIcon(_channelIcon(ch), size: 16, color: cuts.contains(ch) ? AppColors.sea : AppColors.textSecondary),
                label: Text('${label(ch)} · ${cuts.contains(ch) ? l.isolateStateAll : _payText(l, nf, c, regionId, ch)}'), // l10n-ok: ARB texts
                onSelected: (v) => c.setIsolation(regionId: regionId, channel: ch, on: v),
              ),
          ],
        ),
        const SizedBox(height: AppSizes.space4),
        if (justified)
          Text(l.isolateJustifiednote, key: const Key('country_cut_justified'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.success))
        else
          Text(l.isolatePreventivenote, key: const Key('country_cut_preventive'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted)),
      ],
    );
  }
}

/// Operations: the teams (idle / on the way / investigating) and the countries that are still "???". Tapping "send" next to
/// a country sends the first idle team there; the days the trip takes are shown first.
class OperationsTab extends StatelessWidget {
  const OperationsTab({super.key, required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final c = controller;
    final unknown = c.state.regions.values.where((r) => !r.isRevealed).toList()
      ..sort((a, b) => (c.teamDays(a.id) ?? 0).compareTo(c.teamDays(b.id) ?? 0));
    final idle = c.teams.where((t) => t.isIdle).toList();

    Widget teamCard(TeamState t) {
      final target = t.targetId == null ? '' : MatchController.regionNameFor(t.targetId!, lang);
      final text = switch (t.phase) {
        TeamState.travel => l.opsTravel(target, Plurals.days(l, t.daysLeft)),
        TeamState.investigate => l.opsInvestigate(target, Plurals.days(l, t.daysLeft)),
        _ => l.opsIdle,
      };
      final busy = !t.isIdle;
      final card = Container(
        key: Key('team_${t.id}'),
        padding: const EdgeInsets.all(AppSizes.space8),
        decoration: BoxDecoration(
          color: busy ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: busy ? AppColors.primary : AppColors.cardBorder),
        ),
        child: Row(children: [
          const SvgIcon('tab_ops', size: 26, color: AppColors.primary),
          const SizedBox(width: AppSizes.space8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.opsTeam(nf.n(t.id + 1)), style: const TextStyle(fontWeight: FontWeight.bold)),
              Text(text, key: Key('team_${t.id}_state'), style: TextStyle(fontSize: AppSizes.fontBodySmall, color: busy ? AppColors.primary : AppColors.textSecondary)),
            ]),
          ),
        ]),
      );
      if (busy) return card;
      // an idle team can be dragged onto a country of the list ("send" stays as the alternative)
      return Draggable<int>(
        key: Key('drag_team_${t.id}'),
        data: t.id,
        feedback: Material(color: Colors.transparent, child: SizedBox(width: 230, child: Opacity(opacity: 0.9, child: card))),
        childWhenDragging: Opacity(opacity: 0.35, child: card),
        child: card,
      );
    }

    return Row(
      key: const Key('ops_tab'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 250,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(l.opsTitle, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            Text(l.opsDragHint, key: const Key('ops_drag_hint'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted, height: 1.3)),
            const SizedBox(height: AppSizes.space4),
            for (final t in c.teams) ...[teamCard(t), const SizedBox(height: AppSizes.space8)],
            if (c.canBuyExtraTeam) HookAdButton(controller: c, hookId: 'extra_team', label: l.adExtraTeam),
          ]),
        ),
        const SizedBox(width: AppSizes.space12),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSizes.space8),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.cardBorder)),
            child: unknown.isEmpty
                ? Center(child: Text(l.opsAllKnown, style: const TextStyle(color: AppColors.textSecondary)))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(idle.isEmpty ? l.opsNoTeam : l.opsUnknownTitle, key: const Key('ops_unknown_title'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                      const SizedBox(height: AppSizes.space4),
                      Expanded(
                        child: ListView(
                          children: [
                            for (final r in unknown)
                              DragTarget<int>(
                                key: Key('drop_${r.id}'),
                                onWillAcceptWithDetails: (d) => c.teams.any((t) => t.id == d.data && t.isIdle),
                                onAcceptWithDetails: (d) => c.sendTeam(d.data, r.id),
                                builder: (context, candidates, _) => Container(
                                  decoration: BoxDecoration(
                                    color: candidates.isNotEmpty ? AppColors.primary.withValues(alpha: 0.22) : null,
                                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                  ),
                                  child: ListTile(
                                    key: Key('unknown_${r.id}'),
                                    dense: true,
                                    title: Text(MatchController.regionNameFor(r.id, lang)),
                                    subtitle: Text(l.opsTravelDays(Plurals.days(l, c.teamDays(r.id) ?? 0))),
                                    trailing: FilledButton(
                                      key: Key('send_${r.id}'),
                                      onPressed: idle.isEmpty ? null : () => c.sendTeam(idle.first.id, r.id),
                                      child: Text(l.opsSend),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

/// The rescuer's four bars: points, spread rate, danger, rebellion risk.
class RescuerBars extends StatelessWidget {
  const RescuerBars({super.key, required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final c = controller;
    final pointsMax = (GameRepository.instance.balanceConstants['pointsMax'] as num).toDouble();
    return Row(
      key: const Key('rescuer_bars'),
      children: [
        Expanded(child: GhostBar(key: const Key('bar_points'), label: l.controlBarPoints, value: 100.0 * c.state.globalVars.points / pointsMax, delta: 0, color: AppColors.bubble, onTap: () => Glossary.show(context, c, const ['points']))),
        const SizedBox(width: AppSizes.space12),
        Expanded(child: GhostBar(key: const Key('bar_rate'), label: l.controlBarSpread, value: (c.spreadRate * 10).clamp(0.0, 100.0), delta: 0, color: AppColors.presence, higherIsWorse: true, onTap: () => Glossary.show(context, c, const ['spread']))),
        const SizedBox(width: AppSizes.space12),
        Expanded(child: GhostBar(key: const Key('bar_danger'), label: l.controlBarDanger, value: c.state.globalVars.lossOfControl, delta: 0, color: AppColors.warning, higherIsWorse: true, onTap: () => Glossary.show(context, c, const ['danger']))),
        const SizedBox(width: AppSizes.space12),
        Expanded(child: GhostBar(key: const Key('bar_rebel'), label: l.controlBarRebel, value: c.rebellionRisk, delta: 0, color: AppColors.secondary, higherIsWorse: true, onTap: () => Glossary.show(context, c, const ['authority']))),
      ],
    );
  }
}
