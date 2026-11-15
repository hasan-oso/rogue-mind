import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/points_scale.dart';
import '../../core/svg_icon.dart';
import '../../l10n/gen/app_localizations.dart';

/// G11l: the match's top row, ONE slim row: the news ticker (it takes what is left), the day, the speed buttons, the rescuer's
/// authority (rescuer only) and the points. The two progress bars that used to live here are on the World screen and in the
/// World button of the bottom row.
class MatchTopBar extends StatelessWidget {
  const MatchTopBar({
    super.key,
    required this.state,
    required this.speed,
    required this.onSpeedChanged,
    required this.onTogglePause,
    required this.ticker,
    this.height = 44,
    this.totalDays = 240,
    this.authority,
    this.authorityMax = 150,
    this.lockedSpeeds = const {},
    this.onLockedSpeed,
    this.fastSpeeds = true,
    this.note,
    this.onPointsTap,
    this.onAuthorityTap,
  });

  /// G18: a touch on the points or the authority shows its one-line glossary entry.
  final VoidCallback? onPointsTap;
  final VoidCallback? onAuthorityTap;

  /// The x2 / x4 buttons (they open with an ad): a lesson leaves them out, it shows no ad at all.
  final bool fastSpeeds;

  /// G14: a short text that takes the ticker's place for a few seconds (why a tapped x2 / x4 was refused).
  final String? note;

  /// Speeds that are still locked in this match (x2 / x4 until an ad unlocks them); they show a lock.
  final Set<int> lockedSpeeds;

  /// A locked speed was tapped: the screen offers the ad.
  final ValueChanged<int>? onLockedSpeed;

  /// The rescuer's authority (free play, G11d); null for the AI role and the scenarios.
  final double? authority;
  final double authorityMax;

  final MatchState state;
  final int speed;
  final ValueChanged<int> onSpeedChanged;
  final VoidCallback onTogglePause;

  /// The news ticker, shown at the start of the row.
  final Widget ticker;
  final double height;
  final int totalDays;

  @override
  Widget build(BuildContext context) {
    final vars = state.globalVars;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    return Container(
      height: height,
      color: AppColors.surface.withValues(alpha: 0.95),
      padding: EdgeInsets.symmetric(
        horizontal: AppSizes.space8,
        vertical: height >= AppSizes.minTouch ? 0 : 3, // G12b: a 48 dp bar leaves its buttons the whole height
      ),
      child: Row(
        children: [
          Expanded(
            child: note != null
                ? Container(
                    key: const Key('topbar_ad_note'),
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8),
                    decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(AppSizes.radiusSmall), border: Border.all(color: AppColors.bubble.withValues(alpha: 0.6))),
                    child: Text(note!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.bubble)),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                    child: ticker,
                  ),
          ),
          const SizedBox(width: AppSizes.space8),

          // Day counter
          Container(
            key: const Key('topbar_day'),
            padding: const EdgeInsets.symmetric(
              horizontal: 6,
              vertical: AppSizes.space4,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            ),
            child: Text(
              l.matchDayof(nf.n(state.day), nf.n(totalDays)),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 11,
                color: AppColors.text,
              ),
            ),
          ),
          const SizedBox(width: AppSizes.space4),

          // Speed controls
          IconButton(
            iconSize: 16,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
            tooltip: speed == 0 ? l.topbarResume : l.matchPauseBtn,
            icon: Icon(
              speed == 0 ? AppIcons.play : AppIcons.pause,
              color: AppColors.primary,
            ),
            onPressed: onTogglePause,
          ),
          _SpeedButton(
            key: const Key('speed_1'),
            label: l.topbarSpeedX(nf.n(1)),
            targetSpeed: 1,
            currentSpeed: speed,
            onSelected: onSpeedChanged,
          ),
          if (fastSpeeds) ...[
            _SpeedButton(
              key: const Key('speed_2'),
              label: l.topbarSpeedX(nf.n(2)),
              targetSpeed: 2,
              currentSpeed: speed,
              locked: lockedSpeeds.contains(2),
              onSelected: lockedSpeeds.contains(2)
                  ? (s) => onLockedSpeed?.call(s)
                  : onSpeedChanged,
            ),
            _SpeedButton(
              key: const Key('speed_4'),
              label: l.topbarSpeedX(nf.n(4)),
              targetSpeed: 4,
              currentSpeed: speed,
              locked: lockedSpeeds.contains(4),
              onSelected: lockedSpeeds.contains(4)
                  ? (s) => onLockedSpeed?.call(s)
                  : onSpeedChanged,
            ),
          ],
          const SizedBox(width: AppSizes.space8),

          if (authority != null) ...[
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onAuthorityTap,
              child: Container(
              key: const Key('topbar_authority'),
              padding: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: AppSizes.space2,
              ),
              decoration: BoxDecoration(
                color: AppColors.surfaceElevated,
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SvgIcon(
                    'authority',
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSizes.space4),
                  Text(
                    nf.n(authority!),
                    key: const Key('topbar_authority_value'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: authority! < 30
                          ? AppColors.warning
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
            ),
            const SizedBox(width: AppSizes.space4),
          ],

          // Points pill
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onPointsTap,
            child: Container(
            key: const Key('topbar_points'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSizes.space8,
              vertical: AppSizes.space4,
            ),
            decoration: BoxDecoration(
              color: AppColors.bubble.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppSizes.radiusPill),
              border: Border.all(
                color: AppColors.bubble.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on, size: 14, color: AppColors.bubble),
                const SizedBox(width: AppSizes.space2),
                Text(
                  nf.n(vars.points * PointsScale.of(state.role)),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                    color: AppColors.bubble,
                  ),
                ),
                const SizedBox(width: AppSizes.space2),
                Text(
                  l.topbarPts,
                  style: const TextStyle(
                    fontSize: 9,
                    color: AppColors.bubble,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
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
    // G12b: the pill stays small but the touch area is at least 48 x 48 dp (a lesson asks the player to tap x1 on a phone)
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onSelected(targetSpeed),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppSizes.minTouch,
          minHeight: AppSizes.minTouch,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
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
                if (locked)
                  const Padding(
                    padding: EdgeInsets.only(right: 2),
                    child: Icon(Icons.lock, size: 9, color: AppColors.bubble),
                  ),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? AppColors.sea
                        : (locked ? AppColors.bubble : AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
