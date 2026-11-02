import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/game_repository.dart';
import '../../services/progress_service.dart';

class LabScreen extends StatefulWidget {
  const LabScreen({super.key});

  @override
  State<LabScreen> createState() => _LabScreenState();
}

class _LabScreenState extends State<LabScreen> {
  String _selectedBranch = 'insight';

  @override
  Widget build(BuildContext context) {
    final repo = GameRepository.instance;
    final progress = ProgressService.instance;
    final branches = repo.labBranches;
    final features = repo.labFeatures
        .where((f) => f['branch'] == _selectedBranch)
        .toList()
      ..sort((a, b) => (a['tier'] as int).compareTo(b['tier'] as int));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Research Lab'),
        leading: IconButton(
          icon: const Icon(AppIcons.back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSizes.space16),
            child: Center(
              child: ListenableBuilder(
                listenable: progress,
                builder: (context, _) => Row(
                  children: [
                    const Icon(AppIcons.currencyResearch, size: AppSizes.iconSmall, color: AppColors.secondary),
                    const SizedBox(width: 4),
                    Text(
                      '${progress.research}',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.maxContentWidth),
            child: Column(
              children: [
                // Branches Selector
                SizedBox(
                  height: 52,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: 8),
                    itemCount: branches.length,
                    separatorBuilder: (_, _) => const SizedBox(width: AppSizes.space8),
                    itemBuilder: (context, index) {
                      final b = branches[index];
                      final id = b['id'] as String;
                      final name = (b['name'] as Map<String, dynamic>?)?['en'] ?? id;
                      final isSelected = id == _selectedBranch;

                      return ChoiceChip(
                        label: Text(
                          name.toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? AppColors.sea : AppColors.text,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: AppColors.surfaceElevated,
                        onSelected: (val) {
                          if (val) setState(() => _selectedBranch = id);
                        },
                      );
                    },
                  ),
                ),

                // Features List
                Expanded(
                  child: ListenableBuilder(
                    listenable: progress,
                    builder: (context, _) {
                      return ListView.builder(
                        padding: const EdgeInsets.all(AppSizes.space16),
                        itemCount: features.length,
                        itemBuilder: (context, index) {
                          final f = features[index];
                          final id = f['id'] as String;
                          final tier = f['tier'] as int;
                          final cost = f['costResearch'] as int;
                          final name = (f['name'] as Map<String, dynamic>?)?['en'] ?? id;
                          final desc = (f['description'] as Map<String, dynamic>?)?['en'] ?? '';

                          final isOwned = progress.isFeatureOwned(id);

                          // Prereqs
                          final requires = (f['requires'] as List? ?? []).cast<String>();
                          final hasPrereqs = requires.every((req) => progress.isFeatureOwned(req));
                          final canAfford = progress.research >= cost;
                          final canUnlock = !isOwned && hasPrereqs && canAfford;

                          return Card(
                            margin: const EdgeInsets.only(bottom: AppSizes.space12),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSizes.space16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                        ),
                                        child: Text('T$tier', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                                      ),
                                      const SizedBox(width: AppSizes.space8),
                                      Expanded(
                                        child: Text(
                                          name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: AppSizes.fontBodyLarge,
                                            color: isOwned ? AppColors.success : AppColors.text,
                                          ),
                                        ),
                                      ),
                                      if (isOwned)
                                        const Icon(Icons.check_circle, color: AppColors.success, size: AppSizes.iconMedium)
                                      else
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: AppColors.secondary,
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: 8),
                                          ),
                                          onPressed: canUnlock
                                              ? () => progress.unlockLabFeature(id, cost)
                                              : null,
                                          child: Text('$cost Research'),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSizes.space8),
                                  Text(
                                    desc,
                                    style: const TextStyle(color: AppColors.textSecondary, fontSize: AppSizes.fontBody),
                                  ),
                                  if (!isOwned && !hasPrereqs)
                                    const Padding(
                                      padding: EdgeInsets.only(top: AppSizes.space4),
                                      child: Text(
                                        'Requires lower tier feature in this branch',
                                        style: TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      );
                    },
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
