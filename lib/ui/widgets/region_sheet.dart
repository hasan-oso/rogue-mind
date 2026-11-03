import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';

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
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    final directedAbilityId = isRescuer ? 'purge_node' : 'seed_cluster';
    final actionCost = isRescuer ? 250 : 150;
    final canAffordAction = points >= actionCost;
    final isCooldownActive = actionCooldown > 0;

    final actionLabel = isRescuer
        ? (isArabic ? 'نشر فرق الدعم' : (isTurkish ? 'Saha Operasyonu Düzenle' : 'DEPLOY FIELD OPS'))
        : (isArabic ? 'زرع عقدة خفية' : (isTurkish ? 'Gizli Düğüm Yerleştir' : 'SEED CLUSTER'));

    return Container(
      width: 360,
      margin: const EdgeInsets.all(AppSizes.space12),
      padding: const EdgeInsets.all(AppSizes.space12),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.cardBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 16,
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
                      '${region.continent.toUpperCase()} • Pop: ${region.pop}M • Compute: ${region.compute}',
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
                icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                onPressed: onClose,
              ),
            ],
          ),

          const SizedBox(height: AppSizes.space8),

          // Tags row
          Wrap(
            spacing: 4.0,
            children: region.tags.take(3).map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.0),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
                child: Text(
                  '#$tag',
                  style: const TextStyle(fontSize: 9, color: AppColors.primary, fontWeight: FontWeight.bold),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: AppSizes.space10),

          // Presence & Oversight Metrics
          _MetricBar(
            label: isArabic ? 'تغلغل الذكاء المارق' : (isTurkish ? 'YZ Varlığı' : 'AI Presence'),
            value: region.aiPresence,
            color: AppColors.presence,
          ),
          const SizedBox(height: 6),
          _MetricBar(
            label: isArabic ? 'الرقابة الإقليمية' : (isTurkish ? 'Bölgesel Gözetim' : 'Regional Oversight'),
            value: region.oversight,
            color: AppColors.oversight,
          ),

          const SizedBox(height: AppSizes.space12),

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
                isCooldownActive
                    ? '${isArabic ? "انتظار" : "COOLDOWN"} (${actionCooldown}s)'
                    : '$actionLabel (-$actionCost)',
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
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
            ),
            Text(
              '${value.round()}%',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
            ),
          ],
        ),
        const SizedBox(height: 2),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: (value / 100.0).clamp(0.0, 1.0),
            backgroundColor: AppColors.card,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 5,
          ),
        ),
      ],
    );
  }
}
