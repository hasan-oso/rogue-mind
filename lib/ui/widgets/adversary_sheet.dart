import 'package:flutter/material.dart';
import 'action_tile.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';
import 'effect_summary.dart';
import '../../core/plurals.dart';

/// A13 item 7: the adversary's progress, the reasons behind it, and the optional ad spots.
class AdversarySheet extends StatelessWidget {
  const AdversarySheet({
    super.key,
    required this.controller,
    this.onWatchAd,
    this.adEnabled = true,
  });

  final MatchController controller;

  /// Optional rewarded "delay the adversary" ad. Null: no ad area is shown.
  final VoidCallback? onWatchAd;

  /// False while a pacing rule blocks the ad (the button stays visible but disabled).
  final bool adEnabled;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final rescuer = controller.isRescuer;
    final title = rescuer ? l10n.adversaryTitleRescuer : l10n.adversaryTitleRogue;

    return Material(
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              color: AppColors.surface,
              padding: const EdgeInsetsDirectional.only(
                start: AppSizes.space16,
                end: AppSizes.space8,
                top: AppSizes.space4,
                bottom: AppSizes.space4,
              ),
              child: Row(
                children: [
                  const Icon(Icons.shield_outlined, color: AppColors.warning, size: AppSizes.iconSmall),
                  const SizedBox(width: AppSizes.space8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppSizes.fontBodyLarge,
                        color: AppColors.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSizes.adButtonSeparation),
                  IconButton(
                    key: const Key('adversary_close'),
                    tooltip: l10n.commonCloseBtn,
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.space16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(flex: 4, child: _ProgressCard(controller: controller, onWatchAd: onWatchAd, adEnabled: adEnabled)),
                    const SizedBox(width: AppSizes.space12),
                    Expanded(flex: 4, child: _ReasonsCard(controller: controller)),
                    const SizedBox(width: AppSizes.space12),
                    Expanded(flex: 6, child: _StrategicCard(controller: controller)),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Strategic (global) actions of this role (D75): chip embargo / international deal / kill switch for the rescuer;
/// buy compute time / earn trust / sabotage ... for the AI.
class _StrategicCard extends StatelessWidget {
  const _StrategicCard({required this.controller});

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final options = controller.strategicActions;
    return Container(
      key: const Key('strategic_actions'),
      padding: const EdgeInsets.all(AppSizes.space12),
      decoration: _cardDecoration(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.adversaryStrategicTitle,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: AppSizes.fontBodySmall,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSizes.space8),
            if (options.isEmpty)
              Text(
                l10n.adversaryStrategicNone,
                style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
              ),
            for (final o in options) ActionTile(option: o, pointsScale: controller.pointsScale, onTap: () => controller.performOption(o)),
          ],
        ),
      ),
    );
  }
}

BoxDecoration _cardDecoration() => BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      border: Border.all(color: AppColors.cardBorder),
    );

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.controller, required this.onWatchAd, required this.adEnabled});

  final MatchController controller;
  final VoidCallback? onWatchAd;
  final bool adEnabled;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final rescuer = controller.isRescuer;
    final undetected = controller.adversaryUndetected;
    final pct = (undetected ? controller.attention : controller.opponentProgress).clamp(0.0, 100.0);
    final limit = controller.opponentLimit.clamp(0.0, 100.0);
    final danger = pct >= limit * 0.85;
    final color = danger ? AppColors.warning : AppColors.presence;

    return Container(
      padding: const EdgeInsets.all(AppSizes.space16),
      decoration: _cardDecoration(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              undetected ? l10n.topbarUndetected : (rescuer ? l10n.adversaryProgressRescuer : l10n.adversaryProgressRogue),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: AppSizes.fontBodySmall,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSizes.space4),
            Text(
              '${nf.d1(pct)}%',
              key: const Key('adversary_pct'),
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontDisplay, color: color),
            ),
            const SizedBox(height: AppSizes.space8),
            _ThresholdBar(value: pct / 100.0, limit: limit / 100.0, color: color),
            const SizedBox(height: AppSizes.space8),
            Text(
              l10n.adversaryLimitLabel(nf.n(limit)),
              style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
            ),
            if (onWatchAd != null) ...[
              const SizedBox(height: AppSizes.adButtonSeparation),
              Text(
                l10n.adversaryAdsTitle,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: AppSizes.fontCaption,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: AppSizes.space4),
              Text(
                l10n.adversaryAdsHint,
                style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSizes.space8),
              _DelayAdButton(onPressed: adEnabled ? onWatchAd : null),
            ],
          ],
        ),
      ),
    );
  }
}

/// A progress bar filling from the start side, with a tick at the loss threshold.
class _ThresholdBar extends StatelessWidget {
  const _ThresholdBar({required this.value, required this.limit, required this.color});

  final double value; // 0..1
  final double limit; // 0..1
  final Color color;

  @override
  Widget build(BuildContext context) {
    const barHeight = 14.0;
    return SizedBox(
      height: barHeight + AppSizes.space8,
      child: LayoutBuilder(
        builder: (context, box) {
          final tickX = (box.maxWidth * limit.clamp(0.0, 1.0)) - 1;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              PositionedDirectional(
                start: 0,
                end: 0,
                top: AppSizes.space4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppSizes.space4),
                  child: LinearProgressIndicator(
                    key: const Key('adversary_bar'),
                    value: value.clamp(0.0, 1.0),
                    minHeight: barHeight,
                    backgroundColor: AppColors.surfaceElevated,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                  ),
                ),
              ),
              PositionedDirectional(
                start: tickX.clamp(0.0, box.maxWidth),
                top: 0,
                child: Container(
                  key: const Key('adversary_limit_tick'),
                  width: 2,
                  height: barHeight + AppSizes.space8,
                  color: AppColors.text,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DelayAdButton extends StatelessWidget {
  const _DelayAdButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: OutlinedButton(
        key: const Key('adversary_delay_ad'),
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSizes.minTouch),
          foregroundColor: AppColors.bubble,
          side: const BorderSide(color: AppColors.bubble),
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space4, vertical: AppSizes.space2),
              decoration: BoxDecoration(
                color: AppColors.bubble,
                borderRadius: BorderRadius.circular(AppSizes.space4),
              ),
              child: Text(
                l10n.resultAdTag,
                style: const TextStyle(
                  fontSize: AppSizes.fontCaption,
                  fontWeight: FontWeight.bold,
                  color: AppColors.sea,
                ),
              ),
            ),
            const SizedBox(width: AppSizes.space8),
            Flexible(
              child: Text(
                l10n.adversaryDelayBtn,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: AppSizes.fontBodySmall, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReasonsCard extends StatelessWidget {
  const _ReasonsCard({required this.controller});

  final MatchController controller;

  /// Change of the adversary's progress over the last 10 days: (delta, days spanned), or null.
  (double, int)? _trend() {
    final h = controller.progressHistory;
    if (h.length < 2) return null;
    final last = h.last;
    ProgressPoint? first;
    for (final p in h) {
      if (p.day >= last.day - 10) {
        first = p;
        break;
      }
    }
    if (first == null || last.day - first.day <= 0) return null;
    return (last.opponent - first.opponent, last.day - first.day);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final rescuer = controller.isRescuer;
    final drivers = controller.opponentDrivers;
    final trend = _trend();

    String trendText = l10n.adversaryTrendNone;
    var trendColor = AppColors.textSecondary;
    if (trend != null) {
      final delta = trend.$1;
      final sign = delta < 0 ? '−' : '+';
      trendText = l10n.adversaryTrendText('$sign${nf.d1(delta.abs())}', Plurals.days(l10n, trend.$2));
      trendColor = delta > 0 ? AppColors.warning : AppColors.success;
    }

    return Container(
      padding: const EdgeInsets.all(AppSizes.space16),
      decoration: _cardDecoration(),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.adversaryReasonsTitle,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: AppSizes.fontBodySmall,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSizes.space8),
            for (final d in drivers) ...[
              _DriverRow(label: effectVarLabel(l10n, d.statKey, regional: false), value: d.value),
              const SizedBox(height: AppSizes.space8),
            ],
            Text(
              rescuer ? l10n.adversaryReasonsRescuer : l10n.adversaryReasonsRogue,
              style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.text, height: 1.4),
            ),
            const SizedBox(height: AppSizes.space12),
            Row(
              children: [
                Text(
                  l10n.adversaryTrendTitle,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: AppSizes.fontCaption,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(width: AppSizes.space8),
                Flexible(
                  child: Text(
                    trendText,
                    key: const Key('adversary_trend'),
                    style: TextStyle(
                      fontSize: AppSizes.fontBodySmall,
                      fontWeight: FontWeight.bold,
                      color: trendColor,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DriverRow extends StatelessWidget {
  const _DriverRow({required this.label, required this.value});

  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final nf = NumFmt.of(context);
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.text),
          ),
        ),
        const SizedBox(width: AppSizes.space8),
        Expanded(
          flex: 5,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSizes.space2),
            child: LinearProgressIndicator(
              value: (value / 100.0).clamp(0.0, 1.0),
              minHeight: AppSizes.space8,
              backgroundColor: AppColors.surfaceElevated,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.presence),
            ),
          ),
        ),
        const SizedBox(width: AppSizes.space8),
        SizedBox(
          width: 44,
          child: Text(
            nf.pct(value),
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: AppSizes.fontCaption,
              fontWeight: FontWeight.bold,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ],
    );
  }
}
