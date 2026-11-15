import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/points_scale.dart';
import '../../l10n/gen/app_localizations.dart';
import 'effect_summary.dart';
import '../../core/plurals.dart';

/// The three visual states of an ability node.
enum _NodeState { locked, available, active }

/// Everything the UI needs to know about one ability, derived from the owned set.
class _NodeInfo {
  const _NodeInfo({
    required this.state,
    required this.missingPrereqs,
    required this.conflictingOwned,
  });

  final _NodeState state;
  final List<String> missingPrereqs;
  final List<String> conflictingOwned;
}

class AbilitiesSheet extends StatefulWidget {
  const AbilitiesSheet({
    super.key,
    required this.role,
    required this.abilities,
    required this.ownedAbilities,
    required this.points,
    required this.onBuyAbility,
  });

  /// 'rescuer' or 'rogue_ai'.
  final String role;
  final List<Map<String, dynamic>> abilities;
  final Set<String> ownedAbilities;
  final double points;
  final ValueChanged<String> onBuyAbility;

  @override
  State<AbilitiesSheet> createState() => _AbilitiesSheetState();
}

class _AbilitiesSheetState extends State<AbilitiesSheet> {
  late String _selectedCategory;
  String? _selectedAbilityId;

  static const double _wideBreakpoint = 640.0;
  static const double _tabHeight = 44.0;
  static const double _nodeMaxWidth = 168.0;
  static const double _nodeHeight = 104.0;

  @override
  void initState() {
    super.initState();
    _selectedCategory = _categoriesForRole(widget.role).first;
  }

  List<String> _categoriesForRole(String role) {
    if (role == 'rescuer') {
      return ['research', 'governance', 'infrastructure', 'society', 'response'];
    }
    return ['replication', 'stealth', 'capability', 'influence', 'resilience'];
  }

  String _categoryLabel(String cat, AppLocalizations l10n) {
    switch (cat) {
      case 'research':
        return l10n.catResearch;
      case 'governance':
        return l10n.catGovernance;
      case 'infrastructure':
        return l10n.catInfrastructure;
      case 'society':
        return l10n.catSociety;
      case 'response':
        return l10n.catResponse;
      case 'replication':
        return l10n.catReplication;
      case 'stealth':
        return l10n.catStealth;
      case 'capability':
        return l10n.catCapability;
      case 'influence':
        return l10n.catInfluence;
      case 'resilience':
        return l10n.catResilience;
      default:
        return cat;
    }
  }

  /// Upper-cases with Turkish dotted/dotless i handling.
  String _upper(String text, String langCode) {
    if (langCode == 'tr') {
      return text.replaceAll('i', 'İ').replaceAll('ı', 'I').toUpperCase();
    }
    return text.toUpperCase();
  }

  String _getLocalized(dynamic textObj, String langCode, String fallback) {
    if (textObj is Map) {
      return (textObj[langCode] ?? textObj['en'] ?? fallback) as String;
    }
    return fallback;
  }

  // ---------------------------------------------------------------- data helpers

  Map<String, dynamic>? _byId(String id) {
    for (final a in widget.abilities) {
      if (a['id'] == id) return a;
    }
    return null;
  }

  List<String> _idList(dynamic raw) => ((raw as List?) ?? const []).cast<String>();

  /// How this role reads points (G11h): every amount shown here is times this.
  double get _pts => PointsScale.of(widget.role);

  int _costOf(Map<String, dynamic> a) => ((a['baseCost'] ?? a['cost']) as num?)?.round() ?? 0;

  _NodeInfo _infoOf(Map<String, dynamic> a) {
    final id = a['id'] as String;
    final owned = widget.ownedAbilities;
    if (owned.contains(id)) {
      return const _NodeInfo(state: _NodeState.active, missingPrereqs: [], conflictingOwned: []);
    }
    final missing = _idList(a['requires']).where((p) => !owned.contains(p)).toList();
    final conflicts = <String>{
      ..._idList(a['conflicts']).where(owned.contains),
      for (final o in owned)
        if (_idList(_byId(o)?['conflicts']).contains(id)) o,
    }.toList();
    final locked = missing.isNotEmpty || conflicts.isNotEmpty;
    return _NodeInfo(
      state: locked ? _NodeState.locked : _NodeState.available,
      missingPrereqs: missing,
      conflictingOwned: conflicts,
    );
  }

  String _nameOf(String id, String langCode) {
    final a = _byId(id);
    return a == null ? id : _getLocalized(a['name'], langCode, id);
  }

  String _namesOf(List<String> ids, String langCode) => ids.map((i) => _nameOf(i, langCode)).join(', ');

  /// Whole numbers print plainly; fractions print up to two decimals (Latin digits only).
  String _fmt(NumFmt nf, num v) {
    if (v == v.roundToDouble()) return nf.n(v);
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '');
  }

  String? _rateLine(AppLocalizations l10n, NumFmt nf, String key, num value) {
    final n = _fmt(nf, value.abs());
    switch (key) {
      case 'containment_progress':
        return l10n.abilitiesRateContainmentProgress(n);
      case 'reveal':
        return l10n.abilitiesRateReveal(n);
      case 'points_pct':
        return l10n.abilitiesRatePointsPct(n);
      case 'loc_reduce_pct':
        return l10n.abilitiesRateLocReducePct(n);
      case 'spread_cut_pct':
        return l10n.abilitiesRateSpreadCutPct(n);
      case 'trust_regen':
        return l10n.abilitiesRateTrustRegen(n);
      case 'oversight_regen':
        return l10n.abilitiesRateOversightRegen(n);
      case 'autonomy':
        return l10n.abilitiesRateAutonomy(n);
      case 'capability_pct':
        return l10n.abilitiesRateCapabilityPct(n);
      case 'stealth_pct':
        return l10n.abilitiesRateStealthPct(n);
      case 'cm_reduce_pct':
        return l10n.abilitiesRateCmReducePct(n);
      case 'growth_pct':
        return l10n.abilitiesRateGrowthPct(n);
      case 'attention_decay_pct':
        return l10n.abilitiesRateAttentionDecayPct(n);
    }
    return null;
  }

  String _stateLabel(_NodeState s, AppLocalizations l10n) {
    switch (s) {
      case _NodeState.locked:
        return l10n.abilitiesStateLocked;
      case _NodeState.available:
        return l10n.abilitiesStateAvailable;
      case _NodeState.active:
        return l10n.abilitiesStateActive;
    }
  }

  Color _stateColor(_NodeState s, Color accent) {
    switch (s) {
      case _NodeState.locked:
        return AppColors.textSecondary;
      case _NodeState.available:
        return accent;
      case _NodeState.active:
        return AppColors.success;
    }
  }

  IconData _stateIcon(_NodeState s) {
    switch (s) {
      case _NodeState.locked:
        return AppIcons.lock;
      case _NodeState.available:
        return Icons.radio_button_unchecked;
      case _NodeState.active:
        return AppIcons.check;
    }
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final accent = widget.role == 'rescuer' ? AppColors.primary : AppColors.secondary;

    final indexed = <MapEntry<int, Map<String, dynamic>>>[
      for (var i = 0; i < widget.abilities.length; i++)
        if (widget.abilities[i]['category'] == _selectedCategory) MapEntry(i, widget.abilities[i]),
    ]..sort((x, y) {
        final byTier = ((x.value['tier'] as num?) ?? 1).compareTo((y.value['tier'] as num?) ?? 1);
        return byTier != 0 ? byTier : x.key.compareTo(y.key);
      });
    final shown = indexed.map((e) => e.value).toList();

    if (shown.isNotEmpty && (_selectedAbilityId == null || !shown.any((a) => a['id'] == _selectedAbilityId))) {
      _selectedAbilityId = shown.first['id'] as String;
    }
    final selected = shown.isEmpty ? null : shown.firstWhere((a) => a['id'] == _selectedAbilityId);

    return Material(
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            _buildHeader(l10n, nf),
            _buildTabs(l10n, nf, langCode, accent),
            _buildLegend(l10n, accent),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final grid = _buildGrid(shown, l10n, nf, langCode, accent);
                  final detail = selected == null
                      ? Center(child: Text(l10n.abilitiesNoneSelected))
                      : _buildDetail(selected, l10n, nf, langCode, accent);
                  if (constraints.maxWidth >= _wideBreakpoint) {
                    return Row(
                      children: [
                        Expanded(flex: 6, child: grid),
                        Container(width: 1, color: AppColors.surfaceElevated),
                        Expanded(flex: 4, child: detail),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(flex: 4, child: grid),
                      Container(height: 1, color: AppColors.surfaceElevated),
                      Expanded(flex: 5, child: detail),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n, NumFmt nf) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsetsDirectional.only(start: AppSizes.space16, end: AppSizes.space4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.abilityTitle,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: AppSizes.fontTitle,
                fontWeight: FontWeight.bold,
                color: AppColors.text,
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space4),
            decoration: BoxDecoration(
              color: AppColors.bubble.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              border: Border.all(color: AppColors.bubble),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on, size: AppSizes.iconSmall, color: AppColors.bubble),
                const SizedBox(width: AppSizes.space4),
                Text(
                  nf.n(widget.points * _pts),
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.space4),
          IconButton(
            icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
            tooltip: AppLocalizations.of(context).commonCloseBtn,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildTabs(AppLocalizations l10n, NumFmt nf, String langCode, Color accent) {
    final categories = _categoriesForRole(widget.role);
    return Container(
      color: AppColors.surface,
      height: _tabHeight,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space12),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: AppSizes.space4),
        itemBuilder: (context, i) {
          final cat = categories[i];
          final isSelected = cat == _selectedCategory;
          final inCat = widget.abilities.where((a) => a['category'] == cat).toList();
          final ownedCount = inCat.where((a) => widget.ownedAbilities.contains(a['id'])).length;
          return InkWell(
            onTap: () => setState(() {
              _selectedCategory = cat;
              _selectedAbilityId = null;
            }),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: isSelected ? accent : Colors.transparent, width: 3),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _upper(_categoryLabel(cat, l10n), langCode),
                    style: TextStyle(
                      fontSize: AppSizes.fontBodySmall,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? AppColors.text : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSizes.space8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space2),
                    decoration: BoxDecoration(
                      color: (ownedCount > 0 ? AppColors.success : AppColors.textSecondary).withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                    ),
                    child: Text(
                      l10n.abilitiesTabCount(nf.n(ownedCount), nf.n(inCat.length)),
                      style: TextStyle(
                        fontSize: AppSizes.fontCaption,
                        fontWeight: FontWeight.bold,
                        color: ownedCount > 0 ? AppColors.success : AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLegend(AppLocalizations l10n, Color accent) {
    Widget item(_NodeState s) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_stateIcon(s), size: 14, color: _stateColor(s, accent)),
            const SizedBox(width: AppSizes.space4),
            Text(
              _stateLabel(s, l10n),
              style: TextStyle(fontSize: AppSizes.fontCaption, color: _stateColor(s, accent)),
            ),
          ],
        );
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsetsDirectional.fromSTEB(AppSizes.space16, AppSizes.space4, AppSizes.space16, AppSizes.space8),
      width: double.infinity,
      child: Wrap(
        spacing: AppSizes.space16,
        runSpacing: AppSizes.space4,
        children: [item(_NodeState.locked), item(_NodeState.available), item(_NodeState.active)],
      ),
    );
  }

  Widget _buildGrid(
    List<Map<String, dynamic>> shown,
    AppLocalizations l10n,
    NumFmt nf,
    String langCode,
    Color accent,
  ) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppSizes.space12),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: _nodeMaxWidth,
        mainAxisExtent: _nodeHeight,
        mainAxisSpacing: AppSizes.space8,
        crossAxisSpacing: AppSizes.space8,
      ),
      itemCount: shown.length,
      itemBuilder: (context, i) => _buildNode(shown[i], l10n, nf, langCode, accent),
    );
  }

  Widget _buildNode(Map<String, dynamic> a, AppLocalizations l10n, NumFmt nf, String langCode, Color accent) {
    final id = a['id'] as String;
    final info = _infoOf(a);
    final color = _stateColor(info.state, accent);
    final isSelected = id == _selectedAbilityId;
    final isActive = info.state == _NodeState.active;
    final isLocked = info.state == _NodeState.locked;
    final tier = ((a['tier'] as num?) ?? 1).round();
    final name = _getLocalized(a['name'], langCode, id);
    final cost = _costOf(a);
    final canAfford = widget.points >= cost;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$name, ${_stateLabel(info.state, l10n)}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () => setState(() => _selectedAbilityId = id),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          padding: const EdgeInsets.all(AppSizes.space10),
          decoration: BoxDecoration(
            color: isActive
                ? AppColors.success.withValues(alpha: 0.12)
                : (isLocked ? AppColors.surface : AppColors.card),
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            border: Border.all(
              color: isSelected ? AppColors.text : color.withValues(alpha: isLocked ? 0.35 : 0.9),
              width: isSelected ? 2.5 : 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space2),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                    ),
                    child: Text(
                      l10n.abilitiesTierBadge(nf.n(tier)),
                      style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: color),
                    ),
                  ),
                  const Spacer(),
                  Icon(_stateIcon(info.state), size: 18, color: color),
                ],
              ),
              const SizedBox(height: AppSizes.space4),
              Expanded(
                child: Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: AppSizes.fontBodySmall,
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                    color: isLocked ? AppColors.textSecondary : AppColors.text,
                  ),
                ),
              ),
              if (isActive)
                Text(
                  l10n.abilitiesStateActive,
                  style: const TextStyle(
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.bold,
                    color: AppColors.success,
                  ),
                )
              else
                Text(
                  l10n.abilitiesPts(Plurals.points(l10n, cost * _pts)),
                  style: TextStyle(
                    fontSize: AppSizes.fontCaption,
                    fontWeight: FontWeight.bold,
                    color: isLocked
                        ? AppColors.textSecondary
                        : (canAfford ? AppColors.bubble : AppColors.warning),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- detail panel

  Widget _sectionTitle(String text) => Padding(
        padding: const EdgeInsetsDirectional.only(top: AppSizes.space12, bottom: AppSizes.space4),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: AppSizes.fontCaption,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.6,
            color: AppColors.textSecondary,
          ),
        ),
      );

  Widget _bodyLine(String text, {IconData? icon, Color color = AppColors.text}) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: AppSizes.space4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 1),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: AppSizes.space8),
            ],
            Expanded(
              child: Text(
                text,
                style: TextStyle(fontSize: AppSizes.fontBody, height: 1.35, color: color),
              ),
            ),
          ],
        ),
      );

  Widget _buildDetail(Map<String, dynamic> a, AppLocalizations l10n, NumFmt nf, String langCode, Color accent) {
    final id = a['id'] as String;
    final info = _infoOf(a);
    final tier = ((a['tier'] as num?) ?? 1).round();
    final cost = _costOf(a);
    final name = _getLocalized(a['name'], langCode, id);
    final desc = _getLocalized(a['description'], langCode, '');
    final stateColor = _stateColor(info.state, accent);
    final category = (a['category'] as String?) ?? _selectedCategory;

    final prereqIds = _idList(a['requires']);
    final conflictIds = _idList(a['conflicts']);
    final effects = ((a['effects'] as List?) ?? const []);
    final rates = ((a['rates'] as Map?) ?? const {}).cast<String, dynamic>();
    final rateLines = <String>[
      for (final e in rates.entries)
        if (e.value is num && (e.value as num) != 0) ?_rateLine(l10n, nf, e.key, e.value as num),
    ];
    final action = a['action'] is Map ? (a['action'] as Map).cast<String, dynamic>() : null;

    String? actionLine;
    if (action != null) {
      final value = (action['value'] as num?) ?? 0;
      final label = effectVarLabel(l10n, (action['var'] as String?) ?? '', regional: true);
      final x = '${nf.signed(value)} $label';
      final c = ((action['costPoints'] as num?) ?? 0) * _pts;
      final d = (action['cooldownDays'] as num?) ?? 0;
      actionLine = action['adjacencyRequired'] == true
          ? l10n.abilitiesActionLineAdjacent(x, Plurals.points(l10n, c), Plurals.days(l10n, d))
          : l10n.abilitiesActionLine(x, Plurals.points(l10n, c), Plurals.days(l10n, d));
    }

    final nothingToShow = effects.isEmpty && rateLines.isEmpty && actionLine == null;

    return Padding(
      padding: const EdgeInsets.all(AppSizes.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: 3),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                          ),
                          child: Text(
                            _upper(l10n.abilitiesTierHeader(nf.n(tier), _categoryLabel(category, l10n)), langCode),
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: AppSizes.fontCaption,
                              fontWeight: FontWeight.bold,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSizes.space8),
                      Icon(_stateIcon(info.state), size: 16, color: stateColor),
                      const SizedBox(width: AppSizes.space4),
                      Text(
                        _stateLabel(info.state, l10n),
                        style: TextStyle(
                          fontSize: AppSizes.fontCaption,
                          fontWeight: FontWeight.bold,
                          color: stateColor,
                        ),
                      ),
                      const Spacer(),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown, // G18: "10 points" is longer than "10": it shrinks, never overflows
                          child: Text(
                            l10n.abilitiesPts(Plurals.points(l10n, cost * _pts)),
                            style: const TextStyle(
                              fontSize: AppSizes.fontTitle,
                              fontWeight: FontWeight.bold,
                              color: AppColors.bubble,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSizes.space12),
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: AppSizes.fontTitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  const SizedBox(height: AppSizes.space8),
                  Text(
                    desc,
                    style: const TextStyle(
                      fontSize: AppSizes.fontBody,
                      height: 1.45,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  _sectionTitle(_upper(l10n.abilitiesSectionPrereq, langCode)),
                  if (prereqIds.isEmpty)
                    _bodyLine(l10n.abilitiesNone, color: AppColors.textSecondary)
                  else
                    for (final p in prereqIds)
                      _bodyLine(
                        _nameOf(p, langCode),
                        icon: widget.ownedAbilities.contains(p) ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: widget.ownedAbilities.contains(p) ? AppColors.success : AppColors.text,
                      ),
                  if (conflictIds.isNotEmpty) ...[
                    _sectionTitle(_upper(l10n.abilitiesSectionConflicts, langCode)),
                    for (final c in conflictIds)
                      _bodyLine(
                        _nameOf(c, langCode),
                        icon: Icons.block,
                        color: widget.ownedAbilities.contains(c) ? AppColors.warning : AppColors.textSecondary,
                      ),
                  ],
                  if (effects.isNotEmpty) ...[
                    _sectionTitle(_upper(l10n.abilitiesSectionEffects, langCode)),
                    _bodyLine(summarizeEffects(l10n, effects, pointsScale: _pts)),
                  ],
                  if (rateLines.isNotEmpty) ...[
                    _sectionTitle(_upper(l10n.abilitiesSectionRates, langCode)),
                    for (final line in rateLines) _bodyLine(line),
                  ],
                  if (actionLine != null) ...[
                    _sectionTitle(_upper(l10n.abilitiesSectionAction, langCode)),
                    _bodyLine(actionLine, icon: Icons.touch_app_outlined, color: accent),
                  ],
                  if (nothingToShow) ...[
                    _sectionTitle(_upper(l10n.abilitiesSectionEffects, langCode)),
                    _bodyLine(l10n.eventEffectsNone, color: AppColors.textSecondary),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSizes.space12),
          _buildActionButton(a, info, cost, l10n, nf, langCode, accent),
        ],
      ),
    );
  }

  Widget _buildActionButton(
    Map<String, dynamic> a,
    _NodeInfo info,
    int cost,
    AppLocalizations l10n,
    NumFmt nf,
    String langCode,
    Color accent,
  ) {
    final id = a['id'] as String;
    final String label;
    var enabled = false;
    switch (info.state) {
      case _NodeState.active:
        label = l10n.abilitiesBtnActive;
        break;
      case _NodeState.locked:
        label = info.conflictingOwned.isNotEmpty
            ? l10n.abilitiesBtnLockedConflict(_namesOf(info.conflictingOwned, langCode))
            : l10n.abilitiesBtnLockedRequires(_namesOf(info.missingPrereqs, langCode));
        break;
      case _NodeState.available:
        if (widget.points < cost) {
          label = l10n.abilitiesBtnNeedMore(Plurals.points(l10n, ((cost - widget.points) * _pts).ceil()));
        } else {
          label = l10n.abilitiesBtnActivate(nf.n(cost * _pts));
          enabled = true;
        }
        break;
    }
    final isActive = info.state == _NodeState.active;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: AppColors.sea,
          disabledBackgroundColor: AppColors.surfaceElevated,
          disabledForegroundColor: isActive ? AppColors.success : AppColors.textSecondary,
          minimumSize: const Size.fromHeight(AppSizes.minTouch),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
        ),
        onPressed: enabled ? () => widget.onBuyAbility(id) : null,
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }
}
