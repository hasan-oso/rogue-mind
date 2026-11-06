import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/points_scale.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/svg_icon.dart';
import '../../core/theme.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/menu_ads.dart';
import '../../services/progress_service.dart';

/// The lab (docs/G11_SPEC.md 5.2): 5 slots x 3 options. An option costs research (6, 10, 14 by its order), takes two real
/// hours to research (it runs with the app closed) and can be finished at once by an ad (placement 16). One research at a time.
/// Owned options are what the start sequence lets the player take into a match (one per slot).
class LabScreen extends StatefulWidget {
  const LabScreen({super.key, this.now});

  /// Injectable clock (tests).
  final DateTime Function()? now;

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  Timer? _tick;
  bool _busy = false;

  DateTime get _now => (widget.now ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    ProgressService.instance.collectLabResearch(now: _now);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      ProgressService.instance.collectLabResearch(now: _now); // a finished research is collected by itself
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _finishByAd() async {
    if (_busy) return;
    setState(() => _busy = true);
    final r = await MenuAds.run();
    if (r == MenuAdResult.granted) ProgressService.instance.finishLabResearchByAd();
    if (mounted) setState(() => _busy = false);
  }

  String _t(dynamic m, String lang) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final nf = NumFmt.of(context);
    final repo = GameRepository.instance;
    final p = ProgressService.instance;
    return Scaffold(
      appBar: AppBar(
        title: Text(l.labTitle),
        leading: IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.of(context).maybePop()),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.only(end: AppSizes.space16),
              child: ListenableBuilder(
                listenable: p,
                builder: (context, _) => Row(mainAxisSize: MainAxisSize.min, children: [
                  const SvgIcon('research', size: 18, color: AppColors.secondary),
                  const SizedBox(width: 4),
                  Text(nf.n(p.research), key: const Key('lab_research'), style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary)),
                ]),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: p,
          builder: (context, _) {
            final running = p.labResearchOption;
            return ListView(
              padding: const EdgeInsets.all(AppSizes.space12),
              children: [
                Text(l.labIntro, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.4)),
                const SizedBox(height: AppSizes.space8),
                for (final slot in repo.labSlots)
                  Padding(
                    key: Key('lab_slot_${slot['id']}'),
                    padding: const EdgeInsets.only(bottom: AppSizes.space8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 84,
                          child: Row(children: [
                            SvgIcon(slot['icon'] as String, size: 18, color: AppColors.primary),
                            const SizedBox(width: 4),
                            Expanded(child: Text(_t(slot['name'], lang), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall))),
                          ]),
                        ),
                        for (final o in (slot['options'] as List).cast<Map<String, dynamic>>())
                          Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: _option(context, l, lang, nf, o, running))),
                      ],
                    ),
                  ),
                Center(
                  child: Text(
                    l.progressWins(nf.n(p.totalWins)),
                    style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _option(BuildContext context, AppLocalizations l, String lang, NumFmt nf, Map<String, dynamic> o, String? running) {
    final p = ProgressService.instance;
    final repo = GameRepository.instance;
    final id = o['id'] as String;
    final owned = p.isLabOptionOwned(id);
    final researching = running == id;
    final cost = repo.labOptionCost(o);
    final canAfford = p.research >= cost;
    Widget action;
    if (owned) {
      action = Text(l.labOwned, style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall));
    } else if (researching) {
      action = Column(children: [
        Text(l.labResearching(clockText(p.labResearchLeft(now: _now))), key: Key('lab_timer_$id'), style: const TextStyle(color: AppColors.primary, fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        SizedBox(
          height: 28,
          child: OutlinedButton(
            key: Key('lab_finish_$id'),
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), foregroundColor: AppColors.bubble, side: const BorderSide(color: AppColors.bubble)),
            onPressed: _busy || !MenuAds.available ? null : _finishByAd,
            child: Text(l.labFinishAd, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
          ),
        ),
      ]);
    } else {
      final blocked = running != null ? l.labBusy : (!canAfford ? l.labPoor : null);
      action = SizedBox(
        height: 30,
        child: FilledButton(
          key: Key('lab_start_$id'),
          style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6)),
          onPressed: blocked != null ? null : () => p.startLabResearch(id, cost, now: _now),
          child: Text(blocked ?? l.labStart(nf.n(cost)), style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold)),
        ),
      );
    }
    return Container(
      key: Key('lab_option_$id'),
      padding: const EdgeInsets.all(AppSizes.space8),
      decoration: BoxDecoration(
        color: owned ? AppColors.primary.withValues(alpha: 0.12) : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: owned ? AppColors.primary : (researching ? AppColors.bubble : AppColors.cardBorder)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_t(o['name'], lang), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodySmall)),
          Text(PointsScale.fillLab(_t(o['description'], lang), o, 'rogue_ai'), maxLines: 3, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, height: 1.3)),
          const SizedBox(height: 6),
          Center(child: action),
        ],
      ),
    );
  }
}
