import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../ads/banner_slot.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../core/points_scale.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../../services/progress_service.dart';
import '../map/world_geometry.dart';
import '../share/share_card.dart';
import 'result_headline.dart';
import '../widgets/ad_reason.dart';
import '../widgets/energy_bar.dart';

class MatchResultScreen extends StatefulWidget {
  const MatchResultScreen({
    super.key,
    required this.scenarioId,
    required this.difficulty,
    required this.endingId,
    required this.finalState,
    this.controller,
    this.rewardsAlreadyGranted = false,
    this.learn = false,
    this.totalDays = 240,
    this.aiName = '',
    this.onReplay,
    this.onContinue,
  });

  /// The AI's name, shown on the share card (free play).
  final String aiName;

  /// "Play again with the same settings": the match screen pays the energy and answers true when the new match may start
  /// (the result then closes); null hides the button.
  final bool Function()? onReplay;

  /// The player pressed Continue (the match screen then offers the interstitial of D33 when it is allowed).
  final VoidCallback? onContinue;

  /// A "Learn" match: no research, no unlocks, no ads, no replay with energy.
  final bool learn;

  /// The length of the match in days (a lesson is shorter than 240).
  final int totalDays;

  final String scenarioId;
  final String difficulty;
  final String endingId;
  final MatchState finalState;

  /// The finished match: the ad buttons (double reward, second chance) go through it (AdFlow); null hides them.
  final MatchController? controller;

  /// A second chance ended in another loss: the loss reward was already paid, do not pay it again.
  final bool rewardsAlreadyGranted;

  @override
  State<MatchResultScreen> createState() => _MatchResultScreenState();
}

class _MatchResultScreenState extends State<MatchResultScreen> {
  bool _rewardDoubled = false;
  int _researchReward = 0;
  List<String> unlocked = const [];

  @override
  void initState() {
    super.initState();
    _recordOutcome();
  }

  /// Research of the match (win 3 / loss 1, data/economy.json) and what the result unlocks (G11e).
  void _recordOutcome() {
    if (widget.learn) return; // Learn pays nothing and unlocks nothing
    final matchRewards = GameRepository.instance.economy['matchRewards'] as Map<String, dynamic>;
    final isWin = widget.endingId == 'win' || widget.endingId == 'narrowWin';
    if (widget.rewardsAlreadyGranted) {
      _researchReward = (isWin ? matchRewards['win'] : matchRewards['lose']) as int;
      return;
    }
    final r = ProgressService.instance.recordMatchResult(
      role: widget.finalState.role,
      aiTypeId: widget.finalState.aiTypeId,
      scenarioId: widget.scenarioId,
      difficulty: widget.difficulty,
      won: isWin,
    );
    _researchReward = r.research;
    unlocked = r.unlocked;
  }

  /// The name of something the result unlocked (`role:rescuer`, `type:<id>`, `scenario:<id>`).
  String _unlockName(String key, AppLocalizations l) {
    final lang = Localizations.localeOf(context).languageCode;
    final parts = key.split(':');
    String t(dynamic m) => m is Map ? (m[lang] ?? m['en'] ?? '').toString() : '';
    final repo = GameRepository.instance;
    switch (parts.first) {
      case 'type':
        return t(repo.aiTypes.firstWhere((x) => x['id'] == parts[1], orElse: () => const {})['name']);
      case 'scenario':
        return t(repo.getScenario(parts[1])?['name']);
      default:
        return l.setupRoleRescuer;
    }
  }

  /// The headline: words, icon and reason come from the role and the reason together (G11h).
  ResultHeadline get _headline => resultHeadlineFor(role: widget.finalState.role, endReason: widget.finalState.endReason, endingId: widget.endingId);

  /// The reason of the ending in one sentence (docs/G11_SPEC.md 3.6).
  String? _reasonText(AppLocalizations l) {
    final rescuer = widget.finalState.role == 'rescuer';
    switch (widget.finalState.endReason) {
      case 'containment_achieved':
        return l.resultReasonContainmentAchieved;
      case 'authority_lost':
        return l.resultReasonAuthorityLost;
      case 'world_held':
        return rescuer ? l.resultReasonWorldHeldRescuer : l.resultReasonWorldHeldRogue;
      case 'loss_of_control':
        return l.resultReasonLossOfControl;
      case 'time_expired':
        return l.resultReasonTimeExpired;
      case 'autonomy_achieved':
        return l.resultReasonAutonomyAchieved;
      case 'countermeasures_completed':
        return l.resultReasonCountermeasuresCompleted;
    }
    return null;
  }

  /// Countries at the end: for the AI the countries it entered; for the rescuer the ones it entered and then cleared.
  int get _regionsValue {
    final st = widget.finalState;
    final t = (((GameRepository.instance.actionsRaw['rules'] as Map?)?['breachPresence']) as num?)?.toDouble() ?? 5.0;
    if (st.role == 'rescuer') {
      return st.regions.values.where((r) => st.breachedRegionIds.contains(r.id) && r.aiPresence < t).length;
    }
    return st.breachedRegionIds.length;
  }

  bool _sharing = false;

  Future<void> _share() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final st = widget.finalState;
    final isWin = widget.endingId == 'win' || widget.endingId == 'narrowWin';
    final rescuer = st.role == 'rescuer';
    final data = ShareCardData(
      appName: l.appName,
      aiName: widget.aiName.isEmpty ? l.aiTitle : widget.aiName,
      outcome: _headline.title(l),
      reason: _reasonText(l) ?? '',
      stats: [
        (l.resultDaysElapsed, l.resultDayOf(nf.n(st.day), nf.n(widget.totalDays))),
        (rescuer ? l.resultRegionsContained : l.resultRegionsReached, nf.n(_regionsValue)),
        (l.resultPoints, nf.n(st.globalVars.points * PointsScale.of(st.role))),
      ],
      win: isWin,
      rtl: Directionality.of(context) == TextDirection.rtl,
      presence: {for (final r in st.regions.values) r.id: r.aiPresence},
      breached: st.breachedRegionIds,
    );
    final geo = WorldGeometry.fromJson(GameRepository.instance.regionsRaw);
    await shareResultCard(data, geo);
    if (mounted) setState(() => _sharing = false);
  }

  /// Double reward: paid only after the ad was watched to the end (AdFlow), once per match.
  Future<void> _doubleRewardWithAd() async {
    final c = widget.controller;
    if (_rewardDoubled || c == null) return;
    final outcome = await c.watchAdFor('double_reward');
    if (!mounted || outcome != AdWatchOutcome.granted) return;
    setState(() {
      _rewardDoubled = true;
      ProgressService.instance.grantResearch(_researchReward, reason: 'Double match reward AD (${widget.scenarioId})'); // l10n-ok: log text
    });
  }

  /// Second chance: the match resumes only after the ad was watched to the end; the result route closes with `true`.
  Future<void> _secondChanceWithAd() async {
    final c = widget.controller;
    if (c == null) return;
    final outcome = await c.watchAdFor('second_chance');
    if (!mounted || outcome != AdWatchOutcome.granted) return;
    Navigator.of(context).pop(true);
  }

  /// "Play again with the same settings": costs one energy like any match; with none the button is off and the energy bar
  /// (with its refill by ad) takes its place.
  /// G13: the type card's "no second chance" line, from data/ai_types.json (rule.note).
  String _typeNote(MatchController c, String lang) {
    final note = (c.aiTypeData?['rule'] as Map?)?['note'];
    return note is Map ? (note[lang] ?? note['en'] ?? '').toString() : ''; // l10n-ok: data text
  }

  Widget _replayRow(AppLocalizations l10n) {
    return ListenableBuilder(
      listenable: ProgressService.instance,
      builder: (context, _) {
        final can = ProgressService.instance.energy.canStart(DateTime.now());
        final replay = widget.onReplay;
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSizes.space8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                if (replay != null) ...[
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('result_replay'),
                      icon: const Icon(Icons.replay, size: AppSizes.iconSmall),
                      label: Text(l10n.resultReplay, maxLines: 2, textAlign: TextAlign.center),
                      onPressed: can
                          ? () {
                              if (replay()) Navigator.of(context).pop(false);
                            }
                          : null,
                    ),
                  ),
                  const SizedBox(width: AppSizes.space8),
                ],
                Expanded(
                  child: OutlinedButton.icon(
                    key: const Key('result_share'),
                    icon: const Icon(Icons.share, size: AppSizes.iconSmall),
                    label: Text(l10n.resultShare, maxLines: 2, textAlign: TextAlign.center),
                    onPressed: _sharing ? null : _share,
                  ),
                ),
              ]),
              if (replay != null && !can)
                Padding(
                  padding: const EdgeInsets.only(top: AppSizes.space4),
                  child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Flexible(child: Text(l10n.setupEnergyNeeded, key: const Key('result_no_energy'), style: const TextStyle(color: AppColors.warning, fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold))),
                    const SizedBox(width: AppSizes.space8),
                    const EnergyBar(compact: true),
                  ]),
                ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = GameRepository.instance;
    final sc = repo.getScenario(widget.scenarioId);
    final endings = sc?['endings'] as Map<String, dynamic>? ?? {};
    final langCode = Localizations.localeOf(context).languageCode;
    final l10n = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    String endingText = widget.endingId;
    if (endings[widget.endingId] is Map) {
      final textMap = endings[widget.endingId] as Map<String, dynamic>;
      endingText = textMap[langCode] ?? textMap['en'] ?? widget.endingId;
    }

    final isWin = widget.endingId == 'win' || widget.endingId == 'narrowWin';
    final headline = _headline;
    final outcomeTitle = headline.title(l10n);
    final shownResearch = _rewardDoubled ? _researchReward * 2 : _researchReward;
    final isRescuer = widget.finalState.role == 'rescuer';
    final finalPct = isRescuer
        ? widget.finalState.globalVars.containmentProgress
        : widget.finalState.globalVars.autonomyProgress;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(false);
      },
      child: Scaffold(
        bottomNavigationBar: SafeArea(top: false, child: BannerSlot(hidden: widget.learn)), // G11i: the banner strip (a lesson shows no ad)
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSizes.space16),
            child: Row(
              children: [
                // Left Pane: Outcome Emblem & Lore (45% width)
                Expanded(
                  flex: 4,
                  child: Card(
                    color: AppColors.surface,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.space16),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            headline.icon,
                            key: const Key('result_icon'),
                            size: 56,
                            color: isWin ? AppColors.success : AppColors.warning,
                          ),
                          const SizedBox(height: AppSizes.space8),
                          Text(
                            outcomeTitle,
                            key: const Key('result_title'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: AppSizes.fontTitle,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                              color: isWin ? AppColors.success : AppColors.warning,
                            ),
                          ),
                          const SizedBox(height: AppSizes.space12),
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(AppSizes.space12),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: SingleChildScrollView(
                                child: Text(
                                  endingText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: AppSizes.fontBody,
                                    height: 1.4,
                                    color: AppColors.text,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (_reasonText(l10n) != null) ...[
                            const SizedBox(height: AppSizes.space8),
                            Text(
                              '${l10n.resultReasonTitle}: ${_reasonText(l10n)}', // l10n-ok: label and sentence
                              key: const Key('result_reason'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: AppSizes.fontBodySmall, height: 1.35, color: AppColors.textSecondary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: AppSizes.space16),

                // Right Pane: Match Stats, Ad Double & Navigation (55% width)
                Expanded(
                  flex: 5,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Statistics Card
                        Card(
                          color: AppColors.surfaceElevated,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSizes.space16),
                            child: Column(
                              children: [
                                _StatRow(
                                  label: l10n.resultDaysElapsed,
                                  value: l10n.resultDayOf(nf.n(widget.finalState.day), nf.n(widget.totalDays)),
                                ),
                                const Divider(color: AppColors.card),
                                _StatRow(
                                  label: isRescuer ? l10n.resultFinalContainment : l10n.resultFinalAutonomy,
                                  value: '${nf.d1(finalPct)}%',
                                ),
                                const Divider(color: AppColors.card),
                                _StatRow(
                                  key: const Key('result_regions'),
                                  label: isRescuer ? l10n.resultRegionsContained : l10n.resultRegionsReached,
                                  value: nf.n(_regionsValue),
                                ),
                                const Divider(color: AppColors.card),
                                _StatRow(
                                  key: const Key('result_points'),
                                  label: l10n.resultPoints,
                                  value: nf.n(widget.finalState.globalVars.points * PointsScale.of(widget.finalState.role)),
                                ),
                                if (!widget.learn) ...[
                                  const Divider(color: AppColors.card),
                                  _StatRow(
                                    label: l10n.resultRewardsEarned,
                                    value: l10n.resultResearchValue(nf.signed(shownResearch)),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        // G18: one line that explains a number that can look contradictory (100% with one country)
                        Padding(
                          padding: const EdgeInsets.only(top: AppSizes.space4),
                          child: Text(
                            isRescuer ? l10n.resultNoteContainment : l10n.resultNoteAutonomy,
                            key: const Key('result_note'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted, height: 1.3),
                          ),
                        ),

                        const SizedBox(height: AppSizes.space12),

                        for (final key in unlocked)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSizes.space4),
                            child: Text(l10n.resultUnlocked(_unlockName(key, l10n)), key: Key('result_unlocked_$key'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success)),
                          ),

                        // Double Reward AD button (separated >= 16dp from nav buttons per D33)
                        if (!widget.learn && !_rewardDoubled && widget.controller != null) ...[
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.bubble,
                              side: const BorderSide(color: AppColors.bubble, width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(AppIcons.ads, size: AppSizes.iconSmall),
                            label: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(child: Text(
                                  '${l10n.resultDoubleBtn} (${l10n.adsDoubleFromTo(nf.n(_researchReward), nf.n(_researchReward * 2))})', // l10n-ok: label and its exact grant
                                  key: const Key('result_double_label'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                )),
                                const SizedBox(width: AppSizes.space8),
                                const _AdTag(),
                              ],
                            ),
                            onPressed: (widget.controller!.adBusy || widget.controller!.adBlock('double_reward') != null)
                                ? null
                                : _doubleRewardWithAd,
                          ),
                          // G14: a refused button says why at once
                          Center(child: AdReasonNote(controller: widget.controller!, hookId: 'double_reward', maxWidth: 320)),
                          const SizedBox(height: AppSizes.adButtonSeparation), // >= 16dp
                        ],

                        // Second Chance AD button if lost
                        if (!widget.learn && !isWin && widget.controller != null && widget.controller!.noSecondChance) ...[
                          // G13: the type has no second chance: the card's line says why, no ad is offered
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSizes.space8),
                            child: Text(
                              _typeNote(widget.controller!, Localizations.localeOf(context).languageCode),
                              key: const Key('result_no_second_chance'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: AppColors.textSecondary, height: 1.4),
                            ),
                          ),
                        ],
                        if (!widget.learn && !isWin && widget.controller != null && !widget.controller!.noSecondChance) ...[
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary, width: 1.5),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.refresh, size: AppSizes.iconSmall),
                            label: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    l10n.resultSecondChanceBtn,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: AppSizes.space8),
                                const _AdTag(),
                              ],
                            ),
                            onPressed: (widget.controller!.adBusy || widget.controller!.adBlock('second_chance') != null)
                                ? null
                                : _secondChanceWithAd,
                          ),
                          Center(child: AdReasonNote(controller: widget.controller!, hookId: 'second_chance', maxWidth: 320)),
                          const SizedBox(height: AppSizes.adButtonSeparation),
                        ],

                        if (!widget.learn) _replayRow(l10n),

                        // Primary Navigation: Return to Menu
                        ElevatedButton.icon(
                          key: const Key('result_continue'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.sea,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                            ),
                          ),
                          icon: const Icon(Icons.home, size: AppSizes.iconSmall),
                          label: Text(
                            l10n.resultContinueBtn,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge),
                          ),
                          onPressed: () {
                            widget.onContinue?.call();
                            Navigator.of(context).pop(false);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow({super.key, required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            value,
            style: const TextStyle(
              fontSize: AppSizes.fontBody,
              fontWeight: FontWeight.bold,
              color: AppColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdTag extends StatelessWidget {
  const _AdTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.bubble.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        border: Border.all(color: AppColors.bubble, width: 1.0),
      ),
      child: Text(
        AppLocalizations.of(context).resultAdTag,
        style: const TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: AppColors.bubble,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
