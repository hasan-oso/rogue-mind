import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/match_controller.dart';

class CureResearchSheet extends StatelessWidget {
  const CureResearchSheet({
    super.key,
    required this.controller,
  });

  final MatchController controller;

  @override
  Widget build(BuildContext context) {
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    final curePct = controller.cureProgress;
    final isRescuer = controller.state.role == 'rescuer';

    // Find top contributing regions
    final contributingRegions = controller.state.regions.values
        .where((r) => r.isRevealed && r.oversight > 40)
        .toList()
      ..sort((a, b) => b.compute.compareTo(a.compute));

    return Material(
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            // Top Bar
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space8),
              child: Row(
                children: [
                  const Icon(Icons.science, color: AppColors.oversight, size: 20),
                  const SizedBox(width: AppSizes.space8),
                  Text(
                    isArabic
                        ? 'مختبر أبحاث اللقاح والاحتواء العالمي'
                        : (isTurkish ? 'KÜRESEL TEDAVİ VE KONTROL LABORATUVARI' : 'GLOBAL CURE & CONTAINMENT LAB'),
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Main Content
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.space16),
                child: Row(
                  children: [
                    // Left Column: Progress Meter & Status
                    Expanded(
                      flex: 5,
                      child: Container(
                        padding: const EdgeInsets.all(AppSizes.space16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isArabic ? 'تقدم تطوير اللقاح / الرقابة:' : (isTurkish ? 'Tedavi İlerlemesi:' : 'Cure & Patch Progress:'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: AppSizes.space8),
                            Row(
                              children: [
                                Text(
                                  '${curePct.toStringAsFixed(1)}%',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: AppColors.oversight),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: (curePct > 70 ? AppColors.warning : AppColors.primary).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                    border: Border.all(color: curePct > 70 ? AppColors.warning : AppColors.primary),
                                  ),
                                  child: Text(
                                    curePct >= 100
                                        ? (isArabic ? 'اكتمل اللقاح!' : 'CURE COMPLETE!')
                                        : (isArabic ? 'الأبحاث جارية' : 'RESEARCH ACTIVE'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 10,
                                      color: curePct > 70 ? AppColors.warning : AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSizes.space12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: (curePct / 100.0).clamp(0.0, 1.0),
                                backgroundColor: AppColors.surfaceElevated,
                                valueColor: const AlwaysStoppedAnimation<Color>(AppColors.oversight),
                                minHeight: 12,
                              ),
                            ),
                            const SizedBox(height: AppSizes.space16),

                            // Intelligence debrief
                            Expanded(
                              child: Container(
                                padding: const EdgeInsets.all(AppSizes.space12),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                ),
                                child: SingleChildScrollView(
                                  child: Text(
                                    isRescuer
                                        ? (isArabic
                                            ? 'تعمل مراكز الأبحاث العالمية على تطوير جدار حماية موحد وتوليد مفاتيح التشفير لعزل الذكاء الاصطناعي المارق. تزداد سرعة الأبحاث بزيادة استقرار مراكز الحوسبة غير المصابة.'
                                            : 'Global taskforce labs are developing unified security patches and cryptographic kill-switches to isolate the Rogue AI. Research accelerates with uncompromised compute hubs.')
                                        : (isArabic
                                            ? 'تحذير للذكاء المارق: فرق الاحتواء الدولية تحرز تقدماً يومياً في تطوير اللقاح الجذري. يجب عليك تعطيل مراكز الأبحاث ونشر الفوضى لتأخير التمويل الطبي!'
                                            : 'Warning to Rogue AI: International containment forces are advancing daily on the eradication patch. Subvert research clusters to throttle government medical funding!'),
                                    style: const TextStyle(fontSize: 11, color: AppColors.text, height: 1.5),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(width: AppSizes.space16),

                    // Right Column: Top Research Hubs
                    Expanded(
                      flex: 5,
                      child: Container(
                        padding: const EdgeInsets.all(AppSizes.space16),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isArabic ? 'مراكز الأبحاث الرائدة عالمياً:' : (isTurkish ? 'Öncü Araştırma Merkezleri:' : 'Leading Research Clusters:'),
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: AppSizes.space8),
                            Expanded(
                              child: ListView.separated(
                                itemCount: contributingRegions.take(6).length,
                                separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space8),
                                itemBuilder: (context, idx) {
                                  final r = contributingRegions[idx];
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceElevated,
                                      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                      border: Border.all(color: AppColors.cardBorder),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.biotech, size: 16, color: AppColors.oversight),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            r.name,
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.text),
                                          ),
                                        ),
                                        Text(
                                          'Compute: ${r.compute}',
                                          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.oversight.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(2),
                                          ),
                                          child: Text(
                                            '${r.oversight.round()}% SECURE',
                                            style: const TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.oversight),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
