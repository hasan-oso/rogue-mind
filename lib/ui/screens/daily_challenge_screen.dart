import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';
import 'match_screen.dart';

class DailyChallengeScreen extends StatelessWidget {
  const DailyChallengeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final isEven = dayOfYear % 2 == 0;
    // s1 on even days, s2 on odd days (D36)
    final scenarioId = isEven ? 's1_first_signal' : 's2_open_weights';

    final repo = GameRepository.instance;
    final sc = repo.getScenario(scenarioId);
    final name = (sc?['name'] as Map<String, dynamic>?)?['en'] ?? scenarioId;
    final tagline = (sc?['tagline'] as Map<String, dynamic>?)?['en'] ?? '';

    final progress = ProgressService.instance;
    final todayDateStr = '${now.year}-${now.month}-${now.day}';
    final isCompletedToday = progress.dailyLastDate == todayDateStr;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Daily Challenge'),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.all(AppSizes.space24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Streak Badge Card
                  Card(
                    color: AppColors.surfaceElevated,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.space20),
                      child: Row(
                        children: [
                          const Icon(AppIcons.calendar, size: 48, color: AppColors.bubble),
                          const SizedBox(width: AppSizes.space16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${progress.dailyStreak} DAY STREAK',
                                style: const TextStyle(
                                  fontSize: AppSizes.fontTitle,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.bubble,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isCompletedToday ? 'Completed for today!' : 'Play today to extend your streak!',
                                style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSizes.space20),

                  // Today's Mission Card
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.space20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.surface,
                                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                ),
                                child: Text(
                                  isEven ? 'EVEN DAY ROTATION' : 'ODD DAY ROTATION',
                                  style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary),
                                ),
                              ),
                              const Spacer(),
                              const Text('FREE ENTRY', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success)),
                            ],
                          ),
                          const SizedBox(height: AppSizes.space12),
                          Text(
                            name,
                            style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: AppSizes.space4),
                          Text(
                            tagline,
                            style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.textSecondary),
                          ),
                          const SizedBox(height: AppSizes.space16),
                          const Divider(color: AppColors.surface),
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Daily Rewards:', style: TextStyle(color: AppColors.textSecondary)),
                              Text('+1 File  •  +2 Research', style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.text)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const Spacer(),

                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isCompletedToday ? AppColors.surfaceElevated : AppColors.primary,
                      foregroundColor: isCompletedToday ? AppColors.textSecondary : AppColors.sea,
                      padding: const EdgeInsets.symmetric(vertical: AppSizes.space16),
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
                    child: Text(
                      isCompletedToday ? 'PLAY AGAIN (PRACTICE)' : 'START DAILY CHALLENGE',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBodyLarge),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

