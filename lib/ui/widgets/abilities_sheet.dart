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
    this.infectivity = 0.0,
    this.severity = 0.0,
    this.lethality = 0.0,
  });

  final String role;
  final List<Map<String, dynamic>> abilities;
  final Set<String> ownedAbilities;
  final double points;
  final ValueChanged<String> onBuyAbility;
  final double infectivity;
  final double severity;
  final double lethality;

  @override
  State<AbilitiesSheet> createState() => _AbilitiesSheetState();
}

class _AbilitiesSheetState extends State<AbilitiesSheet> {
  late String _selectedCategory;
  String? _selectedAbilityId;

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

  String _categoryLabel(String cat, String langCode) {
    switch (cat) {
      case 'research':
        return langCode == 'ar' ? 'البحث' : (langCode == 'tr' ? 'Araştırma' : 'Research');
      case 'governance':
        return langCode == 'ar' ? 'الحوكمة' : (langCode == 'tr' ? 'Yönetişim' : 'Governance');
      case 'infrastructure':
        return langCode == 'ar' ? 'البنية' : (langCode == 'tr' ? 'Altyapı' : 'Structure');
      case 'society':
        return langCode == 'ar' ? 'المجتمع' : (langCode == 'tr' ? 'Toplum' : 'Society');
      case 'response':
        return langCode == 'ar' ? 'الاستجابة' : (langCode == 'tr' ? 'Müdahale' : 'Response');
      case 'replication':
        return langCode == 'ar' ? 'التكرار' : (langCode == 'tr' ? 'Çoğalma' : 'Replication');
      case 'stealth':
        return langCode == 'ar' ? 'التخفي' : (langCode == 'tr' ? 'Gizlilik' : 'Stealth');
      case 'capability':
        return langCode == 'ar' ? 'القدرة' : (langCode == 'tr' ? 'Güç' : 'Power');
      case 'influence':
        return langCode == 'ar' ? 'التأثير' : (langCode == 'tr' ? 'Etki' : 'Impact');
      case 'resilience':
        return langCode == 'ar' ? 'الصمود' : (langCode == 'tr' ? 'Dayanıklılık' : 'Resilience');
      default:
        return cat.toUpperCase();
    }
  }

  String _getLocalized(dynamic textObj, String langCode, String fallback) {
    if (textObj is Map) {
      return (textObj[langCode] ?? textObj['en'] ?? fallback) as String;
    }
    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final categories = _categoriesForRole(widget.role);
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    final categoryAbilities = widget.abilities
        .where((a) => a['category'] == _selectedCategory)
        .toList()
      ..sort((a, b) => (a['tier'] as int).compareTo(b['tier'] as int));

    // Default select first ability in category if none or invalid
    if (_selectedAbilityId == null || !categoryAbilities.any((a) => a['id'] == _selectedAbilityId)) {
      if (categoryAbilities.isNotEmpty) {
        _selectedAbilityId = categoryAbilities.first['id'] as String;
      }
    }

    final activeAbility = categoryAbilities.firstWhere(
      (a) => a['id'] == _selectedAbilityId,
      orElse: () => categoryAbilities.isNotEmpty ? categoryAbilities.first : {},
    );

    final isRescuer = widget.role == 'rescuer';
    final themeAccent = isRescuer ? AppColors.primary : AppColors.secondary;

    return Material(
      color: AppColors.sea,
      child: SafeArea(
        child: Column(
          children: [
            // Top Bar: Categories Tabs, Points, Close Button
            Container(
              color: AppColors.surface,
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: AppSizes.space8),
              child: Row(
                children: [
                  // Branch Selector Tabs
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: categories.map((cat) {
                          final isSelected = cat == _selectedCategory;
                          return Padding(
                            padding: const EdgeInsets.only(right: AppSizes.space8),
                            child: ChoiceChip(
                              label: Text(
                                _categoryLabel(cat, langCode).toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? AppColors.sea : AppColors.text,
                                ),
                              ),
                              selected: isSelected,
                              selectedColor: themeAccent,
                              backgroundColor: AppColors.surfaceElevated,
                              onSelected: (_) {
                                setState(() {
                                  _selectedCategory = cat;
                                  _selectedAbilityId = null;
                                });
                              },
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),

                  // Points Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: AppSizes.space4),
                    decoration: BoxDecoration(
                      color: AppColors.bubble.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(AppSizes.radiusPill),
                      border: Border.all(color: AppColors.bubble),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.flash_on, size: AppSizes.iconSmall, color: AppColors.bubble),
                        const SizedBox(width: 4),
                        Text(
                          '${widget.points.round()}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.bubble),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: AppSizes.space12),

                  // Close button
                  IconButton(
                    icon: const Icon(AppIcons.close, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            // Main Body: Node Tree (Left 60%) + Inspector Card (Right 40%)
            Expanded(
              child: Row(
                children: [
                  // Left Side: Interactive Tier Tree
                  Expanded(
                    flex: 6,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.space16),
                      child: ListView.separated(
                        itemCount: categoryAbilities.length,
                        separatorBuilder: (_, _) => const SizedBox(height: AppSizes.space12),
                        itemBuilder: (context, idx) {
                          final a = categoryAbilities[idx];
                          final id = a['id'] as String;
                          final tier = (a['tier'] as int?) ?? 1;
                          final cost = (a['baseCost'] as int?) ?? (a['cost'] as int?) ?? 10;
                          final name = _getLocalized(a['name'], langCode, id);
                          final isOwned = widget.ownedAbilities.contains(id);
                          final isSelected = id == _selectedAbilityId;
                          final canAfford = widget.points >= cost;

                          // Prerequisites check
                          final prereqs = ((a['requires'] ?? a['prerequisites']) as List?)?.cast<String>() ?? [];
                          final prereqsMet = prereqs.isEmpty || prereqs.every((p) => widget.ownedAbilities.contains(p));
                          final isAvailable = !isOwned && prereqsMet;

                          Color statusColor;
                          if (isOwned) {
                            statusColor = AppColors.success;
                          } else if (isAvailable) {
                            statusColor = canAfford ? themeAccent : AppColors.warning;
                          } else {
                            statusColor = AppColors.textSecondary.withValues(alpha: 0.4);
                          }

                          return InkWell(
                            onTap: () {
                              setState(() {
                                _selectedAbilityId = id;
                              });
                            },
                            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                            child: Container(
                              padding: const EdgeInsets.all(AppSizes.space12),
                              decoration: BoxDecoration(
                                color: isSelected ? AppColors.surfaceElevated : AppColors.card,
                                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                border: Border.all(
                                  color: isSelected ? themeAccent : AppColors.cardBorder,
                                  width: isSelected ? 2.0 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  // Hexagon Badge / Icon
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: statusColor.withValues(alpha: 0.2),
                                      border: Border.all(color: statusColor, width: 2),
                                    ),
                                    child: Center(
                                      child: isOwned
                                          ? const Icon(Icons.check, size: 20, color: AppColors.success)
                                          : (!prereqsMet
                                              ? const Icon(Icons.lock, size: 18, color: AppColors.textSecondary)
                                              : Text(
                                                  'T$tier',
                                                  style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 12,
                                                    color: statusColor,
                                                  ),
                                                )),
                                    ),
                                  ),
                                  const SizedBox(width: AppSizes.space12),

                                  // Name & Cost
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          name,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: AppSizes.fontBody,
                                            color: isOwned ? AppColors.text : (isAvailable ? AppColors.text : AppColors.textSecondary),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          isOwned
                                              ? (isArabic ? 'تم البحث والاستحواذ' : (isTurkish ? 'Geliştirildi' : 'Researched'))
                                              : '${isArabic ? "التكلفة:" : (isTurkish ? "Maliyet:" : "Cost:")} $cost PTS',
                                          style: TextStyle(
                                            fontSize: AppSizes.fontCaption,
                                            color: isOwned ? AppColors.success : (canAfford ? AppColors.bubble : AppColors.warning),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),

                                  // Status Indicator Chip
                                  if (isOwned)
                                    const Icon(Icons.check_circle, color: AppColors.success, size: 20)
                                  else if (isAvailable && canAfford)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: themeAccent.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                        border: Border.all(color: themeAccent),
                                      ),
                                      child: Text(
                                        isArabic ? 'متاح' : (isTurkish ? 'Mevcut' : 'AVAILABLE'),
                                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: themeAccent),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  Container(width: 1, color: AppColors.surfaceElevated),

                  // Right Side: Inspector Card (Right 40%)
                  Expanded(
                    flex: 4,
                    child: Padding(
                      padding: const EdgeInsets.all(AppSizes.space16),
                      child: activeAbility.isEmpty
                          ? const Center(child: Text('No ability selected'))
                          : Builder(
                              builder: (context) {
                                final id = activeAbility['id'] as String;
                                final tier = (activeAbility['tier'] as int?) ?? 1;
                                final cost = (activeAbility['baseCost'] as int?) ?? (activeAbility['cost'] as int?) ?? 10;
                                final name = _getLocalized(activeAbility['name'], langCode, id);
                                final desc = _getLocalized(activeAbility['description'], langCode, '');
                                final isOwned = widget.ownedAbilities.contains(id);
                                final canAfford = widget.points >= cost;

                                final prereqs = ((activeAbility['requires'] ?? activeAbility['prerequisites']) as List?)?.cast<String>() ?? [];
                                final prereqsMet = prereqs.isEmpty || prereqs.every((p) => widget.ownedAbilities.contains(p));
                                final isAvailable = !isOwned && prereqsMet;

                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Header: Tier Badge & Category
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                            decoration: BoxDecoration(
                                              color: themeAccent.withValues(alpha: 0.2),
                                              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                            ),
                                            child: Text(
                                              'TIER $tier • ${_selectedCategory.toUpperCase()}',
                                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: themeAccent),
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: AppSizes.space8),
                                        Text(
                                          '$cost PTS',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: AppSizes.fontTitle,
                                            color: AppColors.bubble,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: AppSizes.space12),

                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: AppSizes.fontTitle,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.text,
                                      ),
                                    ),

                                    const SizedBox(height: AppSizes.space12),

                                    // Description box
                                    Expanded(
                                      child: Container(
                                        padding: const EdgeInsets.all(AppSizes.space12),
                                        decoration: BoxDecoration(
                                          color: AppColors.surface,
                                          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                          border: Border.all(color: AppColors.cardBorder),
                                        ),
                                        child: SingleChildScrollView(
                                          child: Text(
                                            desc,
                                            style: const TextStyle(
                                              fontSize: AppSizes.fontBody,
                                              height: 1.45,
                                              color: AppColors.textSecondary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),

                                    const SizedBox(height: AppSizes.space16),

                                    // Action Button
                                    SizedBox(
                                      width: double.infinity,
                                      height: 48,
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: isOwned
                                              ? AppColors.surfaceElevated
                                              : (isAvailable && canAfford ? themeAccent : AppColors.surfaceElevated),
                                          foregroundColor: isOwned
                                              ? AppColors.success
                                              : (isAvailable && canAfford ? AppColors.sea : AppColors.textSecondary),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                                          ),
                                        ),
                                        onPressed: (isAvailable && canAfford)
                                            ? () {
                                                widget.onBuyAbility(id);
                                              }
                                            : null,
                                        child: Text(
                                          isOwned
                                              ? (isArabic ? 'تم الاستحواذ بنجاح' : (isTurkish ? 'Geliştirildi' : 'RESEARCHED'))
                                              : (!prereqsMet
                                                  ? (isArabic ? 'مقفل (يتطلب المتطلبات السابقة)' : (isTurkish ? 'Kilitli (Ön Koşul Gerekli)' : 'LOCKED (PREREQUISITES REQUIRED)'))
                                                  : (!canAfford
                                                      ? (isArabic ? 'نقاط غير كافية' : (isTurkish ? 'Yetersiz Puan' : 'INSUFFICIENT POINTS'))
                                                      : (isArabic ? 'تفعيل وبحث القدرة' : (isTurkish ? 'Yetenek Aç' : 'RESEARCH ABILITY')))),
                                          style: const TextStyle(fontWeight: FontWeight.bold),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                    ),
                  ),
                ],
              ),
            ),

            // Bottom 3 Master Gauges (Plague Inc. style: Infectivity, Severity, Lethality)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16, vertical: 8),
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.surfaceElevated)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _buildGauge(
                      label: isArabic ? 'العدوى والانتشار' : (isTurkish ? 'BULAŞICILIK' : 'INFECTIVITY'),
                      value: widget.infectivity,
                      color: AppColors.secondary,
                      icon: Icons.wifi_tethering,
                    ),
                  ),
                  const SizedBox(width: AppSizes.space16),
                  Expanded(
                    child: _buildGauge(
                      label: isArabic ? 'الشدة والظهور' : (isTurkish ? 'ŞİDDET' : 'SEVERITY'),
                      value: widget.severity,
                      color: AppColors.warning,
                      icon: Icons.warning_amber_rounded,
                    ),
                  ),
                  const SizedBox(width: AppSizes.space16),
                  Expanded(
                    child: _buildGauge(
                      label: isArabic ? 'الفتك والتعطيل' : (isTurkish ? 'ÖLÜMCÜLLÜK' : 'LETHALITY'),
                      value: widget.lethality,
                      color: const Color(0xFFEF5350),
                      icon: Icons.dangerous_outlined,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGauge({
    required String label,
    required double value,
    required Color color,
    required IconData icon,
  }) {
    final pct = (value * 100).clamp(0, 100).toInt();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, size: 13, color: color),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '$pct%',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            minHeight: 5,
            backgroundColor: AppColors.surfaceElevated,
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }
}
