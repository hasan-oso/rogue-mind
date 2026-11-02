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

    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSizes.space12,
        vertical: AppSizes.space8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Row 1: Day counter, Speed controls, Points
          Row(
            children: [
              // Day pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
                child: Text(
                  'Day ${state.day} / 240',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.fontBody,
                    color: AppColors.text,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.space8),

              // Speed controls
              IconButton(
                iconSize: AppSizes.iconSmall,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                icon: Icon(speed == 0 ? AppIcons.play : AppIcons.pause, color: AppColors.primary),
                onPressed: onTogglePause,
              ),
              _SpeedButton(label: '1x', targetSpeed: 1, currentSpeed: speed, onSelected: onSpeedChanged),
              _SpeedButton(label: '2x', targetSpeed: 2, currentSpeed: speed, onSelected: onSpeedChanged),
              _SpeedButton(label: '4x', targetSpeed: 4, currentSpeed: speed, onSelected: onSpeedChanged),

              const Spacer(),

              // Points pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space4),
                decoration: BoxDecoration(
                  color: AppColors.bubble.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  border: Border.all(color: AppColors.bubble, width: 1.0),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.flash_on, size: AppSizes.iconSmall, color: AppColors.bubble),
                    const SizedBox(width: AppSizes.space4),
                    Text(
                      '${vars.points.round()}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppSizes.fontBody,
                        color: AppColors.bubble,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSizes.space8),

          // Row 2: Large primary role progress bar
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isRescuer ? 'CONTAINMENT' : 'AUTONOMY',
                          style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.bold,
                            color: isRescuer ? AppColors.primary : AppColors.secondary,
                          ),
                        ),
                        Text(
                          isRescuer
                              ? '${vars.containmentProgress.toStringAsFixed(1)}%'
                              : '${vars.autonomyProgress.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.space2),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                      child: LinearProgressIndicator(
                        value: (isRescuer
                                ? (vars.containmentProgress / 100.0)
                                : (vars.autonomyProgress / 100.0))
                            .clamp(0.0, 1.0),
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isRescuer ? AppColors.primary : AppColors.secondary,
                        ),
                        minHeight: 8.0,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.space12),

              // Threat bar (LoC for rescuer, Countermeasures for rogue)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isRescuer ? 'LOSS OF CONTROL' : 'COUNTERMEASURES',
                          style: const TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.bold,
                            color: AppColors.warning,
                          ),
                        ),
                        Text(
                          isRescuer
                              ? '${vars.lossOfControl.toStringAsFixed(1)}%'
                              : '${vars.countermeasureProgress.toStringAsFixed(1)}%',
                          style: const TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.space2),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                      child: LinearProgressIndicator(
                        value: (isRescuer
                                ? (vars.lossOfControl / 100.0)
                                : (vars.countermeasureProgress / 100.0))
                            .clamp(0.0, 1.0),
                        backgroundColor: AppColors.surfaceElevated,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.warning),
                        minHeight: 8.0,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSizes.space8),

          // Row 3: 4 mini stat badges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _MiniBadge(label: 'Trust', value: '${vars.publicTrust.round()}%', color: AppColors.publicTrust),
              _MiniBadge(label: 'Oversight', value: '${vars.oversightGlobal.round()}%', color: AppColors.oversight),
              _MiniBadge(label: 'Capability', value: '${vars.aiCapability.round()}', color: AppColors.secondary),
              _MiniBadge(label: 'Stealth', value: '${vars.aiStealth.round()}%', color: AppColors.textSecondary),
            ],
          ),
        ],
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
    return InkWell(
      onTap: () => onSelected(targetSpeed),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2.0),
        padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: AppSizes.fontCaption,
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.sea : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6.0, vertical: 2.0),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('$label: ', style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
          Text(value, style: TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }
}
