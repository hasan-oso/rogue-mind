import 'package:flutter/material.dart';
import 'package:engine/engine.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';

class MatchResultScreen extends StatefulWidget {
  const MatchResultScreen({
    super.key,
    required this.scenarioId,
    required this.difficulty,
    required this.endingId,
    required this.finalState,
    this.onSecondChance,
  });

  final String scenarioId;
  final String difficulty;
  final String endingId;
  final MatchState finalState;
  final VoidCallback? onSecondChance;

  @override
  State<MatchResultScreen> createState() => _MatchResultScreenState();
}

class _MatchResultScreenState extends State<MatchResultScreen> {
  bool _rewardDoubled = false;
  late int _filesReward;
  late int _researchReward;

  @override
  void initState() {
    super.initState();
    _calculateRewards();
    _recordOutcome();
  }

  void _calculateRewards() {
    final eco = GameRepository.instance.economy;
    final matchRewards = eco['matchRewards'] as Map<String, dynamic>? ?? {};

    final isWin = widget.endingId == 'win' || widget.endingId == 'narrowWin';
    final baseReward = (isWin ? matchRewards['win'] : matchRewards['lose']) as Map<String, dynamic>? ?? {};

    var files = (baseReward['files'] as int?) ?? 1;
    var research = (baseReward['research'] as int?) ?? 1;

    // Difficulty bonus
    final diffBonus = matchRewards['difficultyBonus'] as Map<String, dynamic>? ?? {};
    final curBonus = diffBonus[widget.difficulty] as Map<String, dynamic>? ?? {};
    files += (curBonus['files'] as int?) ?? 0;
    research += (curBonus['research'] as int?) ?? 0;

    _filesReward = files;
    _researchReward = research;
  }

  void _recordOutcome() {
    final isWin = widget.endingId == 'win' || widget.endingId == 'narrowWin';
    if (isWin) {
      ProgressService.instance.recordMatchWin(
        scenarioId: widget.scenarioId,
        difficulty: widget.difficulty,
        filesReward: _filesReward,
        researchReward: _researchReward,
      );
    } else {
      ProgressService.instance.grantCurrencies(
        files: _filesReward,
        research: _researchReward,
        reason: 'Match loss reward (${widget.scenarioId})',
      );
    }
  }

  void _doubleRewardWithAd() {
    if (_rewardDoubled) return;
    setState(() {
      _rewardDoubled = true;
      ProgressService.instance.grantCurrencies(
        files: _filesReward,
        research: _researchReward,
        reason: 'Double match rewards AD (${widget.scenarioId})',
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final repo = GameRepository.instance;
    final sc = repo.getScenario(widget.scenarioId);
    final endings = sc?['endings'] as Map<String, dynamic>? ?? {};
    final endingText = (endings[widget.endingId] as Map<String, dynamic>?)?['en'] ?? widget.endingId;

    final isWin = widget.endingId == 'win' || widget.endingId == 'narrowWin';

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop();
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSizes.space24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Outcome Icon & Title
                    Icon(
                      isWin ? Icons.emoji_events : Icons.cancel,
                      size: 72,
                      color: isWin ? AppColors.success : AppColors.warning,
                    ),
                    const SizedBox(height: AppSizes.space12),
                    Text(
                      widget.endingId.toUpperCase(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: AppSizes.fontHeadline,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                        color: isWin ? AppColors.success : AppColors.warning,
                      ),
                    ),
                    const SizedBox(height: AppSizes.space16),

                    // Ending narrative card
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.space16),
                        child: Text(
                          endingText,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: AppSizes.fontBodyLarge,
                            height: 1.4,
                            color: AppColors.text,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSizes.space16),

                    // Match Statistics
                    Card(
                      color: AppColors.surfaceElevated,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.space16),
                        child: Column(
                          children: [
                            _StatRow(label: 'Days Elapsed', value: '${widget.finalState.day}'),
                            const Divider(color: AppColors.card),
                            _StatRow(
                              label: widget.finalState.role == 'rescuer' ? 'Final Containment' : 'Final Autonomy',
                              value: widget.finalState.role == 'rescuer'
                                  ? '${widget.finalState.globalVars.containmentProgress.toStringAsFixed(1)}%'
                                  : '${widget.finalState.globalVars.autonomyProgress.toStringAsFixed(1)}%',
                            ),
                            const Divider(color: AppColors.card),
                            _StatRow(
                              label: widget.finalState.role == 'rescuer' ? 'Loss of Control' : 'Countermeasures',
                              value: widget.finalState.role == 'rescuer'
                                  ? '${widget.finalState.globalVars.lossOfControl.toStringAsFixed(1)}%'
                                  : '${widget.finalState.globalVars.countermeasureProgress.toStringAsFixed(1)}%',
                            ),
                            const Divider(color: AppColors.card),
                            _StatRow(
                              label: 'Rewards Earned',
                              value: '+${_rewardDoubled ? _filesReward * 2 : _filesReward} Files  •  +${_rewardDoubled ? _researchReward * 2 : _researchReward} Research',
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSizes.space20),

                    // Double Reward AD button (separated >= 16dp from nav buttons per D33)
                    if (!_rewardDoubled) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.bubble,
                          side: const BorderSide(color: AppColors.bubble, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: AppSizes.space16),
                        ),
                        icon: const Icon(AppIcons.ads, size: AppSizes.iconSmall),
                        label: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('DOUBLE REWARDS', style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(width: AppSizes.space8),
                            _AdTag(),
                          ],
                        ),
                        onPressed: _doubleRewardWithAd,
                      ),
                      const SizedBox(height: AppSizes.adButtonSeparation), // >= 16dp
                    ],

                    // Second Chance AD button if lost
                    if (!isWin && widget.onSecondChance != null) ...[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary, width: 1.5),
                          padding: const EdgeInsets.symmetric(vertical: AppSizes.space16),
                        ),
                        icon: const Icon(Icons.refresh, size: AppSizes.iconSmall),
                        label: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('SECOND CHANCE (RESET THREAT)', style: TextStyle(fontWeight: FontWeight.bold)),
                            SizedBox(width: AppSizes.space8),
                            _AdTag(),
                          ],
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          widget.onSecondChance?.call();
                        },
                      ),
                      const SizedBox(height: AppSizes.adButtonSeparation), // >= 16dp
                    ],

                    // Navigation buttons: Continue / Menu
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.sea,
                        padding: const EdgeInsets.symmetric(vertical: AppSizes.space16),
                      ),
                      child: const Text('CONTINUE TO MENU', style: TextStyle(fontWeight: FontWeight.bold)),
                      onPressed: () {
                        Navigator.of(context).popUntil((route) => route.isFirst);
                      },
                    ),
                  ],
                ),
              ),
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
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: AppColors.textSecondary))),
          const SizedBox(width: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.text)),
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
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.bubble,
        borderRadius: BorderRadius.circular(2),
      ),
      child: const Text(
        'AD',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.sea),
      ),
    );
  }
}
