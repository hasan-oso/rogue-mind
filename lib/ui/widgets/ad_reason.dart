import 'dart:async';

import 'package:flutter/material.dart';
import '../../ads/match_ad_gate.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';

/// G14: the short text of why an ad button is refused ("in 38 s", "Daily limit reached", "No ad available now"): shown at once
/// beside the button instead of silence. Null when the button works.
String? adReasonText(AppLocalizations l, MatchController c, String hookId) {
  final info = c.adBlockInfo(hookId);
  if (info == null) return null;
  return adReasonOf(l, info);
}

/// The text of one refusal (see [adReasonText]); the numbers are Latin digits in the three languages.
String adReasonOf(AppLocalizations l, AdBlockInfo info) {
  final nf = NumFmt.latin();
  return switch (info.block) {
    MatchAdBlock.hookCooldown || MatchAdBlock.globalCooldown => l.adReasonWait(nf.n(info.seconds < 1 ? 1 : info.seconds)),
    MatchAdBlock.dayCap => l.adReasonDayCap,
    MatchAdBlock.matchCap => l.adReasonMatchCap,
    MatchAdBlock.hookCap => l.adReasonHookCap,
    MatchAdBlock.onceOnly => l.adReasonOnce,
    MatchAdBlock.tooEarly => l.adReasonTooEarly(nf.n(info.minDay)),
    MatchAdBlock.busy => info.adLoading ? l.adReasonNoAd : l.adReasonBusy,
    MatchAdBlock.adUnavailable => l.adReasonNoAd,
    MatchAdBlock.disabled => l.adReasonOff,
  };
}

/// The reason of [hookId] beside its button, live: the seconds count down every second and the text goes when the button opens.
class AdReasonNote extends StatefulWidget {
  const AdReasonNote({super.key, required this.controller, required this.hookId, this.maxWidth = 150, this.style});

  final MatchController controller;
  final String hookId;
  final double maxWidth;
  final TextStyle? style;

  @override
  State<AdReasonNote> createState() => _AdReasonNoteState();
}

class _AdReasonNoteState extends State<AdReasonNote> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_changed);
  }

  @override
  void dispose() {
    _tick?.cancel();
    widget.controller.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (c.learn) return const SizedBox.shrink();
    final info = c.adBlockInfo(widget.hookId);
    // a countdown ticks every second; any other reason waits for a change of the match
    final counting = info != null && info.seconds > 0 && (info.block == MatchAdBlock.hookCooldown || info.block == MatchAdBlock.globalCooldown);
    if (counting && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 1), (_) => _changed());
    } else if (!counting) {
      _tick?.cancel();
      _tick = null;
    }
    if (info == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: Text(
        adReasonOf(l, info),
        key: Key('ad_reason_${widget.hookId}'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: widget.style ?? const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
      ),
    );
  }
}
