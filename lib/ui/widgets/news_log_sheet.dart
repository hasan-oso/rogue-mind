import 'package:flutter/material.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import 'ad_reason.dart';
import '../../services/match_controller.dart';

/// Full-screen news log (A13): every scenario event that fired, newest first.
class NewsLogSheet extends StatelessWidget {
  const NewsLogSheet({super.key, required this.controller});

  final MatchController controller;

  static String _kindLabel(AppLocalizations l, String kind) {
    switch (kind) {
      case 'crisis': // l10n-ok: data id
        return l.eventKindCrisis;
      case 'opportunity': // l10n-ok: data id
        return l.eventKindOpportunity;
      case 'decision': // l10n-ok: data id
        return l.eventKindDecision;
      case 'action': // l10n-ok: data id
        return l.newslogKindAction;
      case 'opponent': // l10n-ok: data id
        return l.newslogKindOpponent;
      case 'breach': // l10n-ok: data id
        return l.newslogKindBreach;
      case 'start': // l10n-ok: data id
        return l.newslogKindStart;
      default:
        return l.eventKindNews;
    }
  }

  static Color _kindColor(String kind) {
    switch (kind) {
      case 'crisis': // l10n-ok: data id
        return AppColors.warning;
      case 'opportunity': // l10n-ok: data id
        return AppColors.success;
      case 'decision': // l10n-ok: data id
        return AppColors.secondary;
      case 'action': // l10n-ok: data id
        return AppColors.primary;
      case 'opponent': // l10n-ok: data id
        return AppColors.presence;
      case 'breach': // l10n-ok: data id
        return AppColors.bubble;
      case 'start': // l10n-ok: data id
        return AppColors.primary;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final langCode = Localizations.localeOf(context).languageCode;

    return Material(
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSizes.space16,
                AppSizes.space8,
                AppSizes.space8,
                AppSizes.space4,
              ),
              child: Row(
                children: [
                  const Icon(Icons.newspaper, size: 20, color: AppColors.primary),
                  const SizedBox(width: AppSizes.space8),
                  Expanded(
                    child: Text(
                      l.newslogTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: AppSizes.fontTitle,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.commonCloseBtn,
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.cardBorder),
            // G10f: the ad offer of a headline lives here (a button), never in a window.
            ListenableBuilder(
              listenable: controller,
              builder: (context, _) {
                final offer = controller.openNewsAdOffer;
                final label = offer?.adHookOffer?[langCode] ?? offer?.adHookOffer?['en'];
                if (offer == null || label is! String || label.isEmpty) return const SizedBox.shrink();
                final enabled = controller.adBlock(offer.adHook!) == null;
                return Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSizes.space16,
                    AppSizes.space8,
                    AppSizes.space16,
                    AppSizes.space4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('newslog_ad_offer'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.bubble,
                          side: const BorderSide(color: AppColors.bubble),
                          minimumSize: const Size.fromHeight(AppSizes.minTouch),
                        ),
                        icon: const Icon(AppIcons.ads, size: 16),
                        label: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
                        onPressed: enabled ? () => controller.watchNewsAd(offer) : null,
                      ),
                      // G14: a refused offer says why at once
                      Align(alignment: AlignmentDirectional.centerStart, child: AdReasonNote(controller: controller, hookId: offer.adHook!, maxWidth: 320)),
                    ],
                  ),
                );
              },
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: controller,
                builder: (context, _) {
                  final items = controller.newsHistory.reversed.toList();
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        l.newslogEmpty,
                        style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.textMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSizes.space16,
                      vertical: AppSizes.space8,
                    ),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, color: AppColors.cardBorder),
                    itemBuilder: (context, i) {
                      final it = items[i];
                      final text = (it.text[langCode] ?? it.text['en'])?.toString() ?? '';
                      final color = _kindColor(it.kind);
                      return Padding(
                        padding: const EdgeInsetsDirectional.symmetric(vertical: AppSizes.space8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 72,
                              child: Text(
                                l.newslogDay(nf.n(it.day)),
                                style: const TextStyle(
                                  fontSize: AppSizes.fontBodySmall,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsetsDirectional.symmetric(
                                horizontal: AppSizes.space8,
                                vertical: AppSizes.space2,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                                border: Border.all(color: color.withValues(alpha: 0.6)),
                              ),
                              child: Text(
                                _kindLabel(l, it.kind),
                                style: TextStyle(
                                  fontSize: AppSizes.fontCaption,
                                  fontWeight: FontWeight.bold,
                                  color: color,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSizes.space12),
                            Expanded(
                              child: Text(
                                text,
                                style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.text),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
