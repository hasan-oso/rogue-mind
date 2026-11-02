import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/progress_service.dart';
import 'scenario_select_screen.dart';
import 'daily_challenge_screen.dart';
import 'lab_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final progress = ProgressService.instance;

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: progress,
          builder: (context, _) {
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space24, vertical: AppSizes.space16),
                  child: Column(
                    children: [
                      // Top Currencies Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _CurrencyPill(
                            icon: AppIcons.currencyFiles,
                            amount: progress.files,
                            label: 'Files',
                            color: AppColors.primary,
                          ),
                          _CurrencyPill(
                            icon: AppIcons.currencyResearch,
                            amount: progress.research,
                            label: 'Research',
                            color: AppColors.secondary,
                          ),
                          IconButton(
                            icon: const Icon(AppIcons.settings, color: AppColors.textSecondary),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
                              );
                            },
                          ),
                        ],
                      ),

                      const Spacer(),

                      // Game Logo & Subtitle
                      Container(
                        padding: const EdgeInsets.all(AppSizes.space20),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.surfaceElevated,
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 2),
                        ),
                        child: const Icon(
                          AppIcons.roleRescuer,
                          size: 64,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: AppSizes.space16),
                      const Text(
                        'ZERO OVERSIGHT',
                        style: TextStyle(
                          fontSize: AppSizes.fontDisplay,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2.0,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: AppSizes.space8),
                      const Text(
                        'Contain Rogue Intelligence • Global Strategy',
                        style: TextStyle(
                          fontSize: AppSizes.fontBody,
                          color: AppColors.textSecondary,
                        ),
                      ),

                      const Spacer(),

                      // Primary Menu Buttons
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.sea,
                            elevation: 4,
                          ),
                          icon: const Icon(AppIcons.play, size: AppSizes.iconMedium),
                          label: const Text(
                            'PLAY CAMPAIGN',
                            style: TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const ScenarioSelectScreen()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: AppSizes.space12),

                      // Daily Challenge Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.bubble,
                            side: const BorderSide(color: AppColors.bubble, width: 1.5),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                            ),
                          ),
                          icon: const Icon(AppIcons.calendar, size: AppSizes.iconSmall),
                          label: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('DAILY CHALLENGE', style: TextStyle(fontWeight: FontWeight.bold)),
                              if (progress.dailyStreak > 0) ...[
                                const SizedBox(width: AppSizes.space8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: AppColors.bubble.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                  ),
                                  child: Text(
                                    '${progress.dailyStreak} STREAK',
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const DailyChallengeScreen()),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: AppSizes.space12),

                      // Research Lab Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.surfaceElevated,
                            foregroundColor: AppColors.text,
                          ),
                          icon: const Icon(AppIcons.lab, size: AppSizes.iconSmall, color: AppColors.secondary),
                          label: const Text('RESEARCH LAB', style: TextStyle(fontWeight: FontWeight.bold)),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(builder: (_) => const LabScreen()),
                            );
                          },
                        ),
                      ),

                      const SizedBox(height: AppSizes.space24),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CurrencyPill extends StatelessWidget {
  const _CurrencyPill({
    required this.icon,
    required this.amount,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final int amount;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconSmall, color: color),
          const SizedBox(width: AppSizes.space8),
          Text(
            '$amount',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: AppSizes.fontBody,
              color: color,
            ),
          ),
          const SizedBox(width: AppSizes.space4),
          Text(
            label,
            style: const TextStyle(
              fontSize: AppSizes.fontCaption,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

