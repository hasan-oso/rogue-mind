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

    return Container(
      padding: const EdgeInsets.all(AppSizes.space16),
      decoration: const BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusLarge)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Region Name & Close
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    region.name,
                    style: const TextStyle(
                      fontSize: AppSizes.fontTitle,
                      fontWeight: FontWeight.bold,
                      color: AppColors.text,
                    ),
                  ),
                  Text(
                    '${region.continent.toUpperCase()} • Pop: ${region.pop}M • Compute: ${region.compute}',
                    style: const TextStyle(
                      fontSize: AppSizes.fontBodySmall,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                onPressed: onClose,
              ),
            ],
          ),

          const SizedBox(height: AppSizes.space12),

          // Tags row
          Wrap(
            spacing: AppSizes.space4,
            children: region.tags.map((tag) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: 2.0),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
                child: Text(
                  '#$tag',
                  style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.primary),
                ),
              );
            }).toList(),
          ),

          const SizedBox(height: AppSizes.space16),

          // Metrics Bars: Presence & Oversight & Trust
          _MetricBar(
            label: 'AI Presence',
            value: region.aiPresence,
            color: AppColors.presence,
          ),
          const SizedBox(height: AppSizes.space8),
          _MetricBar(
            label: 'Regional Oversight',
            value: region.oversight,
            color: AppColors.oversight,
          ),
          const SizedBox(height: AppSizes.space8),
          _MetricBar(
            label: 'Regional Trust',
            value: region.trust,
            color: AppColors.publicTrust,
          ),

          const SizedBox(height: AppSizes.space16),

          // Directed Action Button (D27)
          if (onUseAction != null)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isRescuer ? AppColors.primary : AppColors.secondary,
                  foregroundColor: AppColors.sea,
                  padding: const EdgeInsets.symmetric(vertical: AppSizes.space12),
                ),
                icon: Icon(isRescuer ? Icons.security : Icons.cloud_upload),
                label: Text(
                  actionCooldown > 0
                      ? 'Cooldown ($actionCooldown days)'
                      : (isRescuer ? 'Direct Intervention (-15 Pts)' : 'Deploy Node Seed (-15 Pts)'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                onPressed: (actionCooldown > 0 || points < 15)
                    ? null
                    : () {
                        final actionId = isRescuer ? 'purge_node' : 'seed_cluster';
                        onUseAction?.call(actionId);
                      },
              ),
            ),
        ],
      ),
    );
  }
}

class _MetricBar extends StatelessWidget {
  const _MetricBar({required this.label, required this.value, required this.color});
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
            Text(label, style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary)),
            Text('${value.toStringAsFixed(1)}%',
                style: TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold, color: color)),
          ],
        ),
        const SizedBox(height: 2.0),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          child: LinearProgressIndicator(
            value: (value / 100.0).clamp(0.0, 1.0),
            backgroundColor: AppColors.card,
            valueColor: AlwaysStoppedAnimation<Color>(color),
            minHeight: 6.0,
          ),
        ),
      ],
    );
  }
}
