import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';

class NewsTickerBar extends StatelessWidget {
  const NewsTickerBar({
    super.key,
    required this.controller,
  });

  final MatchController controller;

  String _generateNewsText(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    // 0. Most recent scenario event (A15): headline stays for 6 simulated days
    final latest = controller.latestNews;
    if (latest != null && controller.state.day - latest.day <= 6) {
      final headline = (latest.text[langCode] ?? latest.text['en']) as String?;
      if (headline != null && headline.isNotEmpty) return headline;
    }

    // 1. Check for closed ports in any region
    for (final r in controller.state.regions.values) {
      if (controller.isAirportClosed(r)) {
        return l.newsAirspaceClosed(r.name.isNotEmpty ? r.name : r.id);
      }
      if (controller.isSeaportClosed(r)) {
        return l.newsSeaportClosed(r.name.isNotEmpty ? r.name : r.id);
      }
      if (controller.isBorderClosed(r)) {
        return l.newsBorderClosed(r.name.isNotEmpty ? r.name : r.id);
      }
    }

    // 2. High Cure / Containment Progress
    final cure = controller.cureProgress;
    if (cure >= 0.8) {
      return l.newsLabsFinal(nf.n((cure * 100).toInt()));
    } else if (cure >= 0.5) {
      return l.newsResearchCoalition;
    }

    // 3. High Threat / Spread
    final spread = controller.state.globalVars.lossOfControl;
    if (spread >= 80.0) {
      return l.newsRedAlert(nf.n(spread.toInt()));
    } else if (spread >= 50.0) {
      return l.newsIntelReport(nf.n(50));
    }

    // 4. Initial days
    if (controller.state.day < 5) {
      return l.newsCyberObservatory;
    }

    // 5. Default ambient news
    return l.newsAmbient;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final newsText = _generateNewsText(context);

    return Container(
      height: 26,
      decoration: BoxDecoration(
        color: AppColors.sea.withValues(alpha: 0.9),
        border: const Border(
          top: BorderSide(color: AppColors.surfaceElevated, width: 1),
          bottom: BorderSide(color: AppColors.surfaceElevated, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space8),
      child: Row(
        children: [
          // Breaking news badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: const Color(0xFFD32F2F),
              borderRadius: BorderRadius.circular(2),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.flash_on, size: 10, color: Colors.white),
                const SizedBox(width: 3),
                Text(
                  l.newsBadge,
                  style: const TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.space8),

          // News headline
          Expanded(
            child: Text(
              newsText,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.text,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
