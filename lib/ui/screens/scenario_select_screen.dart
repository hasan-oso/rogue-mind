import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';
import 'match_screen.dart';

class ScenarioSelectScreen extends StatefulWidget {
  const ScenarioSelectScreen({super.key});

  @override
  State<ScenarioSelectScreen> createState() => _ScenarioSelectScreenState();
}

class _ScenarioSelectScreenState extends State<ScenarioSelectScreen> {
  int _selectedScenarioIndex = 0;
  final Map<String, String> _selectedDifficulty = {};

  String _getLocalized(dynamic textObj, String langCode, String fallback) {
    if (textObj is Map) {
      return (textObj[langCode] ?? textObj['en'] ?? fallback) as String;
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final repo = GameRepository.instance;
    final progress = ProgressService.instance;
    final scenarios = repo.scenarios;
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    if (_selectedScenarioIndex >= scenarios.length) {
      _selectedScenarioIndex = 0;
    }

    final activeScenario = scenarios[_selectedScenarioIndex];
    final activeId = activeScenario['id'] as String;
    final activeOrder = activeScenario['order'] as int;
    final activeRole = activeScenario['role'] as String;
    final activeIsFree = activeScenario['free'] as bool? ?? false;
    final activeUnlockCost = activeScenario['unlockCostFiles'] as int? ?? 0;
    final activeName = _getLocalized(activeScenario['name'], langCode, activeId);
    final activeTagline = _getLocalized(activeScenario['tagline'], langCode, '');
    final activeDesc = _getLocalized(activeScenario['description'], langCode, activeTagline);
    final activeIsUnlocked = activeIsFree || progress.isScenarioUnlocked(activeId);
    final activeDiff = _selectedDifficulty[activeId] ?? 'normal';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isArabic
              ? 'اختر السيناريو'
              : (isTurkish ? 'Senaryo Seç' : 'Campaign Operations'),
        ),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSizes.space16),
            child: Row(
              children: [
                const Icon(AppIcons.currencyFiles, size: AppSizes.iconSmall, color: AppColors.primary),
                const SizedBox(width: 4),
                Text(
                  '${progress.files}',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            // Left Pane: Scenarios List (38% width)
            Expanded(
              flex: 4,
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSizes.space12),
                itemCount: scenarios.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space8),
                itemBuilder: (context, index) {
                  final sc = scenarios[index];
                  final id = sc['id'] as String;
                  final order = sc['order'] as int;
                  final role = sc['role'] as String;
                  final isFree = sc['free'] as bool? ?? false;
                  final isUnlocked = isFree || progress.isScenarioUnlocked(id);
                  final name = _getLocalized(sc['name'], langCode, id);
                  final isSelected = index == _selectedScenarioIndex;
                  final roleColor = role == 'rescuer' ? AppColors.primary : AppColors.secondary;

                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedScenarioIndex = index;
                      });
                    },
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    child: Container(
                      padding: const EdgeInsets.all(AppSizes.space12),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.surfaceElevated : AppColors.card,
                        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                        border: Border.all(
                          color: isSelected ? AppColors.primary : AppColors.cardBorder,
                          width: isSelected ? 2.0 : 1.0,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 14,
                            backgroundColor: isSelected ? roleColor : AppColors.surface,
                            child: Text(
                              '$order',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                                color: isSelected ? AppColors.sea : AppColors.text,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSizes.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                    fontSize: AppSizes.fontBody,
                                    color: AppColors.text,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    Icon(AppIcons.forRole(role), size: 12, color: roleColor),
                                    const SizedBox(width: 4),
                                    Text(
                                      role == 'rescuer' ? 'RESCUER' : 'ROGUE AI',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: roleColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (!isUnlocked)
                            const Icon(AppIcons.lock, size: 16, color: AppColors.warning)
                          else
                            const Icon(Icons.chevron_right, size: 16, color: AppColors.textSecondary),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Container(width: 1, color: AppColors.surfaceElevated),

            // Right Pane: Active Scenario Briefing Dossier (62% width)
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.all(AppSizes.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dossier Header: Badge, Title & Role
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: activeRole == 'rescuer' ? AppColors.primary.withValues(alpha: 0.2) : AppColors.secondary.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            border: Border.all(color: activeRole == 'rescuer' ? AppColors.primary : AppColors.secondary),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                AppIcons.forRole(activeRole),
                                size: 14,
                                color: activeRole == 'rescuer' ? AppColors.primary : AppColors.secondary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'SCENARIO #$activeOrder • ${activeRole.toUpperCase()}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: activeRole == 'rescuer' ? AppColors.primary : AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Spacer(),
                        if (!activeIsUnlocked)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.warning.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            ),
                            child: Text(
                              'COST: $activeUnlockCost FILES',
                              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.warning),
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(height: AppSizes.space12),

                    Text(
                      activeName,
                      style: const TextStyle(
                        fontSize: AppSizes.fontHeadline,
                        fontWeight: FontWeight.bold,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(height: AppSizes.space4),
                    Text(
                      activeTagline,
                      style: const TextStyle(
                        fontSize: AppSizes.fontBody,
                        color: AppColors.primary,
                        fontStyle: FontStyle.italic,
                      ),
                    ),

                    const SizedBox(height: AppSizes.space12),

                    // Lore Narrative Box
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
                            activeDesc,
                            style: const TextStyle(
                              fontSize: AppSizes.fontBody,
                              height: 1.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: AppSizes.space12),

                    // Difficulty Selector Row
                    Row(
                      children: [
                        Text(
                          isArabic ? 'الصعوبة:' : (isTurkish ? 'Zorluk:' : 'Difficulty:'),
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody),
                        ),
                        const SizedBox(width: AppSizes.space12),
                        _buildDifficultyChip('normal', isArabic ? 'عادي' : (isTurkish ? 'Normal' : 'Normal'), activeDiff, activeId),
                        const SizedBox(width: AppSizes.space8),
                        _buildDifficultyChip('hard', isArabic ? 'صعب' : (isTurkish ? 'Zor' : 'Hard'), activeDiff, activeId),
                        const SizedBox(width: AppSizes.space8),
                        _buildDifficultyChip('expert', isArabic ? 'خبير' : (isTurkish ? 'Uzman' : 'Expert'), activeDiff, activeId),
                      ],
                    ),

                    const SizedBox(height: AppSizes.space12),

                    // Action Button (Play / Unlock)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: activeIsUnlocked
                          ? ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.sea,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                ),
                              ),
                              icon: const Icon(AppIcons.play, size: AppSizes.iconMedium),
                              label: Text(
                                isArabic ? 'بدء العملية' : (isTurkish ? 'GÖREVİ BAŞLAT' : 'COMMENCE OPERATION'),
                                style: const TextStyle(fontSize: AppSizes.fontBodyLarge, fontWeight: FontWeight.bold),
                              ),
                              onPressed: () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => MatchScreen(
                                      scenarioId: activeId,
                                      difficulty: activeDiff,
                                    ),
                                  ),
                                );
                              },
                            )
                          : ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.warning,
                                foregroundColor: AppColors.sea,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                ),
                              ),
                              icon: const Icon(AppIcons.lock, size: AppSizes.iconSmall),
                              label: Text(
                                isArabic ? 'فتح السيناريو ($activeUnlockCost ملفات)' : (isTurkish ? 'Kilidi Aç ($activeUnlockCost Dosya)' : 'UNLOCK SCENARIO ($activeUnlockCost FILES)'),
                                style: const TextStyle(fontSize: AppSizes.fontBodyLarge, fontWeight: FontWeight.bold),
                              ),
                              onPressed: progress.files >= activeUnlockCost
                                  ? () async {
                                      progress.unlockScenario(activeId, activeUnlockCost);
                                      setState(() {});
                                    }
                                  : null,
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

  Widget _buildDifficultyChip(String diff, String label, String currentDiff, String scenarioId) {
    final isSelected = diff == currentDiff;
    final col = diff == 'normal'
        ? AppColors.primary
        : (diff == 'hard' ? AppColors.warning : AppColors.danger);

    return ChoiceChip(
      label: Text(label),
      labelStyle: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: isSelected ? AppColors.sea : col,
      ),
      selected: isSelected,
      selectedColor: col,
      backgroundColor: AppColors.surfaceElevated,
      onSelected: (_) {
        setState(() {
          _selectedDifficulty[scenarioId] = diff;
        });
      },
    );
  }
}
