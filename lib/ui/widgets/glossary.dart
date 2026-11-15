import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/match_controller.dart';
import '../../services/progress_service.dart';

/// G18: the in-game glossary. One concept = one name (docs/GLOSSARY.md); touching an indicator, or the "i" of a decision card, shows ONE
/// line: what it is, and whether a higher value is for you or against you in your role. The day clock is held while it is on screen.
class Glossary {
  const Glossary._();

  /// The concept keys, with (higher is good for the AI, higher is good for the rescuer).
  static const Map<String, (bool, bool)> direction = {
    'spread': (true, false),
    'presence': (true, false),
    'attention': (false, false),
    'capability': (true, false),
    'stealth': (true, false),
    'autonomy': (true, false),
    'oversight': (false, true),
    'trust': (true, true),
    'human_containment': (false, true),
    'containment': (false, true),
    'danger': (true, false),
    'authority': (true, true),
    'points': (true, true),
  };

  /// The concept of a variable of the engine (an effect's `var`), or null.
  static String? keyOfVar(String v) => switch (v) {
        'points' => 'points',
        'loss_of_control' => 'danger',
        'public_trust' => 'trust',
        'oversight_global' => 'oversight',
        'ai_capability' => 'capability',
        'ai_stealth' => 'stealth',
        'attention' => 'attention',
        'containment_progress' => 'containment',
        'autonomy_progress' => 'autonomy',
        'countermeasure_progress' => 'human_containment',
        'ai_presence' => 'presence',
        'oversight' => 'oversight',
        'trust' => 'trust',
        _ => null,
      };

  static String what(AppLocalizations l, String key) => switch (key) {
        'spread' => l.glossSpread,
        'presence' => l.glossPresence,
        'attention' => l.glossAttention,
        'capability' => l.glossCapability,
        'stealth' => l.glossStealth,
        'autonomy' => l.glossAutonomy,
        'oversight' => l.glossOversight,
        'trust' => l.glossTrust,
        'human_containment' => l.glossHumanContainment,
        'containment' => l.glossContainment,
        'danger' => l.glossDanger,
        'authority' => l.glossAuthority,
        _ => l.glossPoints,
      };

  /// "Name: what it is. Higher is for / against you."
  static String line(AppLocalizations l, String key, String role) {
    final d = direction[key] ?? (true, true);
    final good = role == 'rescuer' ? d.$2 : d.$1;
    return '${what(l, key)} ${good ? l.glossUpGood : l.glossUpBad}.';
  }

  /// Opens the glossary window for [keys] (one line each) and holds the match clock while it shows.
  static Future<void> show(BuildContext context, MatchController c, List<String> keys) {
    final l = AppLocalizations.of(context);
    c.holdClock(true, who: 'glossary');
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const Key('glossary_dialog'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final k in keys)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.space8),
                  child: Text(line(l, k, c.state.role), key: Key('gloss_$k'), style: const TextStyle(fontSize: AppSizes.fontBody, height: 1.4)),
                ),
            ],
          ),
        ),
        actions: [FilledButton(key: const Key('glossary_ok'), onPressed: () => Navigator.of(ctx).pop(), child: Text(l.glossClose))],
      ),
    ).whenComplete(() => c.holdClock(false, who: 'glossary'));
  }
}

/// G18: the first time an indicator is on screen in a real match (not the lesson) a bubble of one line says what it is; once only,
/// one bubble per opening of the screen, in the order of [keys].
class FirstSeenHint extends StatefulWidget {
  const FirstSeenHint({super.key, required this.keys, required this.role, this.enabled = true});
  final List<String> keys;
  final String role;
  final bool enabled;

  @override
  State<FirstSeenHint> createState() => _FirstSeenHintState();
}

class _FirstSeenHintState extends State<FirstSeenHint> {
  String? _key;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.enabled) return;
    final p = ProgressService.instance;
    for (final k in widget.keys) {
      if (!p.indicatorSeen(k)) {
        _key = k;
        unawaited(p.markIndicatorSeen(k));
        _timer = Timer(const Duration(seconds: 8), () {
          if (mounted) setState(() => _key = null);
        });
        break;
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final k = _key;
    if (k == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    return GestureDetector(
      onTap: () => setState(() => _key = null),
      child: Material(
        key: const Key('first_seen_hint'),
        color: AppColors.surfaceElevated,
        elevation: 6,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 560),
          padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space8),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.bubble.withValues(alpha: 0.7))),
          child: Text(Glossary.line(l, k, widget.role), key: Key('first_seen_$k'), style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.text, height: 1.35)),
        ),
      ),
    );
  }
}
