import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/points_scale.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import 'action_tile.dart';

/// Region sheet (A13): wide, short bottom sheet shown on a region tap.
/// Name, status, state bars, tags and linked regions; no continent line, no disease terms.
class RegionSheet extends StatelessWidget {
  const RegionSheet({
    super.key,
    required this.region,
    required this.role,
    required this.status,
    required this.actions,
    required this.neighbors,
    required this.airClosed,
    required this.seaClosed,
    required this.borderClosed,
    required this.onClose,
    required this.onPerform,
    required this.onSelectNeighbor,
    this.isolation,
    this.revealAd,
  });

  /// The country's cut controls (free-play rescuer, G11d), shown under the header.
  final Widget? isolation;

  /// The "reveal the country now" ad button (placement 7) shown for an unknown country of the free-play rescuer.
  final Widget? revealAd;

  final RegionState region;
  final String role;
  /// calm / alert / closed (the engine's regionStatus).
  final String status;

  /// Local actions offered here (at most 5): the controller already filtered them by the region's tags.
  final List<ActionOption> actions;
  final List<RegionState> neighbors;
  final bool airClosed;
  final bool seaClosed;
  final bool borderClosed;
  final VoidCallback onClose;
  final ValueChanged<ActionOption> onPerform;
  final ValueChanged<RegionState> onSelectNeighbor;

  /// Localized region name from data/regions.json ({ar,tr,en}); falls back to the state name, then the id.
  static String regionName(RegionState r, String langCode) {
    for (final d in GameRepository.instance.regionsData) {
      if (d['id'] == r.id) {
        final name = d['name'];
        if (name is Map) {
          final v = (name[langCode] ?? name['en'])?.toString();
          if (v != null && v.isNotEmpty) return v;
        }
        break;
      }
    }
    return r.name.isNotEmpty ? r.name : r.id;
  }

  static String _tagLabel(AppLocalizations l, String tag) {
    switch (tag) {
      case 'compute_hub': // l10n-ok: data ids, not text
        return l.tagComputeHub;
      case 'research_cluster': // l10n-ok: data ids, not text
        return l.tagResearchCluster;
      case 'industrial_belt': // l10n-ok: data ids, not text
        return l.tagIndustrialBelt;
      case 'emerging_market': // l10n-ok: data ids, not text
        return l.tagEmergingMarket;
      case 'island_network': // l10n-ok: data ids, not text
        return l.tagIslandNetwork;
      case 'remote_area': // l10n-ok: data ids, not text
        return l.tagRemoteArea;
      case 'financial_center': // l10n-ok: data ids, not text
        return l.tagFinancialCenter;
      case 'dense_megacity': // l10n-ok: data ids, not text
        return l.tagDenseMegacity;
      case 'energy_rich': // l10n-ok: data ids, not text
        return l.tagEnergyRich;
      case 'low_connectivity': // l10n-ok: data ids, not text
        return l.tagLowConnectivity;
      default:
        return tag;
    }
  }

  static String _rangeLabel(AppLocalizations l, double v) {
    if (v < 34) return l.regionRangeLow;
    if (v < 67) return l.regionRangeMid;
    return l.regionRangeHigh;
  }

  @override
  Widget build(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    final revealed = region.isRevealed;

    Widget bar(String label, double value, Color color, {bool dynamicVar = true}) {
      final known = !dynamicVar || revealed;
      return _StateBar(
        label: label,
        value: known ? nf.n(value) : _rangeLabel(l, value),
        fraction: known ? (value / 100).clamp(0.0, 1.0) : 0.0,
        color: color,
        dim: !known,
      );
    }

    final bars = <Widget>[
      bar(l.regionAiPresence, region.aiPresence, AppColors.presence),
      bar(l.regionOversight, region.oversight, AppColors.oversight),
      bar(l.regionTrust, region.trust, AppColors.publicTrust),
      bar(l.regionCompute, region.compute.toDouble(), AppColors.textSecondary, dynamicVar: false),
      bar(l.regionConnectivity, region.connectivity.toDouble(), AppColors.textSecondary, dynamicVar: false),
      bar(l.regionEconomy, region.economy, AppColors.success),
    ];

    final (statusLabel, statusTint) = switch (status) {
      'closed' => (l.regionStatusClosed, AppColors.presence), // l10n-ok: status code, not text
      'alert' => (l.regionStatusAlert, AppColors.warning), // l10n-ok: status code, not text
      _ => (l.regionStatusCalm, AppColors.success),
    };

    final statusColor = revealed ? AppColors.success : AppColors.textMuted;

    return Material(
      color: AppColors.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSizes.space16,
            AppSizes.space8,
            AppSizes.space16,
            AppSizes.space12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header: name + status + close
              Row(
                children: [
                  Expanded(
                    child: Text(
                      regionName(region, langCode),
                      style: const TextStyle(
                        fontSize: AppSizes.fontTitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  _Chip(key: const Key('region_status'), label: '${l.regionStatusTitle}: $statusLabel', color: statusTint),
                  const SizedBox(width: AppSizes.space8),
                  Icon(revealed ? Icons.visibility : Icons.visibility_off, size: 16, color: statusColor),
                  const SizedBox(width: AppSizes.space4),
                  Text(
                    revealed ? l.regionsheetRevealed : l.regionsheetUnknown,
                    style: TextStyle(
                      fontSize: AppSizes.fontBodySmall,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(width: AppSizes.space8),
                  IconButton(
                    iconSize: 20,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
                    tooltip: l.commonCloseBtn,
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: onClose,
                  ),
                ],
              ),
              if (revealAd != null) ...[
                const SizedBox(height: AppSizes.space8),
                Align(alignment: AlignmentDirectional.centerStart, child: revealAd!),
              ],
              if (isolation != null) ...[
                const SizedBox(height: AppSizes.space8),
                isolation!,
              ],
              const Divider(height: AppSizes.space8, color: AppColors.cardBorder),
              const SizedBox(height: AppSizes.space4),
              Flexible(
                child: SingleChildScrollView(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Column 1: state bars
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionTitle(l.regionsheetState),
                            if (!revealed)
                              Padding(
                                padding: const EdgeInsetsDirectional.only(bottom: AppSizes.space4),
                                child: Text(
                                  l.regionFogged,
                                  style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
                                ),
                              ),
                            ...bars,
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSizes.space16),
                      // Column 2: crossings + tags
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionTitle(l.regionsheetTransport),
                            _PortRow(icon: Icons.flight, label: l.regionPortAir, closed: airClosed, l: l),
                            _PortRow(icon: Icons.directions_boat, label: l.regionPortSea, closed: seaClosed, l: l),
                            _PortRow(icon: Icons.alt_route, label: l.regionPortLand, closed: borderClosed, l: l),
                            const SizedBox(height: AppSizes.space8),
                            _SectionTitle(l.regionsheetTags),
                            Wrap(
                              spacing: AppSizes.space4,
                              runSpacing: AppSizes.space4,
                              children: [
                                for (final t in region.tags) _Chip(label: _tagLabel(l, t), color: AppColors.primary),
                              ],
                            ),
                            const SizedBox(height: AppSizes.space8),
                            _SectionTitle(l.regionsheetLinked),
                            Wrap(
                              spacing: AppSizes.space4,
                              runSpacing: AppSizes.space4,
                              children: [
                                for (final n in neighbors)
                                  _Chip(
                                    label: regionName(n, langCode),
                                    color: AppColors.secondary,
                                    onTap: () => onSelectNeighbor(n),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSizes.space16),
                      // Column 3: local actions (at most 5, those that fit the region's tags)
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _SectionTitle(l.regionActionsTitle),
                            if (actions.isEmpty)
                              Text(
                                l.regionActionsNone,
                                key: const Key('region_actions_none'),
                                style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
                              ),
                            for (final o in actions) ActionTile(option: o, pointsScale: PointsScale.of(role), onTap: () => onPerform(o)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSizes.space4),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: AppSizes.fontCaption,
          fontWeight: FontWeight.bold,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}

/// Label + value row with a bar that fills from the start side (right in RTL).
class _StateBar extends StatelessWidget {
  const _StateBar({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
    this.dim = false,
  });

  final String label;
  final String value;
  final double fraction;
  final Color color;
  final bool dim;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSizes.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.text),
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: AppSizes.fontCaption,
                  fontWeight: FontWeight.bold,
                  color: dim ? AppColors.textMuted : color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: Container(
              height: 6,
              color: AppColors.surfaceElevated,
              alignment: AlignmentDirectional.centerStart,
              child: FractionallySizedBox(
                widthFactor: fraction,
                heightFactor: 1,
                child: ColoredBox(color: color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PortRow extends StatelessWidget {
  const _PortRow({required this.icon, required this.label, required this.closed, required this.l});
  final IconData icon;
  final String label;
  final bool closed;
  final AppLocalizations l;

  @override
  Widget build(BuildContext context) {
    final color = closed ? AppColors.warning : AppColors.success;
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSizes.space2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: AppSizes.space4),
          Expanded(
            child: Text(
              closed ? l.regionPortClosed(label) : l.regionPortOpen(label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({super.key, required this.label, required this.color, this.onTap});
  final String label;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final chip = Container(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.6)),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.w600, color: color),
      ),
    );
    if (onTap == null) return chip;
    return InkWell(
      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
      onTap: onTap,
      child: chip,
    );
  }
}
