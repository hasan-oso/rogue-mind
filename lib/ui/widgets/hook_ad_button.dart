import 'package:flutter/material.dart';
import '../../core/icons.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';
import 'ad_reason.dart';

/// A rewarded-ad button inside a match (docs/G11_SPEC.md 6): clearly marked AD, disabled while any ad runs or while the
/// pacing gate (cooldown, per-match cap, daily cap) blocks it. The reward goes through [MatchController.watchAdFor].
class HookAdButton extends StatelessWidget {
  const HookAdButton({super.key, required this.controller, required this.hookId, required this.label, this.payload, this.enabled = true, this.showReason = true});

  final MatchController controller;
  final String hookId;
  final String label;
  final Map<String, dynamic>? payload;

  /// A condition of the place the button is in (for example "the country is still unknown").
  final bool enabled;

  /// G14: the short reason of a refusal beside the button (a place that writes its own reason turns this off).
  final bool showReason;

  @override
  Widget build(BuildContext context) {
    if (controller.learn) return const SizedBox.shrink(); // a lesson shows no ad button at all
    final l = AppLocalizations.of(context);
    final blocked = !enabled || controller.adBusy || controller.adBlock(hookId) != null;
    final button = OutlinedButton.icon(
      key: Key('ad_$hookId'),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.bubble,
        side: BorderSide(color: AppColors.bubble.withValues(alpha: blocked ? 0.35 : 1)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        minimumSize: const Size(0, AppSizes.minTouch),
      ),
      icon: const Icon(AppIcons.ads, size: 14),
      label: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontCaption))),
        const SizedBox(width: 4),
        Text(l.matchAdBadge, style: const TextStyle(fontSize: 9, color: AppColors.bubble)),
      ]),
      onPressed: blocked ? null : () => controller.watchAdFor(hookId, payload: payload),
    );
    if (!showReason) return button;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSizes.space8,
      children: [button, AdReasonNote(controller: controller, hookId: hookId)],
    );
  }
}
