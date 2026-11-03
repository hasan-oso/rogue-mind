import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';

class RegionDetailSheet extends StatelessWidget {
  const RegionDetailSheet({
    super.key,
    required this.region,
    required this.role,
    required this.points,
    required this.onClose,
    this.onUseAction,
    this.actionCooldown = 0,
  });

  final RegionState region;
  final String role;
  final double points;
  final VoidCallback onClose;
  final void Function(String abilityId)? onUseAction;
  final int actionCooldown;

  @override
  Widget build(BuildContext context) {
    final isRescuer = role == 'rescuer';
    final langCode = Localizations.localeOf(context).languageCode;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    final directedAbilityId = isRescuer ? 'purge_node' : 'seed_cluster'; // l10n-ok: ability ids, not text
    final actionCost = isRescuer ? 250 : 150;
    final canAffordAction = points >= actionCost;
    final isCooldownActive = actionCooldown > 0;

    final actionLabel = isRescuer ? l.regionActionDeploy(nf.n(actionCost)) : l.regionActionSeed(nf.n(actionCost));

    // S / I / D Calculations (Plague Inc. SIR Model)
    final totalPopMillions = region.pop * 100; // e.g. 5 -> 500M
    final infectedRatio = (region.aiPresence / 100.0).clamp(0.0, 1.0);
    final deadRatio = (infectedRatio * (region.oversight / 200.0)).clamp(0.0, 1.0);
    final healthyRatio = (1.0 - infectedRatio).clamp(0.0, 1.0);

    final infectedCount = (totalPopMillions * infectedRatio).round();
    final deadCount = (totalPopMillions * deadRatio).round();
    final healthyCount = (totalPopMillions * healthyRatio).round();

    // Transport Ports Status
    final airportClosed = region.oversight > 65;
    final seaportClosed = region.oversight > 75;
    final borderClosed = region.oversight > 85;

    return Container(
      width: 380,
      margin: const EdgeInsets.all(AppSizes.space12),
      padding: const EdgeInsets.all(AppSizes.space12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.98),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.cardBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 18,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Name & Close Button
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      region.name,
                      style: const TextStyle(
                        fontSize: AppSizes.fontBodyLarge,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      l.regionHeaderLine(_continentName(region.continent, langCode).toUpperCase(), nf.n(totalPopMillions), nf.n(region.compute)),
                      style: const TextStyle(
                        fontSize: AppSizes.fontCaption,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                iconSize: 18,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                tooltip: l.commonCloseBtn,
                icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                onPressed: onClose,
              ),
            ],
          ),

          const SizedBox(height: AppSizes.space8),

          // S / I / D Tripartite Progress Bar (Plague Inc. Standard)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.regionHealthy(nf.n(healthyCount)),
                        style: const TextStyle(fontSize: 9, color: Color(0xFF38BDF8), fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l.regionInfected(nf.n(infectedCount)),
                        style: const TextStyle(fontSize: 9, color: AppColors.presence, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l.regionDead(nf.n(deadCount)),
                        style: const TextStyle(fontSize: 9, color: AppColors.textMuted, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.end,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        if (healthyRatio > 0)
                          Expanded(
                            flex: (healthyRatio * 100).round(),
                            child: Container(color: const Color(0xFF38BDF8)),
                          ),
                        if (infectedRatio > 0)
                          Expanded(
                            flex: (infectedRatio * 100).round(),
                            child: Container(color: AppColors.presence),
                          ),
                        if (deadRatio > 0)
                          Expanded(
                            flex: (deadRatio * 100).round(),
                            child: Container(color: AppColors.textMuted),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSizes.space8),

          // Transport Ports Status (Plague Inc. Section 6.1)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Row(
              children: [
                _buildPortStatus(
                  icon: Icons.flight,
                  label: l.regionPortAir,
                  isClosed: airportClosed,
                  l: l,
                ),
                Container(width: 1, height: 18, color: AppColors.cardBorder),
                _buildPortStatus(
                  icon: Icons.directions_boat,
                  label: l.regionPortSea,
                  isClosed: seaportClosed,
                  l: l,
                ),
                Container(width: 1, height: 18, color: AppColors.cardBorder),
                _buildPortStatus(
                  icon: Icons.alt_route,
                  label: l.regionPortLand,
                  isClosed: borderClosed,
                  l: l,
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSizes.space10),

          // Directed Action Button (D27 rules)
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: isRescuer ? AppColors.primary : AppColors.secondary,
                foregroundColor: AppColors.sea,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
              ),
              icon: Icon(isRescuer ? Icons.shield : Icons.hub, size: 16),
              label: Text(
                isCooldownActive ? l.regionCooldownBtn(nf.n(actionCooldown)) : actionLabel,
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
              onPressed: (!isCooldownActive && canAffordAction && onUseAction != null)
                  ? () => onUseAction!(directedAbilityId)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  /// Continent display name from regions.json (multilingual data map); falls back to the id.
  static String _continentName(String id, String langCode) {
    for (final c in GameRepository.instance.continentsData) {
      if (c['id'] == id) {
        final name = c['name'];
        if (name is Map) return (name[langCode] ?? name['en'] ?? id).toString();
      }
    }
    return id;
  }

  Widget _buildPortStatus({
    required IconData icon,
    required String label,
    required bool isClosed,
    required AppLocalizations l,
  }) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 13, color: isClosed ? AppColors.warning : AppColors.success),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              isClosed ? l.regionPortClosed(label) : l.regionPortOpen(label),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: isClosed ? AppColors.warning : AppColors.success,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
