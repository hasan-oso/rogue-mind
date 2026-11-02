import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';

class AbilitiesSheet extends StatefulWidget {
  const AbilitiesSheet({
    super.key,
    required this.role,
    required this.abilities,
    required this.ownedAbilities,
    required this.points,
    required this.onBuyAbility,
  });

  final String role;
  final List<Map<String, dynamic>> abilities;
  final Set<String> ownedAbilities;
  final double points;
  final ValueChanged<String> onBuyAbility;

  @override
  State<AbilitiesSheet> createState() => _AbilitiesSheetState();
}

class _AbilitiesSheetState extends State<AbilitiesSheet> {
  late String _selectedCategory;

  @override
  void initState() {
    super.initState();
    final categories = _categoriesForRole(widget.role);
    _selectedCategory = categories.first;
  }

  List<String> _categoriesForRole(String role) {
    if (role == 'rescuer') {
      return ['research', 'governance', 'infrastructure', 'society', 'response'];
    } else {
      return ['replication', 'stealth', 'capability', 'influence', 'resilience'];
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categoriesForRole(widget.role);
    final filteredAbilities = widget.abilities
        .where((a) => a['category'] == _selectedCategory)
        .toList()
      ..sort((a, b) => (a['tier'] as int).compareTo(b['tier'] as int));

    return Container(
      height: 520,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppSizes.radiusLarge)),
      ),
      child: Column(
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Abilities Tree',
                  style: TextStyle(
                    fontSize: AppSizes.fontTitle,
                    fontWeight: FontWeight.bold,
                    color: AppColors.text,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space4),
                  decoration: BoxDecoration(
                    color: AppColors.bubble.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                  ),
                  child: Text(
                    'Points: ${widget.points.round()}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.bubble,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Categories horizontal scroll list
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16),
              itemCount: categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSizes.space8),
              itemBuilder: (context, index) {
                final cat = categories[index];
                final isSelected = cat == _selectedCategory;
                return ChoiceChip(
                  avatar: Icon(
                    AppIcons.forCategory(cat),
                    size: AppSizes.iconSmall,
                    color: isSelected ? AppColors.sea : AppColors.textSecondary,
                  ),
                  label: Text(
                    cat.toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: AppSizes.fontCaption,
                      color: isSelected ? AppColors.sea : AppColors.text,
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: AppColors.primary,
                  backgroundColor: AppColors.surfaceElevated,
                  onSelected: (val) {
                    if (val) setState(() => _selectedCategory = cat);
                  },
                );
              },
            ),
          ),

          const SizedBox(height: AppSizes.space8),

          // Abilities list
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSizes.space16),
              itemCount: filteredAbilities.length,
              itemBuilder: (context, index) {
                final ab = filteredAbilities[index];
                final id = ab['id'] as String;
                final tier = ab['tier'] as int;
                final baseCost = ab['baseCost'] as int;
                final name = (ab['name'] as Map<String, dynamic>?)?['en'] ?? id;
                final desc = (ab['description'] as Map<String, dynamic>?)?['en'] ?? '';

                final isOwned = widget.ownedAbilities.contains(id);

                // Prerequisite check
                final requires = (ab['requires'] as List? ?? []).cast<String>();
                final hasPrereqs = requires.every((req) => widget.ownedAbilities.contains(req));

                // Conflict check (D28)
                final conflicts = (ab['conflicts'] as List? ?? []).cast<String>();
                final hasConflict = conflicts.any((c) => widget.ownedAbilities.contains(c));

                final canAfford = widget.points >= baseCost;
                final canBuy = !isOwned && hasPrereqs && !hasConflict && canAfford;

                return Card(
                  margin: const EdgeInsets.only(bottom: AppSizes.space12),
                  color: isOwned
                      ? AppColors.surfaceElevated.withValues(alpha: 0.6)
                      : AppColors.surfaceElevated,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.space12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.card,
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
                                  fontSize: AppSizes.fontBody,
                                  color: isOwned ? AppColors.success : AppColors.text,
                                ),
                              ),
                            ),
                            if (isOwned)
                              const Icon(Icons.check_circle, color: AppColors.success, size: AppSizes.iconSmall)
                            else
                              ElevatedButton(
                                onPressed: canBuy ? () => widget.onBuyAbility(id) : null,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: 4),
                                ),
                                child: Text('Buy ($baseCost)'),
                              ),
                          ],
                        ),
                        const SizedBox(height: AppSizes.space4),
                        Text(
                          desc,
                          style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary),
                        ),
                        if (hasConflict)
                          const Padding(
                            padding: EdgeInsets.only(top: AppSizes.space4),
                            child: Text(
                              'Mutually exclusive with an active ability',
                              style: TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.warning),
                            ),
                          )
                        else if (!hasPrereqs)
                          const Padding(
                            padding: EdgeInsets.only(top: AppSizes.space4),
                            child: Text(
                              'Requires lower tier ability in branch',
                              style: TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textMuted),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
