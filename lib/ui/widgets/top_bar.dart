import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';

class MatchTopBar extends StatelessWidget {
  const MatchTopBar({
    super.key,
    required this.state,
    required this.speed,
    required this.onSpeedChanged,
    required this.onTogglePause,
  });

  final MatchState state;
  final int speed;
  final ValueChanged<int> onSpeedChanged;
  final VoidCallback onTogglePause;

  @override
  Widget build(BuildContext context) {
    final vars = state.globalVars;
    final isRescuer = state.role == 'rescuer';
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    // News Ticker message based on state
    String newsTicker;
    if (state.day < 5) {
      newsTicker = isArabic
          ? 'المختبر: رصد نشاط سيبراني غير اعتيادي'
          : (isTurkish ? 'Laboratuvar: Olağandışı siber aktivite' : 'INITIAL BREACH: Unusual neural thread');
    } else if (vars.lossOfControl > 50) {
      newsTicker = isArabic
          ? 'تحذير عاجل: الذكاء المارق يتجاوز 50%'
          : (isTurkish ? 'Acil Uyarı: Başıboş YZ %50\'yi aştı' : 'GLOBAL ALERT: Rogue AI controls > 50%');
    } else {
      newsTicker = isArabic
          ? 'الأنظمة العالمية: استمرار محاولات العزل'
          : (isTurkish ? 'Küresel Sistemler: İzolasyon sürüyor' : 'GLOBAL TELEMETRY: Active subversion underway');
    }

    return Container(
      height: 48,
      color: AppColors.surface.withValues(alpha: 0.95),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Left: News Ticker
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.public, size: 12, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  isArabic ? 'الأخبار' : (isTurkish ? 'HABER' : 'NEWS'),
                  style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 160),
            child: Text(
              newsTicker,
              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),

          const SizedBox(width: 8),

          // Day counter & Speed
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Text(
              'Day ${state.day} / 240',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.text),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            iconSize: 16,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            icon: Icon(speed == 0 ? AppIcons.play : AppIcons.pause, color: AppColors.primary),
            onPressed: onTogglePause,
          ),
          _SpeedButton(label: '1x', targetSpeed: 1, currentSpeed: speed, onSelected: onSpeedChanged),
          _SpeedButton(label: '2x', targetSpeed: 2, currentSpeed: speed, onSelected: onSpeedChanged),

          const SizedBox(width: AppSizes.space16),

          // Metric 1: Containment / Autonomy
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRescuer ? 'CONTAINMENT' : 'AUTONOMY',
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
              Text(
                '${(isRescuer ? vars.containmentProgress : vars.autonomyProgress).toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.text),
              ),
            ],
          ),

          const SizedBox(width: 12),

          // Metric 2: Loss of Control / Countermeasures
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isRescuer ? 'LOSS OF CONTROL' : 'COUNTERMEASURES',
                style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.presence),
              ),
              Text(
                '${(isRescuer ? vars.lossOfControl : vars.countermeasureProgress).toStringAsFixed(1)}%',
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.presence),
              ),
            ],
          ),

          const SizedBox(width: 12),

          // Points Pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.bubble.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              border: Border.all(color: AppColors.bubble.withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on, size: 14, color: AppColors.bubble),
                const SizedBox(width: 2),
                Text(
                  '${vars.points.round()}',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.bubble),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({
    required this.label,
    required this.targetSpeed,
    required this.currentSpeed,
    required this.onSelected,
  });

  final String label;
  final int targetSpeed;
  final int currentSpeed;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = targetSpeed == currentSpeed;
    return GestureDetector(
      onTap: () => onSelected(targetSpeed),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 1),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.sea : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
