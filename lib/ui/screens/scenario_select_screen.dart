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
  final Map<String, String> _selectedDifficulty = {};

  @override
  Widget build(BuildContext context) {
    final repo = GameRepository.instance;
    final progress = ProgressService.instance;
    final scenarios = repo.scenarios;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Campaign Scenarios'),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: ListenableBuilder(
              listenable: progress,
              builder: (context, _) {
                return ListView.builder(
                  padding: const EdgeInsets.all(AppSizes.space16),
                  itemCount: scenarios.length,
                  itemBuilder: (context, index) {
                    final sc = scenarios[index];
                    final id = sc['id'] as String;
                    final order = sc['order'] as int;
                    final role = sc['role'] as String;
                    final isFree = sc['free'] as bool? ?? false;
                    final unlockCost = sc['unlockCostFiles'] as int? ?? 0;
                    final name = (sc['name'] as Map<String, dynamic>?)?['en'] ?? id;
                    final tagline = (sc['tagline'] as Map<String, dynamic>?)?['en'] ?? '';

                    final isUnlocked = isFree || progress.isScenarioUnlocked(id);
                    final diff = _selectedDifficulty[id] ?? 'normal';

                    return Card(
                      margin: const EdgeInsets.only(bottom: AppSizes.space16),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSizes.space16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Order & Role & Status
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: AppColors.surface,
                                  child: Text(
                                    '$order',
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                                  ),
                                ),
                                const SizedBox(width: AppSizes.space8),
                                Icon(
                                  AppIcons.forRole(role),
                                  size: AppSizes.iconSmall,
                                  color: role == 'rescuer' ? AppColors.primary : AppColors.secondary,
                                ),
                                const SizedBox(width: AppSizes.space4),
                                Text(
                                  role == 'rescuer' ? 'RESCUER' : 'ROGUE AI',
                                  style: TextStyle(
                                    fontSize: AppSizes.fontCaption,
                                    fontWeight: FontWeight.bold,
                                    color: role == 'rescuer' ? AppColors.primary : AppColors.secondary,
                                  ),
                                ),
                                const Spacer(),
                                if (!isUnlocked)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.warning.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(AppIcons.lock, size: 12, color: AppColors.warning),
                                        SizedBox(width: 4),
                                        Text('LOCKED', style: TextStyle(fontSize: 10, color: AppColors.warning, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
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
                              style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary),
                            ),

                            const SizedBox(height: AppSizes.space16),

                            if (isUnlocked) ...[
                              // Difficulty Selector
                              Row(
                                children: [
                                  const Text('Difficulty: ', style: TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary)),
                                  const SizedBox(width: AppSizes.space8),
                                  _DiffChip(
                                    label: 'Normal',
                                    value: 'normal',
                                    selectedValue: diff,
                                    onSelected: (val) => setState(() => _selectedDifficulty[id] = val),
                                  ),
                                  const SizedBox(width: 4),
                                  _DiffChip(
                                    label: 'Hard',
                                    value: 'hard',
                                    selectedValue: diff,
                                    onSelected: (val) => setState(() => _selectedDifficulty[id] = val),
                                  ),
                                  const SizedBox(width: 4),
                                  _DiffChip(
                                    label: 'Expert',
                                    value: 'expert',
                                    selectedValue: diff,
                                    onSelected: (val) => setState(() => _selectedDifficulty[id] = val),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSizes.space12),

                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => MatchScreen(scenarioId: id, difficulty: diff),
                                      ),
                                    );
                                  },
                                  child: const Text('START MISSION'),
                                ),
                              ),
                            ] else ...[
                              // Unlock Button
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(backgroundColor: AppColors.bubble, foregroundColor: AppColors.sea),
                                  icon: const Icon(AppIcons.lock, size: AppSizes.iconSmall),
                                  label: Text('Unlock for $unlockCost Files (Balance: ${progress.files})'),
                                  onPressed: progress.files >= unlockCost
                                      ? () => _confirmUnlock(context, id, name, unlockCost)
                                      : null,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  void _confirmUnlock(BuildContext context, String id, String name, int cost) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Unlock Scenario'),
        content: Text('Spend $cost files to unlock "$name"?'),
        actions: [
          TextButton(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          ElevatedButton(
            child: const Text('Unlock'),
            onPressed: () {
              ProgressService.instance.unlockScenario(id, cost);
              Navigator.of(ctx).pop();
            },
          ),
        ],
      ),
    );
  }
}

class _DiffChip extends StatelessWidget {
  const _DiffChip({
    required this.label,
    required this.value,
    required this.selectedValue,
    required this.onSelected,
  });

  final String label;
  final String value;
  final String selectedValue;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final isSelected = value == selectedValue;
    return ChoiceChip(
      label: Text(label, style: TextStyle(fontSize: 11, color: isSelected ? AppColors.sea : AppColors.text)),
      selected: isSelected,
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      onSelected: (_) => onSelected(value),
    );
  }
}

