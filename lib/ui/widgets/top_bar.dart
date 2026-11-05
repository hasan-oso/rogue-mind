import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/points_scale.dart';
import '../../core/svg_icon.dart';
import '../../l10n/gen/app_localizations.dart';

class MatchTopBar extends StatelessWidget {
  const MatchTopBar({
    super.key,
    required this.state,
    required this.speed,
    required this.onSpeedChanged,
    required this.onTogglePause,
    this.ownProgress,
    this.opponentProgress,
    this.totalDays = 240,
    this.undetected = false,
    this.authority,
    this.authorityMax = 150,
    this.lockedSpeeds = const {},
    this.onLockedSpeed,
  });

  /// Speeds that are still locked in this match (x2 / x4 until an ad unlocks them); they show a lock.
  final Set<int> lockedSpeeds;

  /// A locked speed was tapped: the screen offers the ad.
  final ValueChanged<int>? onLockedSpeed;

  /// The rescuer's authority (free play, G11d). When given, it replaces the two progress bars: the rescuer's map shows
  /// authority and points only (its four bars live on the control screen).
  final double? authority;
  final double authorityMax;

  final MatchState state;
  final int speed;
  final ValueChanged<int> onSpeedChanged;
  final VoidCallback onTogglePause;

  /// The player's goal progress (0..100). Null: derived from the global vars of [state].
  final double? ownProgress;

  /// The adversary's progress (0..100). Null: derived from the global vars of [state].
  final double? opponentProgress;
  final int totalDays;

  /// The adversary has not started to move: its bar shows the world's attention ("not detected yet") instead of 0%.
  final bool undetected;

  static const double _height = 44;

  @override
  Widget build(BuildContext context) {
    final vars = state.globalVars;
    final isRescuer = state.role == 'rescuer';
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    final own = (ownProgress ?? (isRescuer ? vars.containmentProgress : vars.autonomyProgress)).clamp(0.0, 100.0);
    final opp = (opponentProgress ?? (isRescuer ? vars.lossOfControl : vars.countermeasureProgress)).clamp(0.0, 100.0);
    final attention = vars.attention.clamp(0.0, 100.0);

    return Container(
      height: _height,
      color: AppColors.surface.withValues(alpha: 0.95),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8),
      child: Row(
        children: [
          // Points pill
          Container(
            key: const Key('topbar_points'),
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space4),
            decoration: BoxDecoration(
              color: AppColors.bubble.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              border: Border.all(color: AppColors.bubble.withValues(alpha: 0.5)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on, size: 14, color: AppColors.bubble),
                const SizedBox(width: AppSizes.space2),
                Text(
                  nf.n(vars.points * PointsScale.of(state.role)),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.bubble),
                ),
                const SizedBox(width: AppSizes.space2),
                Text(
                  l.topbarPts,
                  style: const TextStyle(fontSize: 9, color: AppColors.bubble, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.space12),

          if (authority != null)
            Expanded(
              child: Container(
                key: const Key('topbar_authority'),
                padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space2),
                decoration: BoxDecoration(
                  color: AppColors.surfaceElevated,
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    const SvgIcon('authority', size: 18, color: AppColors.primary),
                    const SizedBox(width: AppSizes.space8),
                    Text(nf.n(authority!), key: const Key('topbar_authority_value'), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.primary)),
                    const SizedBox(width: AppSizes.space8),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l.topbarAuthority, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.primary)),
                          const SizedBox(height: 2),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value: (authority! / authorityMax).clamp(0.0, 1.0),
                              backgroundColor: AppColors.card,
                              valueColor: AlwaysStoppedAnimation<Color>(authority! < 30 ? AppColors.warning : AppColors.primary),
                              minHeight: 4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
          // Adversary bar: AI autonomy (rescuer) / human countermeasures (rogue AI)
          Expanded(
            child: _ProgressBar(
              key: const Key('topbar_adversary'),
              icon: Icons.warning_amber_rounded,
              label: undetected ? l.topbarUndetected : (isRescuer ? l.statLossOfControl : l.topbarCountermeasures),
              value: undetected ? attention : opp,
              color: undetected ? AppColors.warning : AppColors.presence,
              valueText: undetected ? '${nf.n(attention)}%' : '${nf.d1(opp)}%',
            ),
          ),
          const SizedBox(width: AppSizes.space8),

          // Own goal bar: containment (rescuer) / autonomy (rogue AI)
          Expanded(
            child: _ProgressBar(
              key: const Key('topbar_containment'),
              icon: Icons.science,
              label: isRescuer ? l.topbarContainment : l.topbarAutonomy,
              value: own,
              color: AppColors.oversight,
              valueText: '${nf.d1(own)}%',
            ),
          ),
          ],
          const SizedBox(width: AppSizes.space12),

          // Day counter
          Container(
            key: const Key('topbar_day'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: AppSizes.space4),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Text(
              l.matchDayof(nf.n(state.day), nf.n(totalDays)),
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.text),
            ),
          ),
          const SizedBox(width: AppSizes.space4),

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
          _SpeedButton(key: const Key('speed_2'), label: l.topbarSpeedX(nf.n(2)), targetSpeed: 2, currentSpeed: speed, locked: lockedSpeeds.contains(2), onSelected: lockedSpeeds.contains(2) ? (s) => onLockedSpeed?.call(s) : onSpeedChanged),
          _SpeedButton(key: const Key('speed_4'), label: l.topbarSpeedX(nf.n(4)), targetSpeed: 4, currentSpeed: speed, locked: lockedSpeeds.contains(4), onSelected: lockedSpeeds.contains(4) ? (s) => onLockedSpeed?.call(s) : onSpeedChanged),
        ],
      ),
    );
  }
}

/// A compact labelled bar that fills from the start side (right in RTL).
class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
    required this.valueText,
  });

  final IconData icon;
  final String label;
  final double value; // 0..100
  final Color color;
  final String valueText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space2),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: color),
              const SizedBox(width: AppSizes.space4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: color),
                ),
              ),
              Text(
                valueText,
                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.text),
              ),
            ],
          ),
          const SizedBox(height: AppSizes.space2),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.space2),
            child: LinearProgressIndicator(
              value: (value / 100.0).clamp(0.0, 1.0),
              backgroundColor: AppColors.card,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 4,
            ),
          ),
        ],
      ),
    );
  }
}

class _SpeedButton extends StatelessWidget {
  const _SpeedButton({
    super.key,
    this.locked = false,
    required this.label,
    required this.targetSpeed,
    required this.currentSpeed,
    required this.onSelected,
  });

  final String label;
  final bool locked;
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
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (locked) const Padding(padding: EdgeInsets.only(right: 2), child: Icon(Icons.lock, size: 9, color: AppColors.bubble)),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: isSelected ? AppColors.sea : (locked ? AppColors.bubble : AppColors.textSecondary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
