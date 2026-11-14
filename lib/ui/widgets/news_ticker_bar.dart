import 'dart:async';

import 'package:flutter/material.dart';
import '../../core/icons.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';

/// G17: a headline stays on the bar at least [AppSizes.newsMinShowSec] seconds of real time (at x4 the news used to flip before it could be
/// read); the newest one replaces it when that time is up. A tap still opens the full log.
class NewsTickerBar extends StatefulWidget {
  const NewsTickerBar({super.key, required this.controller, this.onTap, this.embedded = false, this.now});

  /// The clock (tests move it).
  final DateTime Function()? now;

  /// G11l: inside the top row (no borders of its own, as tall as the row lets it be).
  final bool embedded;

  final MatchController controller;
  final VoidCallback? onTap;

  @override
  State<NewsTickerBar> createState() => _NewsTickerBarState();
}

class _NewsTickerBarState extends State<NewsTickerBar> {
  String? _shown;
  DateTime? _since;
  Timer? _later;

  MatchController get controller => widget.controller;
  bool get embedded => widget.embedded;
  VoidCallback? get onTap => widget.onTap;
  DateTime _now() => (widget.now ?? DateTime.now)();

  @override
  void dispose() {
    _later?.cancel();
    super.dispose();
  }

  /// The headline to show now: the fresh one if the shown one has had its time, else the shown one (and a timer to look again).
  String _held(String fresh) {
    final shown = _shown;
    final since = _since;
    if (shown == null || since == null) {
      _shown = fresh;
      _since = _now();
      return fresh;
    }
    if (fresh == shown) return shown;
    final left = Duration(seconds: AppSizes.newsMinShowSec) - _now().difference(since);
    if (left <= Duration.zero) {
      _shown = fresh;
      _since = _now();
      return fresh;
    }
    _later?.cancel();
    _later = Timer(left + const Duration(milliseconds: 50), () {
      if (mounted) setState(() {});
    });
    return shown;
  }

  String _generateNewsText(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    // 0. Most recent scenario event (A15): headline stays for newsHeadlineDays simulated days
    final latest = controller.latestNews;
    if (latest != null && controller.state.day - latest.day <= MatchController.newsHeadlineDays) {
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

    // 2. Own progress (containment for the rescuer, autonomy for the rogue AI)
    final own = controller.ownProgress;
    final rescuer = controller.isRescuer;
    if (own >= 80) {
      return rescuer
          ? l.newsLabsFinal(nf.n(own))
          : l.newsFinalPhaseRogue(nf.n(own));
    } else if (own >= 50) {
      return rescuer ? l.newsResearchCoalition : l.newsBreakthroughRogue;
    }

    // 3. Opponent progress
    final opp = controller.opponentProgress;
    if (opp >= 80) {
      return rescuer
          ? l.newsRedAlert(nf.n(opp))
          : l.newsRedAlertRogue(nf.n(opp));
    } else if (opp >= 50) {
      return rescuer ? l.newsIntelReport(nf.n(50)) : l.newsIntelRogue(nf.n(50));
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
    final newsText = _held(_generateNewsText(context));

    return InkWell(
      onTap: onTap,
      child: Container(
        height: embedded ? null : 26,
        decoration: BoxDecoration(
          color: AppColors.sea.withValues(alpha: 0.9),
          border: embedded
              ? null
              : const Border(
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
                key: const Key('news_text'),
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.text,
                  fontWeight: FontWeight.w500,
                  height: 1.15,
                ),
                maxLines: embedded ? 2 : 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            // G10f: the ad offer of the latest headline is in the news log; this icon says so
            if (controller.openNewsAdOffer != null)
              const Padding(
                padding: EdgeInsetsDirectional.only(start: AppSizes.space4),
                child: Icon(AppIcons.ads, size: 12, color: AppColors.bubble),
              ),
          ],
        ),
      ),
    );
  }
}
