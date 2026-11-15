import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import 'effect_summary.dart';
import '../../core/plurals.dart';
import 'glossary.dart';
import '../../services/match_controller.dart';

/// Decision window (G10f): only events with choices open it; news never does.
class EventDialog extends StatelessWidget {
  const EventDialog({
    super.key,
    required this.eventData,
    required this.points,
    this.pointsScale = 1.0,
    required this.onChoose,
    this.onAdHook,
    this.adHookEnabled = true,
    this.adHookReason,
    this.controller,
  });

  final Map<String, dynamic> eventData;
  final double points;

  /// How the role reads points (G11h, data/balance.json pointsDisplayScale): prices and effects are shown times this.
  final double pointsScale;
  final ValueChanged<int> onChoose;
  final VoidCallback? onAdHook;

  /// False while a pacing rule blocks the ad: the button stays visible but disabled.
  final bool adHookEnabled;

  /// G14: the short reason the ad is refused (shown beside the disabled button), null when it works.
  final String? adHookReason;

  /// G18: with a controller every decision card has an "i" that explains the indicators its effects name (one line each).
  final MatchController? controller;

  /// The glossary concepts named by the effects of a choice (in order, without repeats).
  static List<String> _glossKeys(List<dynamic> effects) {
    final out = <String>[];
    for (final e in effects) {
      final m = (e as Map).cast<String, dynamic>();
      final k = Glossary.keyOfVar(m['var'] as String);
      if (k != null && !out.contains(k)) out.add(k);
    }
    return out;
  }

  String _getLocalized(dynamic textObj, String langCode, String fallback) {
    if (textObj is Map) {
      return (textObj[langCode] ?? textObj['en'] ?? fallback) as String;
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final kind = eventData['kind'] as String? ?? 'news';
    final textMap = eventData['text'];
    final langCode = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    final eventText = _getLocalized(textMap, langCode, '');
    final choices = (eventData['choices'] as List? ?? []).cast<Map<String, dynamic>>();

    final adHook = eventData['adHook'] as String?;
    final adHookOfferMap = eventData['adHookOffer'];
    final adHookOffer = _getLocalized(adHookOfferMap, langCode, '');

    final kindTitle = switch (kind) {
      'crisis' => l10n.eventKindCrisis,
      'opportunity' => l10n.eventKindOpportunity,
      'decision' => l10n.eventKindDecision,
      _ => l10n.eventKindNews,
    };

    return Dialog(
      backgroundColor: AppColors.surfaceElevated,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSizes.radiusLarge)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620, maxHeight: 360),
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.space16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left Column: Event Type, Icon, Narrative
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.card,
                          radius: 16,
                          child: Icon(AppIcons.forEvent(kind), color: AppColors.primary, size: 18),
                        ),
                        const SizedBox(width: AppSizes.space8),
                        Expanded(
                          child: Text(
                            kindTitle,
                            style: const TextStyle(
                              fontSize: AppSizes.fontTitle,
                              fontWeight: FontWeight.bold,
                              color: AppColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSizes.space12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(AppSizes.space12),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: SingleChildScrollView(
                          child: Text(
                            eventText,
                            style: const TextStyle(
                              fontSize: AppSizes.fontBody,
                              color: AppColors.text,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppSizes.space16),
              Container(width: 1, color: AppColors.cardBorder),
              const SizedBox(width: AppSizes.space16),

              // Right Column: Choices & Ad Hook
              Expanded(
                flex: 5,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (choices.isNotEmpty) ...[
                        Text(
                          l10n.eventDecisionsHeader,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: AppSizes.space8),
                      ],

                      // Choices list
                      ...choices.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final choice = entry.value;
                        final label = _getLocalized(choice['label'], langCode, l10n.eventOptionN(nf.n(idx + 1)));
                        final cost = (choice['costPoints'] as int?) ?? 0;
                        final canAfford = points >= cost;

                        return Padding(
                          padding: const EdgeInsets.only(bottom: AppSizes.space8),
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.card,
                              foregroundColor: AppColors.text,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                side: BorderSide(
                                  color: canAfford ? AppColors.primary.withValues(alpha: 0.5) : Colors.transparent,
                                ),
                              ),
                            ),
                            onPressed: canAfford ? () => onChoose(idx) : null,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        label,
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        summarizeEffects(l10n, choice['effects'] as List? ?? const [], pointsScale: pointsScale),
                                        key: Key('event_choice_effects_$idx'),
                                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                if (controller != null && _glossKeys(choice['effects'] as List? ?? const []).isNotEmpty)
                                  IconButton(
                                    key: Key('event_choice_info_$idx'),
                                    tooltip: l10n.glossaryTapHint,
                                    visualDensity: VisualDensity.compact,
                                    constraints: const BoxConstraints(minWidth: AppSizes.minTouch, minHeight: AppSizes.minTouch),
                                    icon: const Icon(Icons.info_outline, size: 20, color: AppColors.bubble),
                                    onPressed: () => Glossary.show(context, controller!, _glossKeys(choice['effects'] as List? ?? const [])),
                                  ),
                                if (cost > 0)
                                  Container(
                                    margin: const EdgeInsetsDirectional.only(start: 6),
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: canAfford ? AppColors.bubble.withValues(alpha: 0.2) : AppColors.warning.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                    ),
                                    child: Text(
                                      l10n.eventPtsCost(Plurals.points(l10n, cost * pointsScale)),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: canAfford ? AppColors.bubble : AppColors.warning,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),

                      // Rewarded ad hook option if available
                      if (adHook != null && adHookOffer.isNotEmpty && onAdHook != null) ...[
                        const SizedBox(height: AppSizes.space4),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.bubble,
                            side: const BorderSide(color: AppColors.bubble),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                            ),
                          ),
                          icon: const Icon(AppIcons.ads, size: 14),
                          label: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  adHookOffer,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: AppColors.bubble.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                                child: Text(l10n.eventAdBadge, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.bubble)),
                              ),
                            ],
                          ),
                          onPressed: adHookEnabled ? onAdHook : null,
                        ),
                        if (!adHookEnabled && adHookReason != null)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSizes.space4),
                            child: Text(adHookReason!, key: const Key('event_ad_reason'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted)),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
