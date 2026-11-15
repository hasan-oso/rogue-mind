import 'package:flutter/material.dart';
import '../widgets/hook_ad_button.dart';
import '../widgets/glossary.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../widgets/hex_node.dart';
import '../../core/plurals.dart';

/// Where each ability of a branch sits on the grid: column = depth in the prerequisite chain, row = order among the
/// nodes of the same depth. Pure, so it is tested without a widget.
class BranchLayout {
  BranchLayout(this.cells, this.columns, this.rows);

  /// ability id -> (column, row)
  final Map<String, (int, int)> cells;
  final int columns;
  final int rows;

  factory BranchLayout.of(List<Map<String, dynamic>> abilities) {
    final byId = {for (final a in abilities) a['id'] as String: a};
    final depth = <String, int>{};
    int depthOf(String id) => depth.putIfAbsent(id, () {
          final req = (byId[id]!['requires'] as List? ?? const []).cast<String>().where(byId.containsKey).toList();
          return req.isEmpty ? 0 : 1 + req.map(depthOf).reduce((a, b) => a > b ? a : b);
        });
    final perColumn = <int, int>{};
    final cells = <String, (int, int)>{};
    for (final a in abilities) {
      final id = a['id'] as String;
      final d = depthOf(id);
      final row = perColumn[d] ?? 0;
      perColumn[d] = row + 1;
      cells[id] = (d, row);
    }
    final cols = perColumn.isEmpty ? 0 : perColumn.keys.reduce((a, b) => a > b ? a : b) + 1;
    final rows = perColumn.isEmpty ? 0 : perColumn.values.reduce((a, b) => a > b ? a : b);
    return BranchLayout(cells, cols, rows);
  }
}

/// One tab of [AiScreen]: ability branches drawn as hexagonal nodes, or a [builder] with its own content.
class AiTabSpec {
  const AiTabSpec({required this.iconId, required this.label, this.branches = const [], this.builder, this.header});
  final String iconId;
  final String label;

  /// Ability categories shown as nodes (empty for a custom tab).
  final List<String> branches;

  /// Own content of the tab (the AI's info, the rescuer's isolation and operations).
  final Widget Function(BuildContext context, MatchController controller)? builder;

  /// A strip above the nodes of a node tab (the rescuer's discovered info, the continent cuts).
  final Widget Function(BuildContext context, MatchController controller)? header;
}

/// The AI screen (docs/G11_SPEC.md 4.1), over the map: four tabs (the AI / spread / abilities / resilience), hexagonal
/// nodes with an icon each in three states, the details of the selected node with its price and an upgrade button, and
/// three bars at the bottom (spread, visibility, capability) that show a ghost piece with the expected effect of the
/// selected node before it is bought.
class AiScreen extends StatefulWidget {
  const AiScreen({super.key, required this.controller, this.initialTab = 0, this.initialSelected, this.onClose, this.tabsBuilder, this.barsBuilder, this.showAuthority = false, this.tabNotifier, this.onNodeSelected});

  /// G12a (the lessons): a node was touched.
  final ValueChanged<String>? onNodeSelected;

  /// Other tabs (the rescuer's control screen, G11d); default: the four tabs of the AI.
  final List<AiTabSpec> Function(AppLocalizations l)? tabsBuilder;

  /// Other bars under the tabs; default: spread, visibility, capability with the ghost of the selected node.
  final Widget Function(AppLocalizations l, MatchController c)? barsBuilder;

  /// Show the authority next to the points (rescuer).
  final bool showAuthority;

  final MatchController controller;
  final int initialTab;
  final String? initialSelected;
  final VoidCallback? onClose;

  /// G11n (the rescuer's lesson): the open tab, shared with the lesson - it can switch the tab, and hears when the player does.
  /// When given, its value replaces [initialTab].
  final ValueNotifier<int>? tabNotifier;

  /// The branches of each node tab.
  static const List<List<String>> tabBranches = [
    [],
    ['replication', 'influence'],
    ['capability'],
    ['stealth', 'resilience'],
  ];

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  late int _tab = widget.tabNotifier?.value ?? widget.initialTab;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.initialSelected;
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

  MatchController get c => widget.controller;

  static String _t(dynamic map, String lang) => map is Map ? (map[lang] ?? map['en'] ?? '').toString() : '$map';

  List<Map<String, dynamic>> get _abilities => GameRepository.instance.abilitiesForRole(c.state.role);

  /// "3/11": owned abilities over all abilities of a tab's branches (null for the info tab).
  String? _ownedCount(List<String> branches) {
    if (branches.isEmpty) return null;
    final list = [for (final a in _abilities) if (branches.contains(a['category'])) a['id'] as String];
    final owned = list.where(c.state.ownedAbilityIds.contains).length;
    final nf = NumFmt.of(context);
    return '${nf.n(owned)}/${nf.n(list.length)}'; // numbers only
  }

  Map<String, dynamic>? _ability(String? id) => id == null ? null : _abilities.where((a) => a['id'] == id).firstOrNull;

  NodeState _stateOf(Map<String, dynamic> a) {
    final owned = c.state.ownedAbilityIds;
    if (owned.contains(a['id'])) return NodeState.owned;
    final reqOk = (a['requires'] as List? ?? const []).every(owned.contains);
    final conflict = (a['conflicts'] as List? ?? const []).any(owned.contains);
    return reqOk && !conflict ? NodeState.available : NodeState.locked;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final specs = widget.tabsBuilder?.call(l) ?? [
      AiTabSpec(iconId: 'tab_ai', label: l.aiTabInfo, builder: (_, ctl) => _InfoTab(controller: ctl)),
      AiTabSpec(iconId: 'tab_spread', label: l.aiTabSpread, branches: AiScreen.tabBranches[1]),
      AiTabSpec(iconId: 'tab_abilities', label: l.aiTabAbilities, branches: AiScreen.tabBranches[2]),
      AiTabSpec(iconId: 'tab_resist', label: l.aiTabResist, branches: AiScreen.tabBranches[3]),
    ];
    final tabs = [for (final s in specs) (s.iconId, s.label)];
    final spec = specs[_tab.clamp(0, specs.length - 1)];
    final selected = _ability(_selected);
    final preview = !c.isRescuer && selected != null && _stateOf(selected) != NodeState.owned ? c.abilityPreview(selected) : null;

    final screen = Material(
      key: const Key('ai_screen'),
      color: AppColors.sea.withValues(alpha: 0.78), // the map shows through at about 22% (reference look)
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(AppSizes.space12, AppSizes.space8, AppSizes.space12, AppSizes.space8),
          child: Column(
            children: [
              // header: close, title with name, tabs, points
              Row(
                children: [
                  IconButton(
                    key: const Key('ai_close'),
                    tooltip: l.aiClose,
                    onPressed: widget.onClose ?? () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close, color: AppColors.text),
                  ),
                  const SizedBox(width: AppSizes.space4),
                  Expanded(
                    child: Row(
                      key: const Key('ai_tabs'),
                      children: [
                        for (var i = 0; i < tabs.length; i++) ...[
                          Expanded(child: _TabButton(key: Key('ai_tab_$i'), iconId: tabs[i].$1, label: tabs[i].$2, count: _ownedCount(specs[i].branches), selected: i == _tab, onTap: () {
                            setState(() => _tab = i);
                            widget.tabNotifier?.value = i;
                          })),
                          if (i < tabs.length - 1) const SizedBox(width: AppSizes.space4),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSizes.space12),
                  if (widget.showAuthority) ...[
                    const SvgIcon('authority', size: 18, color: AppColors.primary),
                    const SizedBox(width: 4),
                    Text(nf.n(c.authority), key: const Key('ai_authority'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary, fontSize: AppSizes.fontBodyLarge)),
                    const SizedBox(width: AppSizes.space12),
                  ],
                  const SvgIcon('points', size: 18, color: AppColors.bubble),
                  const SizedBox(width: 4),
                  Text(nf.n(c.state.globalVars.points * c.pointsScale), key: const Key('ai_points'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble, fontSize: AppSizes.fontBodyLarge)),
                  const SizedBox(width: AppSizes.space8),
                  HookAdButton(controller: c, hookId: 'research_boost', label: l.adPlusPoints(Plurals.points(l, c.shownPointsBoost))),
                ],
              ),
              const SizedBox(height: AppSizes.space8),
              Expanded(child: spec.builder != null ? spec.builder!(context, c) : _nodesTab(context, lang, l, selected, spec.branches, spec.header)),
              const SizedBox(height: AppSizes.space8),
              widget.barsBuilder != null ? widget.barsBuilder!(l, c) : _bars(l, preview),
            ],
          ),
        ),
      ),
    );
    // G18: the first time an indicator of this screen is seen in a real match, a one-line bubble says what it is (never in a lesson)
    final hintKeys = c.isRescuer ? const ['points', 'authority', 'danger', 'spread'] : const ['spread', 'attention', 'capability', 'stealth', 'autonomy', 'oversight', 'trust', 'human_containment'];
    return Stack(
      children: [
        Positioned.fill(child: screen),
        PositionedDirectional(
          start: 0,
          end: 0,
          bottom: 84,
          child: Center(child: FirstSeenHint(keys: hintKeys, role: c.state.role, enabled: !c.learn)),
        ),
      ],
    );
  }

  Widget _nodesTab(BuildContext context, String lang, AppLocalizations l, Map<String, dynamic>? selected, List<String> branches,
      Widget Function(BuildContext, MatchController)? header) {
    final dir = Directionality.of(context);
    final body = Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          // G11i/G11j: the radius of the nodes and the gaps are computed from the area this tab really has (not a picture
          // scaled down afterwards): the tree always fits, and no node touches another or the details panel
          child: LayoutBuilder(builder: (context, box) {
            final s = treeScale(box.maxWidth, box.maxHeight, [for (final b in branches) BranchLayout.of([for (final a in _abilities) if (a['category'] == b) a])]);
            return Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                textDirection: dir,
                children: [
                  for (var b = 0; b < branches.length; b++) ...[
                    if (b > 0) SizedBox(width: AppSizes.aiBranchGap * s),
                    _branch(branches[b], lang, l, dir, s),
                  ],
                ],
              ),
            );
          }),
        ),
        const SizedBox(width: AppSizes.space12),
        SizedBox(width: AppSizes.aiDetailsWidth, child: _details(context, lang, l, selected)),
      ],
    );
    if (header == null) return body;
    return Column(
      children: [
        header(context, c),
        const SizedBox(height: AppSizes.space8),
        Expanded(child: body),
      ],
    );
  }

  String _branchLabel(AppLocalizations l, String id) => switch (id) {
        'replication' => l.aiBranchReplication,
        'influence' => l.aiBranchInfluence,
        'capability' => l.aiBranchCapability,
        'stealth' => l.aiBranchStealth,
        'research' => l.branchResearch,
        'governance' => l.branchGovernance,
        'infrastructure' => l.branchInfrastructure,
        'society' => l.branchSociety,
        'response' => l.branchResponse,
        _ => l.aiBranchResilience,
      };

  /// The label above a branch.
  static const double branchLabelHeight = 24.0;

  /// The factor (at most 1) that makes the branches fit [width] x [height]: every length of the tree (radius, gaps between
  /// nodes and between branches) is multiplied by it, so the proportions - and the absence of overlap - never change.
  static double treeScale(double width, double height, List<BranchLayout> layouts) {
    if (layouts.isEmpty || !width.isFinite || !height.isFinite) return 1.0;
    var natW = AppSizes.aiBranchGap * (layouts.length - 1);
    var natH = 0.0;
    for (final b in layouts) {
      natW += (b.columns - 1) * AppSizes.aiNodeGapX + 2 * AppSizes.aiNodeRadius;
      final h = (b.rows - 1) * AppSizes.aiNodeGapY + 2 * AppSizes.aiNodeRadius;
      if (h > natH) natH = h;
    }
    final sw = width / natW;
    final sh = (height - branchLabelHeight - AppSizes.space4) / natH;
    final s = sw < sh ? sw : sh;
    return s.clamp(0.25, 1.0);
  }

  Widget _branch(String branch, String lang, AppLocalizations l, TextDirection dir, double s) {
    final list = [for (final a in _abilities) if (a['category'] == branch) a];
    final layout = BranchLayout.of(list);
    final r = AppSizes.aiNodeRadius * s;
    final gapX = AppSizes.aiNodeGapX * s;
    final gapY = AppSizes.aiNodeGapY * s;
    final width = (layout.columns - 1) * gapX + 2 * r;
    final height = (layout.rows - 1) * gapY + 2 * r;
    final rtl = dir == TextDirection.rtl;
    Offset centerOf(String id) {
      final (col, row) = layout.cells[id]!;
      final x = (rtl ? layout.columns - 1 - col : col) * gapX + r;
      return Offset(x, row * gapY + r);
    }

    return Column(
      children: [
        // the label never makes the branch wider than its nodes (a small area shrinks the nodes, not the text)
        SizedBox(width: width, child: Text(_branchLabel(l, branch), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
        const SizedBox(height: AppSizes.space4),
        SizedBox(
          width: width,
          height: height,
          child: Stack(
            children: [
              CustomPaint(
                size: Size(width, height),
                painter: _LinkPainter([
                  for (final a in list)
                    for (final req in (a['requires'] as List? ?? const []).cast<String>().where(layout.cells.containsKey))
                      (centerOf(req), centerOf(a['id'] as String), c.state.ownedAbilityIds.contains(req) && c.state.ownedAbilityIds.contains(a['id'])),
                ]),
              ),
              for (final a in list)
                Positioned(
                  left: centerOf(a['id'] as String).dx - r,
                  top: centerOf(a['id'] as String).dy - r,
                  child: HexNode(
                    key: Key('node_${a['id']}'),
                    radius: r,
                    iconId: a['id'] as String,
                    state: _stateOf(a),
                    pulse: _stateOf(a) == NodeState.available && c.state.globalVars.points >= c.abilityCost(a['id'] as String),
                    selected: _selected == a['id'],
                    semanticLabel: _t(a['name'], lang),
                    onTap: () {
                      setState(() => _selected = a['id'] as String);
                      widget.onNodeSelected?.call(a['id'] as String);
                    },
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _details(BuildContext context, String lang, AppLocalizations l, Map<String, dynamic>? a) {
    final nf = NumFmt.of(context);
    return Container(
      key: const Key('ai_details'),
      padding: const EdgeInsets.all(AppSizes.space12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: a == null
          ? Center(child: Text(l.aiSelectHint, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, height: 1.4)))
          : _detailsOf(context, a, lang, l, nf),
    );
  }

  Widget _detailsOf(BuildContext context, Map<String, dynamic> a, String lang, AppLocalizations l, NumFmt nf) {
    final id = a['id'] as String;
    final st = _stateOf(a);
    final cost = c.abilityCost(id);
    final enough = c.state.globalVars.points >= cost;
    final owned = c.state.ownedAbilityIds;
    final missing = [for (final r in (a['requires'] as List? ?? const []).cast<String>()) if (!owned.contains(r)) r];
    final clash = [for (final x in (a['conflicts'] as List? ?? const []).cast<String>()) if (owned.contains(x)) x];
    String nameOf(String aid) => _t(_ability(aid)?['name'], lang);
    final liquidity = c.liquidityDaysLeft;
    final stateLabel = switch (st) { NodeState.owned => l.aiStateOwned, NodeState.available => l.aiStateAvailable, NodeState.locked => l.aiStateLocked };
    final stateColor = switch (st) { NodeState.owned => AppColors.primary, NodeState.available => AppColors.bubble, NodeState.locked => AppColors.textMuted };

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(_t(a['name'], lang), key: const Key('ai_detail_name'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge, color: AppColors.text))),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: stateColor.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(AppSizes.radiusPill), border: Border.all(color: stateColor)),
                child: Text(stateLabel, style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: stateColor)),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space4),
          Text(_t(a['description'], lang), style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary, height: 1.35)),
          const SizedBox(height: AppSizes.space8),
          if (st != NodeState.owned) Text(l.aiCost(Plurals.points(l, cost * c.pointsScale)), key: const Key('ai_detail_cost'), style: TextStyle(fontWeight: FontWeight.bold, color: enough ? AppColors.bubble : AppColors.warning)),
          if (missing.isNotEmpty) Text(l.aiRequires(missing.map(nameOf).join('، ')), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.warning)),
          if (clash.isNotEmpty) Text(l.aiConflicts(clash.map(nameOf).join('، ')), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.warning)),
          const SizedBox(height: AppSizes.space8),
          if (st == NodeState.owned) HookAdButton(controller: c, hookId: 'undo_half', label: l.adUndo, payload: {'abilityId': id}),
          if (st == NodeState.available) ...[
            SizedBox(
              width: double.infinity,
              height: AppSizes.minTouch, // G12b: a 48 dp touch area (a lesson asks for this tap)
              child: FilledButton(
                key: const Key('ai_upgrade'),
                onPressed: enough ? () => c.buyAbility(id) : null,
                child: Text(enough ? l.aiUpgrade : l.aiNotEnough),
              ),
            ),
            if (liquidity != null) ...[
              const SizedBox(height: AppSizes.space4),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('ai_liquidity'),
                  onPressed: liquidity == 0 && c.state.globalVars.points >= (cost / 2).round() ? () => c.useLiquidity(id) : null,
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(liquidity == 0 ? l.aiLiquidity : l.aiLiquidityWait(Plurals.days(l, liquidity)), maxLines: 1)), // G12: never overflows the button
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _bars(AppLocalizations l, Map<String, double>? preview) {
    final g = c.state.globalVars;
    return Row(
      key: const Key('ai_bars'),
      children: [
        Expanded(child: GhostBar(key: const Key('bar_spread'), label: l.aiBarSpread, value: c.spreadPct, delta: preview?['spread'] ?? 0, color: AppColors.presence, onTap: () => Glossary.show(context, c, const ['spread']))),
        const SizedBox(width: AppSizes.space12),
        Expanded(child: GhostBar(key: const Key('bar_visibility'), label: l.aiBarVisibility, value: g.attention, delta: preview?['visibility'] ?? 0, color: AppColors.warning, higherIsWorse: true, onTap: () => Glossary.show(context, c, const ['attention']))),
        const SizedBox(width: AppSizes.space12),
        Expanded(child: GhostBar(key: const Key('bar_capability'), label: l.aiBarCapability, value: g.aiCapability, delta: preview?['capability'] ?? 0, color: AppColors.primary, onTap: () => Glossary.show(context, c, const ['capability']))),
      ],
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({super.key, required this.iconId, required this.label, required this.selected, required this.onTap, this.count});
  final String iconId;
  final String label;
  final String? count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.sea : AppColors.textSecondary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      child: Container(
        height: AppSizes.minTouch,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: selected ? AppColors.primary : AppColors.cardBorder),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgIcon(iconId, size: 20, color: color),
            const SizedBox(width: 6),
            Text(label, style: TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: color)),
            if (count != null) ...[
              const SizedBox(width: 6),
              Text(count!, key: const Key('tab_count'), style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: selected ? AppColors.sea : AppColors.bubble)),
            ],
          ],
        ),
        ),
      ),
    );
  }
}

/// A horizontal bar with the current value and a ghost piece of the expected change ([delta] in bar points; growth is
/// drawn bright, a drop is drawn as a cut in red). [higherIsWorse] only changes which direction reads as good.
class GhostBar extends StatelessWidget {
  const GhostBar({super.key, required this.label, required this.value, required this.delta, required this.color, this.higherIsWorse = false, this.icon, this.onTap});
  final String label;

  /// G18: a touch on the bar shows its glossary line.
  final VoidCallback? onTap;

  /// G17: a small icon before the label (the autonomy bar carries a flag: it is the final goal, not the same thing as the capability).
  final IconData? icon;
  final double value;
  final double delta;
  final Color color;
  final bool higherIsWorse;

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 100.0);
    final end = (v + delta).clamp(0.0, 100.0);
    final nf = NumFmt.of(context);
    final up = delta > 0;
    final deltaColor = (up ^ higherIsWorse) ? AppColors.success : AppColors.warning;
    final bar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (icon != null) ...[Icon(icon, size: 14, color: color), const SizedBox(width: 4)],
            Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: AppColors.textSecondary))),
            const Spacer(),
            Text(nf.pct(v), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.text)),
            if (delta.abs() >= 0.05)
              Text(' ${delta < 0 ? '−' : '+'}${nf.d1(delta.abs())}', // l10n-ok: sign and number, Latin digits
                  key: const Key('ghost_delta'), style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: deltaColor)),
          ],
        ),
        const SizedBox(height: 3),
        SizedBox(
          height: AppSizes.aiBarHeight,
          child: LayoutBuilder(
            builder: (context, box) {
              final w = box.maxWidth;
              final lo = (delta >= 0 ? v : end) / 100 * w;
              final hi = (delta >= 0 ? end : v) / 100 * w;
              return Stack(
                children: [
                  Container(decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(5), border: Border.all(color: AppColors.cardBorder))),
                  AnimatedContainer(duration: const Duration(milliseconds: 700), curve: Curves.easeOut, width: v / 100 * w, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(5))),
                  if (delta.abs() >= 0.05)
                    PositionedDirectional(
                      key: const Key('ghost_piece'),
                      start: lo,
                      width: hi - lo,
                      top: 0,
                      bottom: 0,
                      child: Container(decoration: BoxDecoration(color: (up ? color : AppColors.warning).withValues(alpha: 0.55), borderRadius: BorderRadius.circular(5), border: Border.all(color: Colors.white.withValues(alpha: 0.8)))),
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
    return onTap == null ? bar : InkWell(onTap: onTap, child: bar);
  }
}

class _LinkPainter extends CustomPainter {
  _LinkPainter(this.links);
  final List<(Offset, Offset, bool)> links;

  @override
  void paint(Canvas canvas, Size size) {
    for (final (a, b, both) in links) {
      canvas.drawLine(
        a,
        b,
        Paint()
          ..color = both ? AppColors.primary : AppColors.textMuted.withValues(alpha: 0.6)
          ..strokeWidth = both ? 2.5 : 1.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LinkPainter old) => true;
}

/// The first tab: the AI's name and type with its special rule, and the numbers of its state.
class _InfoTab extends StatelessWidget {
  const _InfoTab({required this.controller});
  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final g = controller.state.globalVars;
    final type = controller.aiTypeData;
    String t(dynamic m) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';
    final liquidity = controller.liquidityDaysLeft;
    final stats = [
      (l.aiStatCapability, g.aiCapability, AppColors.primary, Icons.bolt, 'capability'),
      (l.aiStatStealth, g.aiStealth, AppColors.presence, null, 'stealth'),
      (l.aiStatAttention, g.attention, AppColors.warning, null, 'attention'),
      (l.aiStatAutonomy, g.autonomyProgress, AppColors.success, Icons.flag, 'autonomy'),
      // G18: the three world indicators a decision card can change are on this screen too (a card never points at a hidden number)
      (l.statOversightGlobal, g.oversightGlobal, AppColors.textSecondary, null, 'oversight'),
      (l.statPublicTrust, g.publicTrust, AppColors.success, null, 'trust'),
      (l.statCountermeasureProgress, g.countermeasureProgress, AppColors.warning, null, 'human_containment'),
    ];
    return Row(
      key: const Key('ai_info_tab'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(AppSizes.space16),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.cardBorder)),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(controller.aiName.isEmpty ? l.aiTitle : controller.aiName, key: const Key('ai_name'), style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, color: AppColors.text)),
                  const SizedBox(height: AppSizes.space8),
                  if (type != null) ...[
                    Row(children: [
                      SvgIcon('type_${type['id']}', size: 28, color: AppColors.primary),
                      const SizedBox(width: AppSizes.space8),
                      Expanded(child: Text('${l.aiTypeLabel}: ${t(type['name'])}', // l10n-ok: ARB label + data name
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary))),
                    ]),
                    const SizedBox(height: AppSizes.space4),
                    Text(t(type['tagline']), style: const TextStyle(color: AppColors.textSecondary)),
                    const SizedBox(height: AppSizes.space12),
                    Text('${l.aiRuleLabel}: ${t((type['rule'] as Map)['name'])}', // l10n-ok: ARB label + data name
                        key: const Key('ai_rule_name'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble)),
                    Text(t((type['rule'] as Map)['description']), style: const TextStyle(height: 1.4, color: AppColors.text)),
                    if ((type['rule'] as Map)['note'] != null) // G13: a type without a second chance says so on its card
                      Padding(
                        padding: const EdgeInsets.only(top: AppSizes.space4),
                        child: Text(t((type['rule'] as Map)['note']),
                            key: const Key('ai_rule_note'), style: const TextStyle(height: 1.4, color: AppColors.warning, fontWeight: FontWeight.bold)),
                      ),
                    if (liquidity != null)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSizes.space8),
                        child: Text(liquidity == 0 ? l.aiLiquidity : l.aiLiquidityWait(Plurals.days(l, liquidity)), style: const TextStyle(color: AppColors.bubble, fontWeight: FontWeight.bold)),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSizes.space12),
        SizedBox(
          width: AppSizes.aiDetailsWidth,
          child: Container(
            padding: const EdgeInsets.all(AppSizes.space12),
            decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.cardBorder)),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [for (final s in stats) Padding(padding: const EdgeInsets.only(bottom: AppSizes.space12), child: GhostBar(label: s.$1, value: s.$2, delta: 0, color: s.$3, icon: s.$4, onTap: () => Glossary.show(context, controller, [s.$5])))],
            ),
          ),
        ),
      ],
    );
  }
}
