import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/icons.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/audio_service.dart';
import '../../services/match_controller.dart';
import '../../services/progress_service.dart';
import '../widgets/top_bar.dart';
import '../widgets/region_sheet.dart';
import '../widgets/abilities_sheet.dart';
import '../widgets/world_sheet.dart';
import '../widgets/adversary_sheet.dart';
import '../widgets/news_log_sheet.dart';
import '../widgets/news_ticker_bar.dart';
import '../widgets/event_dialog.dart';
import '../widgets/guided_tour.dart';
import '../map/world_map.dart';
import '../map/world_painter.dart';
import 'match_result_screen.dart';

class MatchScreen extends StatefulWidget {
  const MatchScreen({
    super.key,
    required this.scenarioId,
    required this.difficulty,
    this.seed,
    this.controller,
    this.showTutorial,
    this.askStartRegion,
    this.introZoom,
  });

  /// The short zoom on the AI's first region when the match opens; null: on in a real match, off with an injected
  /// controller.
  final bool? introZoom;

  /// Forces the rescuer's "choose your starting region" step on or off; null: asked in a real match of the rescuer (never
  /// with an injected controller, unless a test forces it).
  final bool? askStartRegion;

  /// Forces the guided first match on or off; null: shown on the first match of the player (never in injected-controller
  /// tests).
  final bool? showTutorial;

  final String scenarioId;
  final String difficulty;
  final int? seed;

  /// Tests inject an already initialised controller; the screen then does not own (dispose) it.
  final MatchController? controller;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  late final MatchController _controller;
  late final bool _ownsController;
  bool _dialogOpen = false;
  bool _resultShown = false;
  bool _lossRewardPaid = false;
  GuidedTourController? _tour;
  bool _choosingStart = false;
  bool _tourAfterStart = false;
  String? _pendingBase;
  int _startPrevSpeed = 1;
  OverlayEntry? _tourEntry;
  int _tourPrevSpeed = 1;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ??
        MatchController(
          scenarioId: widget.scenarioId,
          difficulty: widget.difficulty,
          seed: widget.seed,
          ownedLabFeatures: ProgressService.instance.ownedFeatures,
        );
    _controller.addListener(_onControllerUpdate);
    AudioService.instance.startMusic(); // the danger follows once the controller notifies (it may not be initialised yet)
    if (_ownsController) _controller.init();

    // the rescuer chooses a first base before anything else happens; the guided tour waits for that choice
    _choosingStart = (widget.askStartRegion ?? _ownsController) && _controller.canChooseBase;
    if (_choosingStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startPrevSpeed = _controller.speed == 0 ? 1 : _controller.speed;
        _controller.setSpeed(0);
      });
    }
    final wantTour = widget.showTutorial ?? (_ownsController && !ProgressService.instance.tutorialDone);
    if (wantTour) {
      if (_choosingStart) {
        _tourAfterStart = true;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
      }
    }
  }

  void _confirmBase() {
    final id = _pendingBase;
    if (id == null) return;
    if (!_controller.chooseStartRegion(id)) return;
    setState(() {
      _choosingStart = false;
      _pendingBase = null;
    });
    _controller.selectRegion(null);
    if (_tourAfterStart) {
      _tourAfterStart = false;
      _startTour(); // the tour pauses the match itself and restores the speed it finds
    } else {
      _controller.setSpeed(_startPrevSpeed);
    }
  }

  /// G10c: the guided first match. The match is paused while it runs; skipping or finishing marks it done for good.
  void _startTour() {
    if (!mounted || _tour != null) return;
    _tourPrevSpeed = _controller.speed == 0 ? 1 : _controller.speed;
    _controller.setSpeed(0);
    final tour = GuidedTourController(
      onFinished: (skipped) {
        ProgressService.instance.setTutorialDone();
        _tourEntry?.remove();
        _tourEntry = null;
        if (mounted && !_controller.isFinished) _controller.setSpeed(_tourPrevSpeed);
      },
      onEnterStep: (step) {
        // the ability step needs the bottom bar: close the region sheet that the previous steps opened
        if (step.id == 'ability' && Navigator.of(context).canPop()) Navigator.of(context).pop();
        // the "action" step talks about the region sheet: open one if the player skipped the tap
        if (step.id == 'action' && _controller.selectedRegionId == null && _controller.state.regions.isNotEmpty) {
          _openRegionSheet(_controller.state.regions.keys.first);
        }
      },
    );
    _tour = tour;
    _tourEntry = OverlayEntry(
      builder: (_) => GuidedTourOverlay(tour: tour, rescuer: _controller.isRescuer, anchor: context),
    );
    Overlay.of(context, rootOverlay: true).insert(_tourEntry!);
    tour.begin();
  }

  @override
  void dispose() {
    _tourEntry?.remove();
    _tourEntry = null;
    _tour?.dispose();
    _controller.removeListener(_onControllerUpdate);
    AudioService.instance.stopMusic();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (!mounted) return;
    AudioService.instance.setDangerFromProgress(_controller.opponentProgress);

    // G10f: windows only for decisions (events with choices) and for the end of the match; news is in the news bar.
    final ev = _controller.pendingEvent;
    if (ev != null && !_dialogOpen) {
      _dialogOpen = true;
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
            adHookEnabled: ev['adHook'] != null && _controller.adBlock(ev['adHook'] as String) == null,
            onAdHook: () => _controller.watchAdFor(ev['adHook'] as String),
          ),
        ).then((_) => _dialogOpen = false);
      });
    }

    // Check for match finish: the result is pushed over the match, so a second chance can resume the same match
    if (_controller.isFinished && !_resultShown) {
      _resultShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final ending = _controller.endingId ?? 'win';
        final isLoss = ending != 'win' && ending != 'narrowWin';
        final resume = await Navigator.of(context).push<bool>(
          MaterialPageRoute<bool>(
            builder: (_) => MatchResultScreen(
              scenarioId: widget.scenarioId,
              difficulty: widget.difficulty,
              endingId: ending,
              finalState: _controller.state,
              controller: _controller,
              // a second chance that ends in another loss must not pay the loss reward twice
              rewardsAlreadyGranted: _lossRewardPaid && isLoss,
            ),
          ),
        );
        if (isLoss) _lossRewardPaid = true;
        if (!mounted) return;
        if (resume == true) {
          _resultShown = false; // the engine reopened the match: keep playing
        } else {
          Navigator.of(context).pop();
        }
      });
    }
  }

  void _openFullScreen(Widget Function() build) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useSafeArea: false,
      builder: (ctx) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => build(),
      ),
    );
  }

  void _openAbilitiesSheet() {
    final abilities = GameRepository.instance.abilitiesForRole(_controller.state.role);
    _openFullScreen(
      () => AbilitiesSheet(
        role: _controller.state.role,
        abilities: abilities,
        ownedAbilities: _controller.state.ownedAbilityIds,
        points: _controller.state.globalVars.points,
        onBuyAbility: (id) => _controller.buyAbility(id),
      ),
    );
  }

  void _openWorldSheet() => _openFullScreen(() => WorldSheet(controller: _controller));

  void _openAdversarySheet() => _openFullScreen(
        () => AdversarySheet(
          controller: _controller,
          adEnabled: _controller.adBlock('delay_opponent') == null,
          onWatchAd: () => _controller.watchAdFor('delay_opponent'),
        ),
      );

  void _openNewsLog() => _openFullScreen(() => NewsLogSheet(controller: _controller));

  /// Region bottom sheet (A13 item 4): opens on tap, follows the controller's selection, clears it on close.
  void _openRegionSheet(String regionId) {
    if (_choosingStart) {
      // choosing the first base: the tap marks the region, the card asks to confirm (no region sheet yet)
      _controller.selectRegion(regionId);
      setState(() => _pendingBase = regionId);
      return;
    }
    _controller.selectRegion(regionId);
    _tour?.regionTapped();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.72),
      builder: (ctx) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) {
          final state = _controller.state;
          final id = _controller.selectedRegionId;
          final region = id == null ? null : state.regions[id];
          if (region == null) return const SizedBox.shrink();
          final neighbors = <RegionState>[
            for (final n in _controller.neighborsOf(region.id))
              if (state.regions[n] != null) state.regions[n]!,
          ];
          return RegionSheet(
            region: region,
            role: state.role,
            status: _controller.regionStatus(region),
            actions: _controller.localActionsFor(region),
            neighbors: neighbors,
            airClosed: _controller.isAirportClosed(region),
            seaClosed: _controller.isSeaportClosed(region),
            borderClosed: _controller.isBorderClosed(region),
            onClose: () => Navigator.of(ctx).pop(),
            onPerform: (o) => _controller.performOption(o, regionId: region.id),
            onSelectNeighbor: (r) => _controller.selectRegion(r.id),
          );
        },
      ),
    ).whenComplete(() => _controller.selectRegion(null));
  }

  Widget _bottomButton({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Key? key,
  }) {
    return Expanded(
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            border: Border.all(color: color.withValues(alpha: 0.7), width: 1.5),
          ),
          child: Row(
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.text),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 11, color: color, fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = GameRepository.instance;
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);

    // G10 immersive: the map is full-bleed (under the camera cut-out); only the bars with buttons keep to the safe area.
    final inset = MediaQuery.paddingOf(context);
    const barHeight = 56.0;

    return Scaffold(
      body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final state = _controller.state;
            final isRescuer = state.role == 'rescuer';
            final themeAccent = isRescuer ? AppColors.primary : AppColors.secondary;

            return Stack(
              children: [
                // Layer 1: the world map, always on screen
                Positioned.fill(
                  child: WorldMapWidget(
                    regions: state.regions.values.toList(),
                    worldData: repo.regionsRaw,
                    networkData: repo.networkRaw.isEmpty ? null : repo.networkRaw,
                    role: state.role,
                    bubbles: state.bubbles,
                    selectedRegionId: _controller.selectedRegionId,
                    onRegionSelected: (reg) => _openRegionSheet(reg.id),
                    onBubbleTapped: (bubble) => _controller.collectBubble(bubble.id),
                    focusRegionId: (widget.introZoom ?? _ownsController) ? _controller.focus?.regionId : null,
                    focusToken: (widget.introZoom ?? _ownsController) ? (_controller.focus?.token ?? 0) : 0,
                    statuses: _controller.regionStatusIndex,
                    rings: [
                      for (final f in _controller.activeFlashes) MapRing(f.regionId, f.kind, state.day - f.day),
                    ],
                  ),
                ),

                // Layer 2: top bar (points, adversary bar, containment bar, day/240, speed)
                PositionedDirectional(
                  top: 0,
                  start: 0,
                  end: 0,
                  child: SafeArea(
                    bottom: false,
                    child: MatchTopBar(
                      key: const Key('match_top_bar'),
                      undetected: _controller.adversaryUndetected,
                      state: state,
                      speed: _controller.speed,
                      ownProgress: _controller.ownProgress,
                      opponentProgress: _controller.opponentProgress,
                      onSpeedChanged: (s) => _controller.setSpeed(s),
                      onTogglePause: () => _controller.togglePause(),
                    ),
                  ),
                ),

                // Choosing the first base (rescuer, day 0): a card under the top bar asks for a region and a confirmation
                if (_choosingStart)
                  Positioned(
                    top: inset.top + 52,
                    left: inset.left + AppSizes.space16,
                    right: inset.right + AppSizes.space16,
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: _StartChoiceCard(
                        title: l.startChooseTitle,
                        hint: l.startChooseHint,
                        pending: _pendingBase == null
                            ? null
                            : RegionSheet.regionName(state.regions[_pendingBase!]!, Localizations.localeOf(context).languageCode),
                        confirmLabel: _pendingBase == null
                            ? null
                            : l.startChooseConfirm(
                                RegionSheet.regionName(state.regions[_pendingBase!]!, Localizations.localeOf(context).languageCode),
                              ),
                        onConfirm: _confirmBase,
                      ),
                    ),
                  ),

                // Layer 3: news ticker under the map; a tap opens the news log
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: barHeight + inset.bottom,
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: NewsTickerBar(key: const Key('btn_newslog'), controller: _controller, onTap: _openNewsLog),
                  ),
                ),

                // Layer 4: bottom bar with three large buttons: abilities / world / adversary
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 0,
                  child: Container(
                    height: barHeight + inset.bottom,
                    color: AppColors.surface.withValues(alpha: 0.95),
                    padding: EdgeInsets.only(
                      left: AppSizes.space12 + inset.left,
                      right: AppSizes.space12 + inset.right,
                      top: 4,
                      bottom: 4 + inset.bottom,
                    ),
                    child: Row(
                      children: [
                        _bottomButton(
                          key: const Key('btn_abilities'),
                          icon: Icons.hub,
                          color: themeAccent,
                          title: l.matchBtnAbilities(nf.n(state.ownedAbilityIds.length)),
                          subtitle: nf.n(state.globalVars.points),
                          onTap: _openAbilitiesSheet,
                        ),
                        const SizedBox(width: AppSizes.space12),
                        _bottomButton(
                          key: const Key('btn_world'),
                          icon: Icons.public,
                          color: AppColors.primary,
                          title: l.matchBtnWorld,
                          subtitle: l.matchBtnProgressPair(nf.pct(_controller.ownProgress), nf.pct(_controller.opponentProgress)),
                          onTap: _openWorldSheet,
                        ),
                        const SizedBox(width: AppSizes.space12),
                        _bottomButton(
                          key: const Key('btn_adversary'),
                          icon: Icons.shield_moon,
                          color: AppColors.presence,
                          title: l.matchBtnAdversary,
                          subtitle: nf.pct(_controller.opponentProgress),
                          onTap: _openAdversarySheet,
                        ),

                        // Optional advisor ad (from day 30), >= 16 dp from the navigation buttons, clearly marked AD
                        if (state.day >= 30) ...[
                          const SizedBox(width: AppSizes.adButtonSeparation),
                          OutlinedButton.icon(
                            key: const Key('btn_advisor'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.bubble,
                              side: const BorderSide(color: AppColors.bubble),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              minimumSize: const Size(0, AppSizes.minTouch),
                            ),
                            icon: const Icon(AppIcons.ads, size: 14),
                            label: Row(
                              children: [
                                Text(l.matchAdvisorBtn, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10)),
                                const SizedBox(width: 4),
                                Text(l.matchAdBadge, style: const TextStyle(fontSize: 9, color: AppColors.bubble)),
                              ],
                            ),
                            onPressed: _controller.adBlock('advisor') == null ? () => _controller.watchAdFor('advisor') : null,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
    );
  }
}

/// "Choose your starting region" card of the rescuer (day 0): the hint, then the tapped region and a confirm button.
class _StartChoiceCard extends StatelessWidget {
  const _StartChoiceCard({
    required this.title,
    required this.hint,
    required this.pending,
    required this.confirmLabel,
    required this.onConfirm,
  });

  final String title;
  final String hint;
  final String? pending;
  final String? confirmLabel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    return Material(
      key: const Key('start_choice_card'),
      color: AppColors.surfaceElevated,
      elevation: 8,
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 460),
        padding: const EdgeInsets.all(AppSizes.space12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.7)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: AppSizes.fontBodyLarge, fontWeight: FontWeight.bold, color: AppColors.text),
            ),
            const SizedBox(height: AppSizes.space4),
            Text(hint, style: const TextStyle(fontSize: AppSizes.fontBodySmall, color: AppColors.textSecondary, height: 1.4)),
            if (confirmLabel != null) ...[
              const SizedBox(height: AppSizes.space8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton(
                  key: const Key('start_choice_confirm'),
                  onPressed: onConfirm,
                  child: Text(confirmLabel!),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
