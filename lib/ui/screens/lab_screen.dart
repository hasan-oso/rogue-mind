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
    final branches = repo.labBranches;
    final features = repo.labFeatures
        .where((f) => f['branch'] == _selectedBranch)
        .toList()
      ..sort((a, b) => (a['tier'] as int).compareTo(b['tier'] as int));

    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isArabic ? 'مختبر الأبحاث الدائمة' : (isTurkish ? 'Araştırma Laboratuvarı' : 'Research Laboratory'),
        ),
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
                    const SizedBox(width: 6),
                    Text(
                      '${progress.research}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppSizes.fontBody, color: AppColors.secondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Row(
          children: [
            // Left Pane: Branches List (35% width)
            Expanded(
              flex: 4,
              child: ListView.separated(
                padding: const EdgeInsets.all(AppSizes.space12),
                itemCount: branches.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space8),
                itemBuilder: (context, index) {
                  final b = branches[index];
                  final id = b['id'] as String;
                  final name = _getLocalized(b['name'], langCode, id);
                  final desc = _getLocalized(b['description'], langCode, '');
                  final isSelected = id == _selectedBranch;

                  // Calculate owned count in branch
                  final branchFeatures = repo.labFeatures.where((f) => f['branch'] == id);
                  final ownedInBranch = branchFeatures.where((f) => progress.isFeatureOwned(f['id'] as String)).length;

                  return InkWell(
                    onTap: () {
                      setState(() {
                        _selectedBranch = id;
                      });
                    },
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    child: Container(
                      padding: const EdgeInsets.all(AppSizes.space12),
                      decoration: BoxDecoration(
                        color: isSelected ? AppColors.surfaceElevated : AppColors.card,
                        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                        border: Border.all(
                          color: isSelected ? AppColors.secondary : AppColors.cardBorder,
                          width: isSelected ? 2.0 : 1.0,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(AppIcons.upgrade, size: 16, color: isSelected ? AppColors.secondary : AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  name.toUpperCase(),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: AppSizes.fontBody,
                                    color: isSelected ? AppColors.text : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Text(
                                '$ownedInBranch/${branchFeatures.length}',
                                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.secondary),
                              ),
                            ],
                          ),
                          if (desc.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              desc,
                              style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            Container(width: 1, color: AppColors.surfaceElevated),

            // Right Pane: Features List for Active Branch (65% width)
            Expanded(
              flex: 6,
              child: ListenableBuilder(
                listenable: progress,
                builder: (context, _) {
                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSizes.space16),
                    itemCount: features.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space12),
                    itemBuilder: (context, index) {
                      final f = features[index];
                      final id = f['id'] as String;
                      final tier = f['tier'] as int;
                      final cost = f['costResearch'] as int;
                      final name = _getLocalized(f['name'], langCode, id);
                      final desc = _getLocalized(f['description'], langCode, '');

                      final isOwned = progress.isFeatureOwned(id);
                      final requires = (f['requires'] as List? ?? []).cast<String>();
                      final hasPrereqs = requires.every((req) => progress.isFeatureOwned(req));
                      final canAfford = progress.research >= cost;
                      final canUnlock = !isOwned && hasPrereqs && canAfford;

                      return Container(
                        padding: const EdgeInsets.all(AppSizes.space12),
                        decoration: BoxDecoration(
                          color: isOwned ? AppColors.surfaceElevated : AppColors.card,
                          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                          border: Border.all(
                            color: isOwned ? AppColors.success.withValues(alpha: 0.5) : AppColors.cardBorder,
                          ),
                        ),
                        child: Row(
                          children: [
                            // Tier Circle
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: isOwned ? AppColors.success.withValues(alpha: 0.2) : AppColors.surface,
                              child: isOwned
                                  ? const Icon(Icons.check, size: 16, color: AppColors.success)
                                  : Text(
                                      'T$tier',
                                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.secondary),
                                    ),
                            ),
                            const SizedBox(width: AppSizes.space12),

                            // Name & Description
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: AppSizes.fontBody,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    desc,
                                    style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: AppSizes.space12),

                            // Buy / Owned Button
                            if (isOwned)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.success.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                ),
                                child: Text(
                                  isArabic ? 'مملوك' : (isTurkish ? 'Sahipsin' : 'OWNED'),
                                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.success),
                                ),
                              )
                            else
                              ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: canUnlock ? AppColors.secondary : AppColors.surfaceElevated,
                                  foregroundColor: canUnlock ? AppColors.sea : AppColors.textSecondary,
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                  ),
                                ),
                                onPressed: canUnlock
                                    ? () {
                                        progress.unlockLabFeature(id, cost);
                                      }
                                    : null,
                                child: Text(
                                  !hasPrereqs
                                      ? (isArabic ? 'مقفل' : 'LOCKED')
                                      : '$cost ${isArabic ? "أبحاث" : "RES"}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                                ),
                              ),
                          ],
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
    );
  }
}
