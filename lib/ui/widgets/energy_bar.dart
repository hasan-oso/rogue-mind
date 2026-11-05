import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/menu_ads.dart';
import '../../services/progress_service.dart';

/// The energy of the player (docs/G11_SPEC.md 5.3) as a strip: points out of the maximum, the time to the next point or "the
/// first day is free", and the refill-by-ad button (placement 3, at most 3 a day, counted in the 16 daily ads). Used where a
/// match is started (the wizard, the scenario list) and in the menu. [now] is injectable for tests.
class EnergyBar extends StatefulWidget {
  const EnergyBar({super.key, this.compact = false, this.now});
  final bool compact;
  final DateTime Function()? now;

  @override
  State<EnergyBar> createState() => _EnergyBarState();
}

class _EnergyBarState extends State<EnergyBar> {
  Timer? _tick;
  bool _busy = false;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _refill() async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await MenuAds.run();
    if (r == MenuAdResult.granted) ProgressService.instance.refillEnergy(now: _now);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final p = ProgressService.instance;
    return ListenableBuilder(
      listenable: p,
      builder: (context, _) {
        final e = p.energy;
        final now = _now;
        final free = e.isFirstDay(now);
        final n = e.current(now);
        final next = e.untilNext(now);
        final canRefill = e.canRefill(now);
        final limitReached = !free && n < e.max && e.refillsToday(now) >= e.refillAdsPerDay;
        final label = free
            ? l.energyFreeDay
            : (next == null ? l.energyFull : l.energyNext(clockText(next)));
        return Container(
          key: const Key('energy_bar'),
          padding: EdgeInsets.symmetric(horizontal: AppSizes.space8, vertical: widget.compact ? 2 : AppSizes.space8),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppSizes.radiusPill),
            border: Border.all(color: AppColors.bubble.withValues(alpha: 0.5)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SvgIcon('energy', size: 18, color: AppColors.bubble),
              const SizedBox(width: 4),
              Text(free ? '∞' : '${nf.n(n)}/${nf.n(e.max)}', key: const Key('energy_count'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble)), // l10n-ok: numbers
              if (!widget.compact) ...[
                const SizedBox(width: AppSizes.space8),
                Text(label, key: const Key('energy_label'), style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
              ],
              if (!free && n < e.max) ...[
                const SizedBox(width: AppSizes.space8),
                SizedBox(
                  height: 28,
                  child: OutlinedButton(
                    key: const Key('energy_refill'),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8), foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
                    onPressed: canRefill && !_busy && MenuAds.available ? _refill : null,
                    child: Text(limitReached ? l.energyRefillLimit : l.energyRefill, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
