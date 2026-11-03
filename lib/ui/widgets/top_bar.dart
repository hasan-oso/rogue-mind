import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';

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
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    final roleLabel = isRescuer ? l.topbarRoleRescuer : l.topbarRoleRogue;

    final cureVal = isRescuer ? vars.containmentProgress : vars.autonomyProgress;
    final threatVal = isRescuer ? vars.lossOfControl : vars.countermeasureProgress;

    return Container(
      height: 44,
      color: AppColors.surface.withValues(alpha: 0.95),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            // Role Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: isRescuer ? AppColors.primary.withValues(alpha: 0.2) : AppColors.secondary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                border: Border.all(color: isRescuer ? AppColors.primary : AppColors.secondary),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    AppIcons.forRole(state.role),
                    size: 14,
                    color: isRescuer ? AppColors.primary : AppColors.secondary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    roleLabel,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isRescuer ? AppColors.primary : AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: AppSizes.space8),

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
                    nf.n(vars.points),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.bubble),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    l.topbarPts,
                    style: const TextStyle(fontSize: 9, color: AppColors.bubble, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            const SizedBox(width: AppSizes.space12),

            // Metric 1: Containment / Autonomy (Plague Inc. style Cure bar)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                border: Border.all(color: AppColors.oversight.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.science, size: 14, color: AppColors.oversight),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRescuer ? l.topbarContainment : l.topbarAutonomy,
                        style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.oversight),
                      ),
                      Text(
                        '${nf.d1(cureVal)}%',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.text),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: SizedBox(
                      width: 48,
                      child: LinearProgressIndicator(
                        value: (cureVal / 100.0).clamp(0.0, 1.0),
                        backgroundColor: AppColors.card,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.oversight),
                        minHeight: 4,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: AppSizes.space8),

            // Metric 2: Loss of Control / Countermeasures (Spread bar)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                border: Border.all(color: AppColors.presence.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.presence),
                  const SizedBox(width: 6),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isRescuer ? l.topbarLossOfControl : l.topbarCountermeasures,
                        style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.presence),
                      ),
                      Text(
                        '${nf.d1(threatVal)}%',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.presence),
                      ),
                    ],
                  ),
                  const SizedBox(width: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: SizedBox(
                      width: 48,
                      child: LinearProgressIndicator(
                        value: (threatVal / 100.0).clamp(0.0, 1.0),
                        backgroundColor: AppColors.card,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.presence),
                        minHeight: 4,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(width: AppSizes.space12),

            // Day counter
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              ),
              child: Text(
                l.matchDayof(nf.n(state.day), nf.n(240)),
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.text),
              ),
            ),
            const SizedBox(width: 4),

            // Speed controls
            IconButton(
              iconSize: 16,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              tooltip: speed == 0 ? l.topbarResume : l.matchPauseBtn,
              icon: Icon(speed == 0 ? AppIcons.play : AppIcons.pause, color: AppColors.primary),
              onPressed: onTogglePause,
            ),
            _SpeedButton(label: l.topbarSpeedX(nf.n(1)), targetSpeed: 1, currentSpeed: speed, onSelected: onSpeedChanged),
            _SpeedButton(label: l.topbarSpeedX(nf.n(2)), targetSpeed: 2, currentSpeed: speed, onSelected: onSpeedChanged),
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
