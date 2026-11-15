import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';
import '../../core/plurals.dart';

/// One action row (D75): name, one plain sentence, the cost, a "harsh" mark, and why it is unavailable when it is.
/// Used by the region sheet (local actions) and the adversary screen (strategic actions).
class ActionTile extends StatelessWidget {
  const ActionTile({super.key, required this.option, required this.onTap, this.pointsScale = 1.0});

  /// How the role reads points (G11h): the price is shown times this.
  final double pointsScale;
  final ActionOption option;
  final VoidCallback onTap;

  static String _text(Map<String, dynamic> m, String lang) => (m[lang] ?? m['en'] ?? '').toString();

  /// The reason of a block in the player's language.
  static String blockText(AppLocalizations l, NumFmt nf, ActionOption o) {
    switch (o.block) {
      case 'points': // l10n-ok: block code, not text
        return l.actionBlockPoints;
      case 'cooldown': // l10n-ok: block code, not text
        return l.actionWait(Plurals.days(l, o.cooldownLeft));
      case 'once': // l10n-ok: block code, not text
        return l.actionBlockOnce;
      case 'trust': // l10n-ok: block code, not text
        return l.actionBlockTrust;
      case 'requires': // l10n-ok: block code, not text
        return l.actionBlockRequires;
      default:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final enabled = option.enabled;
    final accent = option.harsh ? AppColors.warning : AppColors.primary;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSizes.space4),
      child: Opacity(
        opacity: enabled ? 1.0 : 0.55,
        child: Material(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          child: InkWell(
            key: Key('action_${option.id}'),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            onTap: enabled ? onTap : null,
            child: Container(
              constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space8, vertical: AppSizes.space4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                border: Border.all(color: accent.withValues(alpha: enabled ? 0.6 : 0.2)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _text(option.name, lang),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: AppSizes.fontBodySmall,
                            fontWeight: FontWeight.bold,
                            color: AppColors.text,
                          ),
                        ),
                        Text(
                          enabled ? _text(option.description, lang) : '${_text(option.description, lang)}\n${blockText(l, nf, option)}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: AppSizes.fontCaption,
                            color: enabled ? AppColors.textSecondary : AppColors.warning,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSizes.space8),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsetsDirectional.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space2),
                        decoration: BoxDecoration(
                          color: AppColors.bubble.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                        ),
                        child: Text(
                          l.actionCost(Plurals.points(l, option.cost * pointsScale)),
                          style: const TextStyle(
                            fontSize: AppSizes.fontCaption,
                            fontWeight: FontWeight.bold,
                            color: AppColors.bubble,
                          ),
                        ),
                      ),
                      if (option.harsh)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSizes.space2),
                          child: Text(
                            l.actionHarsh,
                            style: const TextStyle(
                              fontSize: AppSizes.fontCaption,
                              fontWeight: FontWeight.bold,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
