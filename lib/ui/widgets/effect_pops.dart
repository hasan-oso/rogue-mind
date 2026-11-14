import 'package:flutter/material.dart';

import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';

/// G17: the numbers a decision just changed float up from under the top bar ("+4 Capability", green for good news, red for bad) and
/// fade out; the bars of the screens that show these variables slide to their new value at the same time.
class EffectPopsOverlay extends StatefulWidget {
  const EffectPopsOverlay({super.key, required this.controller});
  final MatchController controller;

  @override
  State<EffectPopsOverlay> createState() => _EffectPopsOverlayState();
}

class _EffectPopsOverlayState extends State<EffectPopsOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: AppSizes.effectPopMs));
  int _seen = 0;

  @override
  void initState() {
    super.initState();
    _seen = widget.controller.popSeq;
    widget.controller.addListener(_changed);
  }

  void _changed() {
    if (widget.controller.popSeq != _seen) {
      _seen = widget.controller.popSeq;
      _anim.forward(from: 0);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_changed);
    _anim.dispose();
    super.dispose();
  }

  String _label(AppLocalizations l, String key) => switch (key) {
        'capability' => l.popCapability,
        'stealth' => l.popStealth,
        'attention' => l.popAttention,
        'autonomy' => l.popAutonomy,
        'countermeasures' => l.popCountermeasures,
        'containment' => l.popContainment,
        'loss' => l.popLoss,
        'trust' => l.popTrust,
        'oversight' => l.popOversight,
        'points' => l.popPoints,
        _ => l.popAuthority,
      };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final t = _anim.value;
          if (_anim.isDismissed || t >= 1) return const SizedBox.shrink();
          final fade = t < 0.7 ? 1.0 : (1 - t) / 0.3;
          return Opacity(
            key: const Key('effect_pops'),
            opacity: fade.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, -34 * Curves.easeOut.transform(t)),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: AppSizes.space8,
                runSpacing: AppSizes.space4,
                children: [
                  for (final p in widget.controller.pops)
                    Container(
                      key: Key('pop_${p.key}'),
                      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space4),
                      decoration: BoxDecoration(
                        color: AppColors.sea.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                        border: Border.all(color: p.good ? AppColors.success : AppColors.warning, width: 1.5),
                      ),
                      child: Text( // l10n-ok: sign, Latin digits, ARB label
                        '${p.delta > 0 ? '+' : '\u2212'}${nf.n(p.delta.abs())} ${_label(l, p.key)}', // l10n-ok: sign, Latin digits, ARB label
                        style: TextStyle(fontSize: AppSizes.fontBody, fontWeight: FontWeight.bold, color: p.good ? AppColors.success : AppColors.warning),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
