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
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    String endingText = widget.endingId;
    if (endings[widget.endingId] is Map) {
      final textMap = endings[widget.endingId] as Map<String, dynamic>;
      endingText = textMap[langCode] ?? textMap['en'] ?? widget.endingId;
    }

    final isWin = widget.endingId == 'win' || widget.endingId == 'narrowWin';
    final outcomeTitle = isArabic
        ? (isWin ? 'اكتملت مهمة الاحتواء' : 'فشل بروتوكول الأمان')
        : (isTurkish
            ? (isWin ? 'GÖREV BAŞARILI' : 'GÜVENLİK İHLALİ')
            : widget.endingId.toUpperCase());

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop();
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
                                  label: isArabic ? 'الأيام المنقضية' : (isTurkish ? 'Geçen Gün' : 'Days Elapsed'),
                                  value: '${widget.finalState.day}/240',
                                ),
                                const Divider(color: AppColors.card),
                                _StatRow(
                                  label: widget.finalState.role == 'rescuer'
                                      ? (isArabic ? 'نسبة الاحتواء النهائي' : (isTurkish ? 'Nihai Gözetim' : 'Final Containment'))
                                      : (isArabic ? 'استقلال الذكاء المارق' : (isTurkish ? 'Nihai Özerklik' : 'Final Autonomy')),
                                  value: widget.finalState.role == 'rescuer'
                                      ? '${widget.finalState.globalVars.containmentProgress.toStringAsFixed(1)}%'
                                      : '${widget.finalState.globalVars.autonomyProgress.toStringAsFixed(1)}%',
                                ),
                                const Divider(color: AppColors.card),
                                _StatRow(
                                  label: isArabic ? 'الغنائم والمكافآت' : (isTurkish ? 'Kazanılan Ödüller' : 'Rewards Earned'),
                                  value: '+${_rewardDoubled ? _filesReward * 2 : _filesReward} Files  •  +${_rewardDoubled ? _researchReward * 2 : _researchReward} Res',
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: AppSizes.space12),

                        // Double Reward AD button (separated >= 16dp from nav buttons per D33)
                        if (!_rewardDoubled) ...[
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
                                  isArabic ? 'ضاعف الجائزة' : (isTurkish ? 'ÖDÜLLERİ İKİYE KATLA' : 'DOUBLE REWARDS'),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: AppSizes.space8),
                                const _AdTag(),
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
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            icon: const Icon(Icons.refresh, size: AppSizes.iconSmall),
                            label: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  isArabic ? 'فرصة ثانية' : (isTurkish ? 'İKİNCİ ŞANS' : 'SECOND CHANCE'),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(width: AppSizes.space8),
                                const _AdTag(),
                              ],
                            ),
                            onPressed: () {
                              Navigator.of(context).pop();
                              widget.onSecondChance!();
                            },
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
                            isArabic ? 'العودة للقاعدة الرئيسية' : (isTurkish ? 'ÜSSE DÖN' : 'CONTINUE TO MENU'),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge),
                          ),
                          onPressed: () {
                            Navigator.of(context).pop();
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
      child: const Text(
        'AD',
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w900,
          color: AppColors.bubble,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
