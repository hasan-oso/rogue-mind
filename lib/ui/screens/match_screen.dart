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

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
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
            final selectedRegion = _controller.selectedRegionId != null
                ? state.regions[_controller.selectedRegionId]
                : null;

            return Stack(
              children: [
                Column(
                  children: [
                    // Top Bar
                    MatchTopBar(
                      state: state,
                      speed: _controller.speed,
                      onSpeedChanged: (s) => _controller.setSpeed(s),
                      onTogglePause: () => _controller.togglePause(),
                    ),

                    // Map Area
                    Expanded(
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

                    // Bottom Action Bar
                    Container(
                      height: AppSizes.bottomActionHeight,
                      color: AppColors.surface,
                      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Abilities Button
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.card,
                              foregroundColor: AppColors.text,
                            ),
                            icon: const Icon(Icons.hub, size: AppSizes.iconSmall, color: AppColors.primary),
                            label: Text(
                              'ABILITIES (${state.ownedAbilityIds.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onPressed: _openAbilitiesSheet,
                          ),

                          // AI Advisor Ad Button (If day >= 30)
                          if (state.day >= 30)
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.bubble,
                                side: const BorderSide(color: AppColors.bubble),
                              ),
                              icon: const Icon(AppIcons.ads, size: AppSizes.iconSmall),
                              label: const Row(
                                children: [
                                  Text('ADVISOR', style: TextStyle(fontWeight: FontWeight.bold)),
                                  SizedBox(width: 4),
                                  Text('AD', style: TextStyle(fontSize: 10, color: AppColors.bubble)),
                                ],
                              ),
                              onPressed: () => _controller.applyAdReward('research_boost'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Region Detail Sheet (Overlay when region is selected)
                if (selectedRegion != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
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
