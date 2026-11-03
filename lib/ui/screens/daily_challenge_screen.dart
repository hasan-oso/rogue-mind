import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/num_format.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';
import 'match_screen.dart';

class DailyChallengeScreen extends StatelessWidget {
  const DailyChallengeScreen({super.key});

  String _getLocalized(dynamic textObj, String langCode, String fallback) {
    if (textObj is Map) {
      return (textObj[langCode] ?? textObj['en'] ?? fallback) as String;
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final isEven = dayOfYear % 2 == 0;
    // s1 on even days, s2 on odd days (D36 - fixed by owner)
    final scenarioId = isEven ? 's1_first_signal' : 's2_open_weights'; // l10n-ok: scenario ids, not text

    final repo = GameRepository.instance;
    final sc = repo.getScenario(scenarioId);
    final langCode = Localizations.localeOf(context).languageCode;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    final name = _getLocalized(sc?['name'], langCode, scenarioId);
    final tagline = _getLocalized(sc?['tagline'], langCode, '');

    final progress = ProgressService.instance;
    final todayDateStr = '${now.year}-${now.month}-${now.day}';
    final isCompletedToday = progress.dailyLastDate == todayDateStr;
    // Display form only (todayDateStr stays the persisted comparison key); no digit grouping.
    final plainInt = NumberFormat('0', langCode);
    final todayDisplay = '${plainInt.format(now.year)}-${plainInt.format(now.month)}-${plainInt.format(now.day)}';

    return Scaffold(
      appBar: AppBar(
        title: Text(l.dailyTitle),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSizes.space16),
          child: Row(
            children: [
              // Left Pane: Streak Status & Daily Rules (45% width)
              Expanded(
                flex: 4,
                child: Column(
                  children: [
                    // Streak Card
                    Card(
                      color: AppColors.surfaceElevated,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.space16),
                        child: Row(
                          children: [
                            const Icon(AppIcons.calendar, size: 40, color: AppColors.bubble),
                            const SizedBox(width: AppSizes.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l.homeStreak(nf.n(progress.dailyStreak)),
                                    style: const TextStyle(
                                      fontSize: AppSizes.fontTitle,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.bubble,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isCompletedToday ? l.dailyCompletedToday : l.dailyEngageHint,
                                    style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSizes.space12),

                    // Rules Dossier Card
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSizes.space16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l.dailyProtocolTitle,
                                style: const TextStyle(fontSize: AppSizes.fontBody, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                              const SizedBox(height: AppSizes.space8),
                              _RuleBullet(l.dailyRuleFree),
                              const SizedBox(height: 6),
                              _RuleBullet(l.dailyRuleRotation),
                              const SizedBox(height: 6),
                              _RuleBullet(l.dailyRuleVictory),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: AppSizes.space16),

              // Right Pane: Today's Mission & Engage Button (55% width)
              Expanded(
                flex: 5,
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.space20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tag & Date
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                              ),
                              child: Text(
                                isEven ? l.dailyRotationEven : l.dailyRotationOdd,
                                style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              todayDisplay,
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                            ),
                          ],
                        ),

                        const SizedBox(height: AppSizes.space12),

                        Text(
                          name,
                          style: const TextStyle(fontSize: AppSizes.fontHeadline, fontWeight: FontWeight.bold, color: AppColors.text),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tagline,
                          style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.primary, fontStyle: FontStyle.italic),
                        ),

                        const SizedBox(height: AppSizes.space12),

                        // Reward Preview Pill
                        Container(
                          padding: const EdgeInsets.all(AppSizes.space12),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              Row(
                                children: [
                                  const Icon(AppIcons.currencyFiles, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 6),
                                  Text(
                                    l.dailyRewardFiles(nf.signed(isCompletedToday ? 0 : 3)),
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                                  ),
                                ],
                              ),
                              Row(
                                children: [
                                  const Icon(AppIcons.currencyResearch, size: 16, color: AppColors.secondary),
                                  const SizedBox(width: 6),
                                  Text(
                                    l.dailyRewardResearch(nf.signed(isCompletedToday ? 0 : 5)),
                                    style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),

                        const Spacer(),

                        // Launch Button
                        SizedBox(
                          width: double.infinity,
                          height: 50,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.bubble,
                              foregroundColor: AppColors.sea,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                              ),
                            ),
                            icon: const Icon(AppIcons.play, size: AppSizes.iconMedium),
                            label: Text(
                              l.dailyEngageBtn,
                              style: const TextStyle(fontSize: AppSizes.fontBodyLarge, fontWeight: FontWeight.bold),
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => MatchScreen(
                                    scenarioId: scenarioId,
                                    difficulty: 'normal',
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RuleBullet extends StatelessWidget {
  const _RuleBullet(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Icon(Icons.circle, size: 6, color: AppColors.primary),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 11, color: AppColors.textSecondary, height: 1.4),
          ),
        ),
      ],
    );
  }
}
