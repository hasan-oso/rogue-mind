import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/menu_ads.dart';
import '../../services/progress_service.dart';

/// One thing that can be unlocked (an AI type, the rescuer, a scenario): its name, whether it is open, how it opens, and for
/// a locked one the "unlock with 3 ads" button with its saved progress bar (placement 15). [unlockKey] is
/// `type:<id>`, `role:rescuer` or `scenario:<id>`. [trailing] is shown for an open row (for example a Play button).
class UnlockRow extends StatefulWidget {
  const UnlockRow({
    super.key,
    required this.iconId,
    required this.title,
    required this.subtitle,
    required this.unlockKey,
    required this.unlocked,
    required this.howText,
    this.trailing,
  });

  final String iconId;
  final String title;
  final String subtitle;
  final String unlockKey;
  final bool unlocked;
  final String howText;
  final Widget? trailing;

  @override
  State<UnlockRow> createState() => _UnlockRowState();
}

class _UnlockRowState extends State<UnlockRow> {
  bool _busy = false;

  Future<void> _ad() async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await MenuAds.run();
    if (r == MenuAdResult.granted) ProgressService.instance.addAdUnlock(widget.unlockKey);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = ProgressService.instance;
    final done = p.adUnlockProgress(widget.unlockKey);
    final total = p.adUnlockRequired;
    final open = widget.unlocked;
    return Container(
      padding: const EdgeInsets.all(AppSizes.space8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: open ? AppColors.primary.withValues(alpha: 0.6) : AppColors.cardBorder),
      ),
      child: Row(
        children: [
          SvgIcon(widget.iconId, size: 30, color: open ? AppColors.primary : AppColors.textMuted),
          const SizedBox(width: AppSizes.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.title, style: TextStyle(fontWeight: FontWeight.bold, color: open ? AppColors.text : AppColors.textSecondary)),
                Text(open ? widget.subtitle : widget.howText, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted, height: 1.3)),
                if (!open && done > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Row(children: [
                      Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(key: Key('ads_bar_${widget.unlockKey}'), value: done / total, minHeight: 6, backgroundColor: AppColors.card, valueColor: const AlwaysStoppedAnimation<Color>(AppColors.bubble)))),
                      const SizedBox(width: 8),
                      Text(l.progressAdsProgress('$done', '$total'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.bubble)), // l10n-ok: numbers
                    ]),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSizes.space8),
          if (open)
            widget.trailing ?? Text(l.progressOpen, style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall))
          else
            OutlinedButton(
              key: Key('unlock_ads_${widget.unlockKey}'),
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
              onPressed: _busy || !MenuAds.available ? null : _ad,
              child: Text(l.setupUnlockAds, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall)),
            ),
        ],
      ),
    );
  }
}

/// The compact "unlock with 3 ads" strip (saved progress bar + button, placement 15) used inside the wizard's locked cards.
class AdUnlockStrip extends StatefulWidget {
  const AdUnlockStrip({super.key, required this.unlockKey});
  final String unlockKey;

  @override
  State<AdUnlockStrip> createState() => _AdUnlockStripState();
}

class _AdUnlockStripState extends State<AdUnlockStrip> {
  bool _busy = false;

  Future<void> _ad() async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await MenuAds.run();
    if (r == MenuAdResult.granted) ProgressService.instance.addAdUnlock(widget.unlockKey);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final p = ProgressService.instance;
    final done = p.adUnlockProgress(widget.unlockKey);
    final total = p.adUnlockRequired;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (done > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(children: [
              Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(3), child: LinearProgressIndicator(key: Key('ads_bar_${widget.unlockKey}'), value: done / total, minHeight: 6, backgroundColor: AppColors.card, valueColor: const AlwaysStoppedAnimation<Color>(AppColors.bubble)))),
              const SizedBox(width: 8),
              Text(l.progressAdsProgress('$done', '$total'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.bubble)), // l10n-ok: numbers
            ]),
          ),
        OutlinedButton(
          key: Key('unlock_ads_${widget.unlockKey}'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
          onPressed: _busy || !MenuAds.available ? null : _ad,
          child: Text(l.setupUnlockAds, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontCaption)),
        ),
      ],
    );
  }
}
