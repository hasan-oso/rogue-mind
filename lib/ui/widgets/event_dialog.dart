import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';

class EventDialog extends StatelessWidget {
  const EventDialog({
    super.key,
    required this.eventData,
    required this.points,
    required this.onChoose,
    this.onAdHook,
  });

  final Map<String, dynamic> eventData;
  final double points;
  final ValueChanged<int> onChoose;
  final VoidCallback? onAdHook;

  @override
  Widget build(BuildContext context) {
    final kind = eventData['kind'] as String? ?? 'news';
    final textMap = eventData['text'] as Map<String, dynamic>? ?? {};
    final eventText = textMap['en'] ?? '';
    final choices = (eventData['choices'] as List? ?? []).cast<Map<String, dynamic>>();

    final adHook = eventData['adHook'] as String?;
    final adHookOfferMap = eventData['adHookOffer'] as Map<String, dynamic>?;
    final adHookOffer = adHookOfferMap?['en'];

    return Dialog(
      backgroundColor: AppColors.surfaceElevated,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppSizes.eventDialogMaxWidth),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.space20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header with event icon
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.card,
                    radius: 20,
                    child: Icon(AppIcons.forEvent(kind), color: AppColors.primary, size: AppSizes.iconMedium),
                  ),
                  const SizedBox(width: AppSizes.space12),
                  Expanded(
                    child: Text(
                      kind.toUpperCase(),
                      style: const TextStyle(
                        fontSize: AppSizes.fontTitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: AppSizes.space16),

              // Narrative text
              Text(
                eventText,
                style: const TextStyle(
                  fontSize: AppSizes.fontBodyLarge,
                  color: AppColors.text,
                  height: 1.4,
                ),
              ),

              const SizedBox(height: AppSizes.space20),

              // Choices list
              ...choices.asMap().entries.map((entry) {
                final idx = entry.key;
                final choice = entry.value;
                final label = (choice['label'] as Map<String, dynamic>?)?['en'] ?? 'Option ${idx + 1}';
                final cost = (choice['costPoints'] as int?) ?? 0;
                final canAfford = points >= cost;

                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.space8),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.card,
                      foregroundColor: AppColors.text,
                      padding: const EdgeInsets.all(AppSizes.space12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                        side: BorderSide(
                          color: canAfford ? AppColors.primary.withValues(alpha: 0.5) : Colors.transparent,
                        ),
                      ),
                    ),
                    onPressed: canAfford ? () => onChoose(idx) : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            style: const TextStyle(fontSize: AppSizes.fontBody, fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (cost > 0)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            ),
                            child: Text(
                              '-$cost Pts',
                              style: TextStyle(
                                fontSize: AppSizes.fontCaption,
                                color: canAfford ? AppColors.bubble : AppColors.warning,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),

              // AdHook Offer (Optional Reward)
              if (adHook != null && adHookOffer != null && onAdHook != null) ...[
                const SizedBox(height: AppSizes.space8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.bubble,
                    side: const BorderSide(color: AppColors.bubble, width: 1.5),
                    padding: const EdgeInsets.all(AppSizes.space12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusMedium)),
                  ),
                  icon: const Icon(AppIcons.ads, size: AppSizes.iconSmall),
                  label: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          adHookOffer,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: AppColors.bubble,
                          borderRadius: BorderRadius.circular(2),
                        ),
                        child: const Text(
                          'AD',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.sea),
                        ),
                      ),
                    ],
                  ),
                  onPressed: onAdHook,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

