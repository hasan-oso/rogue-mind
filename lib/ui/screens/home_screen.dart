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
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final isTurkish = Localizations.localeOf(context).languageCode == 'tr';

    final title = isArabic
        ? 'انعدام الرقابة'
        : (isTurkish ? 'SIFIR GÖZETİM' : 'ZERO OVERSIGHT');

    final subtitle = isArabic
        ? 'استراتيجية مواجهة الذكاء الاصطناعي • محاكاة عالمية'
        : (isTurkish
            ? 'Taktiksel Yapay Zekâ Stratejisi • Küresel Simülasyon'
            : 'Tactical AI Strategy • Global Containment');

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: progress,
          builder: (context, _) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space24, vertical: AppSizes.space12),
              child: Row(
                children: [
                  // Left Side: Branding, Visual Emblem, Currencies & Quick Language
                  Expanded(
                    flex: 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Bar: Currencies & Quick Language Switcher
                        Wrap(
                          spacing: AppSizes.space8,
                          runSpacing: AppSizes.space8,
                          crossAxisAlignment: WrapCrossAlignment.center,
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
                            _QuickLangSwitcher(progress: progress),
                          ],
                        ),

                        const Spacer(),

                        // High-tech Cyber Hexagon Emblem & Titles
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppSizes.space16),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surfaceElevated,
                                border: Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 2),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.15),
                                    blurRadius: 18,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                AppIcons.roleRescuer,
                                size: 52,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(width: AppSizes.space16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: const TextStyle(
                                      fontSize: AppSizes.fontDisplay,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 1.5,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: AppSizes.space4),
                                  Text(
                                    subtitle,
                                    style: const TextStyle(
                                      fontSize: AppSizes.fontBodySmall,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        const Spacer(),

                        // Bottom Footer Status
                        const Row(
                          children: [
                            Icon(Icons.wifi_off, size: 14, color: AppColors.textSecondary),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'OFFLINE TACTICAL SIMULATION • V0.5.0',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.0,
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: AppSizes.space24),
                  Container(width: 1, color: AppColors.surfaceElevated),
                  const SizedBox(width: AppSizes.space24),

                  // Right Side: Command Menu Actions
                  Expanded(
                    flex: 4,
                    child: Center(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1. Play Campaign Button
                            SizedBox(
                              height: 54,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.sea,
                                  elevation: 4,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                  ),
                                ),
                                icon: const Icon(AppIcons.play, size: AppSizes.iconMedium),
                                label: Text(
                                  isArabic
                                      ? 'بدء العمليات'
                                      : (isTurkish ? 'HAREKÂTI BAŞLAT' : 'PLAY CAMPAIGN'),
                                  style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold),
                                ),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => const ScenarioSelectScreen()),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: AppSizes.space12),

                            // 2. Daily Challenge Button
                            SizedBox(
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
                                    Text(
                                      isArabic
                                          ? 'التحدي اليومي'
                                          : (isTurkish ? 'GÜNLÜK MEYDAN OKUMA' : 'DAILY CHALLENGE'),
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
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

                            // 3. Research Lab Button
                            SizedBox(
                              height: 50,
                              child: ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.surfaceElevated,
                                  foregroundColor: AppColors.secondary,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                    side: BorderSide(color: AppColors.secondary.withValues(alpha: 0.4)),
                                  ),
                                ),
                                icon: const Icon(AppIcons.upgrade, size: AppSizes.iconSmall),
                                label: Text(
                                  isArabic
                                      ? 'مختبر الأبحاث'
                                      : (isTurkish ? 'ARAŞTIRMA LABORATUVARI' : 'RESEARCH LAB'),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => const LabScreen()),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: AppSizes.space12),

                            // 4. Settings Button
                            SizedBox(
                              height: 46,
                              child: TextButton.icon(
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.textSecondary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                  ),
                                ),
                                icon: const Icon(AppIcons.settings, size: AppSizes.iconSmall),
                                label: Text(
                                  isArabic
                                      ? 'الإعدادات واللغات'
                                      : (isTurkish ? 'Ayarlar ve Diller' : 'Settings & Languages'),
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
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
            );
          },
        ),
      ),
    );
  }
}

class _QuickLangSwitcher extends StatelessWidget {
  const _QuickLangSwitcher({required this.progress});
  final ProgressService progress;

  @override
  Widget build(BuildContext context) {
    final current = progress.languageCode ?? Localizations.localeOf(context).languageCode;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildItem(context, 'en', 'EN', current == 'en'),
          _buildItem(context, 'ar', 'عربي', current == 'ar'),
          _buildItem(context, 'tr', 'TR', current == 'tr'),
        ],
      ),
    );
  }

  Widget _buildItem(BuildContext context, String code, String label, bool isSelected) {
    return GestureDetector(
      onTap: () => progress.setLanguageCode(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected ? AppColors.sea : AppColors.textSecondary,
          ),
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
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space4),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(AppSizes.radiusPill),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: AppSizes.iconSmall, color: color),
          const SizedBox(width: AppSizes.space4),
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
