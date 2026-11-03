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
import '../widgets/world_data_sheet.dart';
import '../widgets/cure_research_sheet.dart';
import '../widgets/news_ticker_bar.dart';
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
      showInfoEvents: ProgressService.instance.showInfoEvents,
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

    // A15: one event window at a time - a decision (with choices) or a news window (OK only)
    final ev = _controller.pendingEvent ?? _controller.infoEvent;
    if (ev != null && !_dialogOpen) {
      _dialogOpen = true;
      final isDecision = ev == _controller.pendingEvent;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (ctx) => EventDialog(
            eventData: ev,
            points: _controller.state.globalVars.points,
            onChoose: (idx) {
              Navigator.of(ctx).pop();
              _dialogOpen = false;
              _controller.chooseEventChoice(ev['id'] as String, idx);
            },
            onAcknowledge: () {
              Navigator.of(ctx).pop();
              _dialogOpen = false;
              _controller.dismissInfoEvent();
            },
            onAdHook: () {
              Navigator.of(ctx).pop();
              _dialogOpen = false;
              _controller.applyAdReward(ev['adHook'] as String);
              if (!isDecision) _controller.dismissInfoEvent();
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
            infectivity: _controller.globalInfectivity,
            severity: _controller.globalSeverity,
            lethality: _controller.globalLethality,
            onBuyAbility: (id) => _controller.buyAbility(id),
          );
        },
      ),
    );
  }

  void _openWorldDataSheet() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useSafeArea: false,
      builder: (ctx) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return WorldDataSheet(controller: _controller);
        },
      ),
    );
  }

  void _openCureResearchSheet() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useSafeArea: false,
      builder: (ctx) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          return CureResearchSheet(controller: _controller);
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
            final isRescuer = state.role == 'rescuer';
            final themeAccent = isRescuer ? AppColors.primary : AppColors.secondary;
            final selectedRegion = _controller.selectedRegionId != null
                ? state.regions[_controller.selectedRegionId]
                : null;

            final totalPop = _controller.totalWorldPopulation;
            final infectedPct = totalPop > 0 ? (_controller.totalInfectedPopulation / totalPop).clamp(0.0, 1.0) : 0.0;
            final curePct = _controller.cureProgress;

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

                // Layer 3: Dynamic News Ticker Ribbon (Plague Inc. style)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 52,
                  child: NewsTickerBar(controller: _controller),
                ),

                // Layer 4: Floating 3-Button Bottom HUD Bar (Plague Inc. style)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Container(
                    height: 52,
                    color: AppColors.surface.withValues(alpha: 0.95),
                    padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: 6),
                    child: Row(
                      children: [
                        // Button 1: Evolutions & Abilities
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: themeAccent,
                            foregroundColor: AppColors.sea,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            ),
                          ),
                          icon: const Icon(Icons.hub, size: 16),
                          label: Text(
                            '${isArabic ? "التطوير والسمات" : (isTurkish ? "GELİŞİM" : "EVOLUTIONS")} (${state.ownedAbilityIds.length})',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                          ),
                          onPressed: _openAbilitiesSheet,
                        ),

                        const SizedBox(width: AppSizes.space12),

                        // Button 2: World Data & SIR Simulation
                        Expanded(
                          child: InkWell(
                            onTap: _openWorldDataSheet,
                            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                border: Border.all(color: AppColors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.public, size: 16, color: AppColors.primary),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          isArabic ? 'بيانات العالم (SIR)' : (isTurkish ? 'DÜNYA VERİSİ' : 'WORLD DATA'),
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.text),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${(isArabic ? "المصابون" : "Infected")}: ${(infectedPct * 100).toStringAsFixed(1)}%',
                                          style: const TextStyle(fontSize: 9, color: AppColors.presence, fontWeight: FontWeight.w600),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.show_chart, size: 14, color: AppColors.textSecondary),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: AppSizes.space12),

                        // Button 3: Cure & Containment Lab
                        Expanded(
                          child: InkWell(
                            onTap: _openCureResearchSheet,
                            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 10),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceElevated,
                                borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                                border: Border.all(color: AppColors.oversight.withValues(alpha: 0.6)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.science, size: 16, color: AppColors.oversight),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          isArabic ? 'أبحاث اللقاح' : (isTurkish ? 'AŞI LAB' : 'CURE LAB'),
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppColors.text),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          '${(isArabic ? "الإنجاز" : "Progress")}: ${(curePct * 100).toStringAsFixed(1)}%',
                                          style: const TextStyle(fontSize: 9, color: AppColors.oversight, fontWeight: FontWeight.w600),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.arrow_forward_ios, size: 12, color: AppColors.textSecondary),
                                ],
                              ),
                            ),
                          ),
                        ),

                        // Advisor Ad Button (If day >= 30) - With AD badge and >= 16dp separation
                        if (state.day >= 30) ...[
                          const SizedBox(width: AppSizes.adButtonSeparation),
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
                        ],
                      ],
                    ),
                  ),
                ),

                // Layer 5: Floating Docked Region Detail Card (When region selected)
                if (selectedRegion != null)
                  Positioned(
                    bottom: 84,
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
