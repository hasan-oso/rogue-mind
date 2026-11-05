import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../../services/progress_service.dart';

class MatchResultScreen extends StatefulWidget {
  const MatchResultScreen({
    super.key,
    required this.scenarioId,
    required this.difficulty,
    required this.endingId,
    required this.finalState,
    this.controller,
    this.rewardsAlreadyGranted = false,
  });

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
    final outcomeTitle = isWin ? l10n.resultTitleWin : l10n.resultTitleLose;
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
                            isWin ? Icons.emoji_events : Icons.cancel,
                            size: 56,
                            color: isWin ? AppColors.success : AppColors.warning,
                          ),
                          const SizedBox(height: AppSizes.space8),
                          Text(
                            outcomeTitle,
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
                                  value: l10n.resultDayOf(nf.n(widget.finalState.day), nf.n(240)),
                                ),
                                const Divider(color: AppColors.card),
                                _StatRow(
                                  label: isRescuer ? l10n.resultFinalContainment : l10n.resultFinalAutonomy,
                                  value: '${nf.d1(finalPct)}%',
                                ),
                                const Divider(color: AppColors.card),
                                _StatRow(
                                  label: l10n.resultRewardsEarned,
                                  value: l10n.resultResearchValue(nf.signed(shownResearch)),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: AppSizes.space12),

                        for (final key in unlocked)
                          Padding(
                            padding: const EdgeInsets.only(bottom: AppSizes.space4),
                            child: Text(l10n.resultUnlocked(_unlockName(key, l10n)), key: Key('result_unlocked_$key'), textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success)),
                          ),

                        // Double Reward AD button (separated >= 16dp from nav buttons per D33)
                        if (!_rewardDoubled && widget.controller != null) ...[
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
                                Text(
                                  l10n.resultDoubleBtn,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: AppSizes.space8),
                                const _AdTag(),
                              ],
                            ),
                            onPressed: (widget.controller!.adBusy || widget.controller!.adBlock('double_reward') != null)
                                ? null
                                : _doubleRewardWithAd,
                          ),
                          const SizedBox(height: AppSizes.adButtonSeparation), // >= 16dp
                        ],

                        // Second Chance AD button if lost
                        if (!isWin && widget.controller != null) ...[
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
                                Text(
                                  l10n.resultSecondChanceBtn,
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: AppSizes.space8),
                                const _AdTag(),
                              ],
                            ),
                            onPressed: (widget.controller!.adBusy || widget.controller!.adBlock('second_chance') != null)
                                ? null
                                : _secondChanceWithAd,
                          ),
                          const SizedBox(height: AppSizes.adButtonSeparation),
                        ],

                        // Primary Navigation: Return to Menu
                        ElevatedButton.icon(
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
  const _StatRow({required this.label, required this.value});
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
