import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../services/game_repository.dart';
import '../../services/match_controller.dart';
import '../../services/progress_service.dart';
import '../widgets/top_bar.dart';
import '../widgets/region_sheet.dart';
import '../widgets/abilities_sheet.dart';
import '../widgets/event_dialog.dart';
import '../map/hex_map.dart';
import 'match_result_screen.dart';

class MatchScreen extends StatefulWidget {
  const MatchScreen({
    super.key,
    required this.scenarioId,
    required this.difficulty,
    this.seed,
  });

  final String scenarioId;
  final String difficulty;
  final int? seed;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  late final MatchController _controller;
  bool _dialogOpen = false;
  bool _resultShown = false;

  @override
  void initState() {
    super.initState();
    _controller = MatchController(
      scenarioId: widget.scenarioId,
      difficulty: widget.difficulty,
      seed: widget.seed,
      ownedLabFeatures: ProgressService.instance.ownedFeatures,
    )..addListener(_onControllerUpdate);

    _controller.init();
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdate);
    _controller.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (!mounted) return;

    // Check for pending event
    if (_controller.pendingEvent != null && !_dialogOpen) {
      _dialogOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => EventDialog(
            eventData: _controller.pendingEvent!,
            points: _controller.state.globalVars.points,
            onChoose: (idx) {
              Navigator.of(ctx).pop();
              _dialogOpen = false;
              _controller.chooseEventChoice(_controller.pendingEvent!['id'] as String, idx);
            },
            onAdHook: () {
              Navigator.of(ctx).pop();
              _dialogOpen = false;
              final hook = _controller.pendingEvent!['adHook'] as String;
              _controller.applyAdReward(hook);
            },
          ),
        ).then((_) => _dialogOpen = false);
      });
    }

    // Check for match finish
    if (_controller.isFinished && !_resultShown) {
      _resultShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => MatchResultScreen(
              scenarioId: widget.scenarioId,
              difficulty: widget.difficulty,
              endingId: _controller.endingId ?? 'win',
              finalState: _controller.state,
              onSecondChance: () {
                _controller.applyAdReward('second_chance');
                _resultShown = false;
              },
            ),
          ),
        );
      });
    }
  }

  Color _parseColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) return AppColors.surface;
    final buffer = StringBuffer();
    if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
    buffer.write(hexString.replaceFirst('#', ''));
    return Color(int.parse(buffer.toString(), radix: 16));
  }

  void _openAbilitiesSheet() {
    final repo = GameRepository.instance;
    final abilities = repo.abilitiesForRole(_controller.state.role);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useSafeArea: false,
      builder: (ctx) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return AbilitiesSheet(
            role: _controller.state.role,
            abilities: abilities,
            ownedAbilities: _controller.state.ownedAbilityIds,
            points: _controller.state.globalVars.points,
            onBuyAbility: (id) => _controller.buyAbility(id),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = GameRepository.instance;
    final langCode = Localizations.localeOf(context).languageCode;
    final isArabic = langCode == 'ar';
    final isTurkish = langCode == 'tr';

    // Continent colors
    final continentColors = <String, Color>{};
    for (final c in repo.continentsData) {
      continentColors[c['id'] as String] = _parseColor(c['color'] as String?);
    }

    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final state = _controller.state;
            final vars = state.globalVars;
            final isRescuer = state.role == 'rescuer';
            final selectedRegion = _controller.selectedRegionId != null
                ? state.regions[_controller.selectedRegionId]
                : null;

            return Stack(
              children: [
                // Layer 1: Fullscreen Hex Map
                Positioned.fill(
                  child: HexMapWidget(
                    regions: state.regions.values.toList(),
                    links: repo.linksData,
                    continentColors: continentColors,
                    role: state.role,
                    bubbles: state.bubbles,
                    selectedRegionId: _controller.selectedRegionId,
                    onRegionSelected: (reg) => _controller.selectRegion(reg.id),
                    onBubbleTapped: (bubble) => _controller.collectBubble(bubble.id),
                  ),
                ),

                // Layer 2: Slim Top Bar HUD
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: MatchTopBar(
                    state: state,
                    speed: _controller.speed,
                    onSpeedChanged: (s) => _controller.setSpeed(s),
                    onTogglePause: () => _controller.togglePause(),
                  ),
                ),

                // Layer 3: Floating Bottom HUD Bar (Plague Inc. style)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    height: 52,
                    color: AppColors.surface.withValues(alpha: 0.95),
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12),
                    child: Row(
                      children: [
                        // Left: Role Badge & Points
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: isRescuer ? AppColors.primary.withValues(alpha: 0.2) : AppColors.secondary.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            border: Border.all(color: isRescuer ? AppColors.primary : AppColors.secondary),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                AppIcons.forRole(state.role),
                                size: 16,
                                color: isRescuer ? AppColors.primary : AppColors.secondary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isRescuer
                                    ? (isArabic ? 'المنقذ' : (isTurkish ? 'KURTARICI' : 'RESCUER'))
                                    : (isArabic ? 'المارق' : (isTurkish ? 'BAŞIBOŞ YZ' : 'ROGUE AI')),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isRescuer ? AppColors.primary : AppColors.secondary,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(width: AppSizes.space12),

                        // Center: World Overview Capsule (Plague Inc. style)
                        Expanded(
                          child: GestureDetector(
                            onTap: () {
                              if (_controller.selectedRegionId != null) {
                                _controller.selectRegion(null);
                              }
                            },
                            child: Container(
                              height: 38,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.public, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Text(
                                    isArabic ? 'العالم' : (isTurkish ? 'DÜNYA' : 'WORLD'),
                                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.text),
                                  ),
                                  const SizedBox(width: 12),
                                  // Spread bar
                                  Expanded(
                                    child: Row(
                                      children: [
                                        Text(
                                          '${isArabic ? "تغلغل" : "Spread"}: ${vars.lossOfControl.round()}%',
                                          style: const TextStyle(fontSize: 10, color: AppColors.presence, fontWeight: FontWeight.bold),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(2),
                                            child: LinearProgressIndicator(
                                              value: (vars.lossOfControl / 100.0).clamp(0.0, 1.0),
                                              backgroundColor: AppColors.card,
                                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.presence),
                                              minHeight: 4,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          '${isArabic ? "رقابة" : "Oversight"}: ${vars.oversightGlobal.round()}%',
                                          style: const TextStyle(fontSize: 10, color: AppColors.oversight, fontWeight: FontWeight.bold),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(2),
                                            child: LinearProgressIndicator(
                                              value: (vars.oversightGlobal / 100.0).clamp(0.0, 1.0),
                                              backgroundColor: AppColors.card,
                                              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.oversight),
                                              minHeight: 4,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: AppSizes.space12),

                        // AI Advisor Ad Button (If day >= 30) - With AD badge and >= 16dp separation
                        if (state.day >= 30) ...[
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.bubble,
                              side: const BorderSide(color: AppColors.bubble),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            ),
                            icon: const Icon(AppIcons.ads, size: 14),
                            label: const Row(
                              children: [
                                Text('ADVISOR', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
                                SizedBox(width: 4),
                                Text('AD', style: TextStyle(fontSize: 9, color: AppColors.bubble)),
                              ],
                            ),
                            onPressed: () => _controller.applyAdReward('research_boost'),
                          ),
                          const SizedBox(width: AppSizes.adButtonSeparation),
                        ],

                        // Right: Big Abilities / Evolution Button
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isRescuer ? AppColors.primary : AppColors.secondary,
                            foregroundColor: AppColors.sea,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            ),
                          ),
                          icon: const Icon(Icons.hub, size: 16),
                          label: Text(
                            '${isArabic ? "القدرات" : (isTurkish ? "YETENEKLER" : "ABILITIES")} (${state.ownedAbilityIds.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                          onPressed: _openAbilitiesSheet,
                        ),
                      ],
                    ),
                  ),
                ),

                // Layer 4: Floating Docked Region Detail Card (When region selected)
                if (selectedRegion != null)
                  Positioned(
                    bottom: 58,
                    right: Directionality.of(context) == TextDirection.rtl ? null : 12,
                    left: Directionality.of(context) == TextDirection.rtl ? 12 : null,
                    child: RegionDetailSheet(
                      region: selectedRegion,
                      role: state.role,
                      points: state.globalVars.points,
                      actionCooldown: state.cooldowns['purge_node'] ??
                          state.cooldowns['seed_cluster'] ??
                          0,
                      onClose: () => _controller.selectRegion(null),
                      onUseAction: (actId) {
                        _controller.useDirectedAction(
                          abilityId: actId,
                          regionId: selectedRegion.id,
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
