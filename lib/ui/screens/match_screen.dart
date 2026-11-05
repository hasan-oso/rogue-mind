import 'dart:async';
import 'package:engine/engine.dart';
import 'package:flutter/material.dart';
import '../../ads/result_leave.dart';
import '../widgets/hook_ad_button.dart';
import '../../ads/banner_slot.dart';
import '../../core/sizes.dart';
import '../../core/theme.dart';
import '../../core/num_format.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/game_repository.dart';
import '../../services/audio_service.dart';
import '../../services/match_controller.dart';
import '../../services/match_save.dart';
import '../../services/new_game_config.dart';
import '../../services/region_edge.dart';
import '../../services/progress_service.dart';
import '../widgets/top_bar.dart';
import 'ai_screen.dart';
import 'control_screen.dart';
import 'rescuer_world_screen.dart';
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
    this.learn = false,
    this.learnLesson = LearnLesson.ai,
    this.askStartRegion,
    this.introZoom,
    this.setup,
    this.startSequence,
    this.resume,
  });

  /// A saved match to continue (menu: continue match).
  final MatchSave? resume;

  /// The choices of the start sequence of a free-play match (null for scenarios and injected-controller tests).
  final NewGameConfig? setup;

  /// Forces the free-play start sequence (welcome window, then the country choice) on or off; null: on in a real free-play
  /// match, off with an injected controller.
  final bool? startSequence;

  /// The short zoom on the AI's first region when the match opens; null: on in a real match, off with an injected
  /// controller.
  final bool? introZoom;

  /// Forces the rescuer's "choose your starting region" step on or off; null: asked in a real match of the rescuer (never
  /// with an injected controller, unless a test forces it).
  final bool? askStartRegion;

  /// "Learn" (G11f): the guided match - nine hints that follow the real screens; it costs no energy, is not saved, and its
  /// result gives no research or unlocks.
  final bool learn;

  /// Which lesson a [learn] match teaches (G11n): the AI's (nine hints, the player does everything) or the rescuer's (nine hints
  /// that open the screens themselves on a seeded free_rescuer match, see [RescuerLesson]).
  final LearnLesson learnLesson;

  final String scenarioId;
  final String difficulty;
  final int? seed;

  /// Tests inject an already initialised controller; the screen then does not own (dispose) it.
  final MatchController? controller;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> with WidgetsBindingObserver {
  late final MatchController _controller;
  late final bool _ownsController;
  bool _dialogOpen = false;
  bool _resultShown = false;
  bool _continuePressed = false; // the result's Continue was pressed (D33: the only exit that may show an interstitial)
  bool _replayPending = false; // the result's "play again" was pressed and the energy paid
  bool _lossRewardPaid = false;
  GuidedTourController? _tour;
  bool _choosingStart = false;
  bool _tourAfterStart = false;
  String? _pendingBase;
  int _startPrevSpeed = 1;
  OverlayEntry? _tourEntry;
  int _tourPrevSpeed = 1;
  // the rescuer's lesson (G11n): the tab shared with the screen it opened, which screen it opened, and whether it is running days
  final ValueNotifier<int> _lessonTab = ValueNotifier<int>(0);
  String? _lessonScreen;
  int _lessonScreenToken = 0;
  bool _fastForwarding = false;
  bool _sequence = false; // the free-play start sequence is still running (empty map, welcome, country)
  List<RegionState>? _hiddenRegions;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    ResultLeaveAds.matchOpened();
    WidgetsBinding.instance.addObserver(this);
    _controller = widget.controller ??
        MatchController(
          scenarioId: widget.scenarioId,
          difficulty: widget.difficulty,
          seed: widget.seed,
          ownedLabFeatures: ProgressService.instance.ownedFeatures,
          config: widget.resume?.config ?? widget.setup,
          resumeFrom: widget.resume,
          learn: widget.learn,
        );
    _controller.addListener(_onControllerUpdate);
    // a decision or a window that was already pending when the screen opened (a resumed match) shows without waiting for a tick
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _onControllerUpdate();
    });
    AudioService.instance.startMusic(); // the danger follows once the controller notifies (it may not be initialised yet)
    if (_ownsController) _controller.init();
    // the rescuer's lesson starts from a fixed base: nothing to choose, so every step finds what it points at
    if (widget.learn && widget.learnLesson == LearnLesson.rescuer && _controller.canChooseBase) {
      _controller.chooseStartRegion(RescuerLesson.baseRegionId);
    }

    // free play (G11c): empty map -> welcome window -> choose the country -> start; the guided tour is gone from free play
    _sequence = (widget.startSequence ?? (_ownsController && _controller.isFree)) && _controller.canChooseBase;
    if (_sequence) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startPrevSpeed = _controller.speed == 0 ? 1 : _controller.speed;
        _controller.setSpeed(0);
        _showWelcome();
      });
    }

    // the rescuer chooses a first base before anything else happens; the guided tour waits for that choice
    _choosingStart = !_sequence && (widget.askStartRegion ?? _ownsController) && _controller.canChooseBase;
    if (_choosingStart) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _startPrevSpeed = _controller.speed == 0 ? 1 : _controller.speed;
        _controller.setSpeed(0);
      });
    }
    if (widget.learn) {
      if (_choosingStart || _sequence) {
        _tourAfterStart = true;
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) => _startTour());
      }
    }
  }

  bool _infoOpen = false;
  bool _reportOpen = false;

  /// The intelligence report window (G11j): the countries the ad uncovered and what was found in each; closing it takes the
  /// player back to the map, which zooms on them.
  void _showReport(RewardReport report) {
    final l = AppLocalizations.of(context);
    final nf = NumFmt.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final lines = <String>[];
    for (final id in report.regionIds) {
      final r = _controller.state.regions[id];
      if (r == null) continue;
      final name = MatchController.regionNameFor(id, lang);
      lines.add(r.aiPresence > 0 ? l.intelLine(name, nf.n(r.aiPresence), nf.n(r.oversight)) : l.intelClean(name));
    }
    final prev = _controller.speed == 0 ? 1 : _controller.speed;
    _controller.setSpeed(0);
    _openFullScreen(
      () => _ReportCard(
        title: l.intelTitle,
        lines: lines,
        okLabel: l.setupOk,
        onOk: () {
          // back to the map: every window over it closes, then the map zooms on the uncovered countries
          Navigator.of(context).popUntil((r) => r is PageRoute);
          _controller.dismissReport();
          _controller.focusOn(report.regionIds);
        },
      ),
      onClosed: () {
        _reportOpen = false;
        if (!mounted) return;
        if (_controller.pendingReport != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _onControllerUpdate();
          });
        } else if (!_controller.isFinished && !_choosingStart && !_sequence) {
          _controller.setSpeed(prev);
        }
      },
    );
  }
  int? _infoPrevSpeed;

  /// The first-breach and discovery windows (windows 2 and 3 of docs/G11_SPEC.md 3.4), opened with the same helper as the others.
  void _showInfoWindow(InfoWindow info) {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final prev = _infoPrevSpeed ?? (_controller.speed == 0 ? 1 : _controller.speed);
    _infoPrevSpeed = prev; // kept across a queue of windows: the speed of before the first one comes back after the last
    _controller.setSpeed(0);
    final first = info.id == InfoWindow.firstBreach;
    final strike = info.id.startsWith(InfoWindow.strikePrefix);
    String text(Map<String, dynamic>? m) => ((m?[lang] ?? m?['en']) as String?) ?? '';
    final body = first || strike ? text(info.body) : (_controller.isRescuer ? l.windowDiscoveryRescuer : l.windowDiscoveryRogue);
    _openFullScreen(
      () => _WelcomeCard(
        cardKey: Key('info_window_${info.id}'),
        okKey: Key('info_ok_${info.id}'),
        title: strike ? text(info.title) : (first ? l.windowFirstBreachTitle : l.windowDiscoveryTitle),
        body: body,
        okLabel: l.setupOk,
        onOk: () {
          Navigator.of(context).pop();
          _controller.dismissInfo();
        },
      ),
      onClosed: () {
        _infoOpen = false;
        if (!mounted) return;
        if (_controller.pendingInfo != null) {
          // the next window of the queue (the discovery after the first breach) opens now, without the clock running in between
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _onControllerUpdate();
          });
        } else if (!_controller.isFinished && !_choosingStart && !_sequence) {
          _controller.setSpeed(_infoPrevSpeed ?? prev);
          _infoPrevSpeed = null;
        }
      },
    );
  }

  /// The welcome window (the first of the five windows of docs/G11_SPEC.md 3.4): one sentence about the mission by role and
  /// type, then the country choice starts.
  void _showWelcome() {
    if (!mounted) return;
    _openFullScreen(
      () => _WelcomeCard(
        title: AppLocalizations.of(context).setupWelcomeTitle,
        body: _welcomeText(),
        okLabel: AppLocalizations.of(context).setupOk,
        onOk: () {
          Navigator.of(context).pop();
          if (!mounted) return;
          setState(() => _choosingStart = true);
        },
      ),
    );
  }

  String _welcomeText() {
    final l = AppLocalizations.of(context);
    final lang = Localizations.localeOf(context).languageCode;
    final name = _controller.aiName;
    if (_controller.isRescuer) return l.setupWelcomeRescuer(name);
    final type = _controller.aiTypeData;
    final typeName = type == null ? '' : ((type['name'] as Map)[lang] ?? (type['name'] as Map)['en']).toString();
    return l.setupWelcomeRogue(name, typeName);
  }

  void _confirmBase() {
    final id = _pendingBase;
    if (id == null) return;
    if (!_controller.chooseStartRegion(id)) return;
    _sequence = false;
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

  /// "Learn": the guided match. The match is paused while a step is showing; skipping or finishing resumes it (the rescuer's
  /// lesson leaves to the menu when it is finished).
  void _startTour() {
    if (!mounted || _tour != null) return;
    _tourPrevSpeed = _controller.speed == 0 ? 1 : _controller.speed;
    _controller.setSpeed(0);
    final rescuerLesson = widget.learnLesson == LearnLesson.rescuer;
    final tour = GuidedTourController(
      steps: rescuerLesson ? kRescuerTourSteps : kTourSteps,
      onFinished: (skipped) {
        _tourEntry?.remove();
        _tourEntry = null;
        _lessonTab.removeListener(_lessonTabChanged);
        if (rescuerLesson) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            // the end of the lesson leaves to the menu; skipping lands on the map of the same match
            if (skipped) {
              Navigator.of(context).popUntil((r) => r is PageRoute);
            } else {
              Navigator.of(context).popUntil((r) => r.isFirst);
            }
          });
          WidgetsBinding.instance.ensureVisualUpdate();
          if (!skipped) return;
        }
        if (mounted && !_controller.isFinished) _controller.setSpeed(_tourPrevSpeed);
      },
      onEnterStep: (step) {
        if (rescuerLesson) {
          // after the frame: a step can begin from inside a drop or a tap, with a screen to close or to open
          WidgetsBinding.instance.addPostFrameCallback((_) => _enterRescuerStep(step));
          WidgetsBinding.instance.ensureVisualUpdate();
          return;
        }
        // the AI button step needs the bottom bar: close the region sheet that the previous steps opened
        if (step.id == 'ai_button' && Navigator.of(context).canPop()) Navigator.of(context).pop();
        // the "state of the country" step talks about the region sheet: open one if the player skipped the tap
        if (step.id == 'region_sheet' && _controller.selectedRegionId == null && _controller.state.regions.isNotEmpty) {
          _openRegionSheet(_controller.state.regions.keys.first);
        }
      },
    );
    _tour = tour;
    if (rescuerLesson) _lessonTab.addListener(_lessonTabChanged);
    _insertTour();
    tour.begin();
  }

  void _lessonTabChanged() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _tour?.refresh());
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  bool get _lessonRunning => _tour != null && !_tour!.finished && _tour!.isRescuerLesson;

  /// A step of the rescuer's lesson begins: the screen it talks about opens (or everything closes), and the steps that need
  /// something to have happened make it happen.
  void _enterRescuerStep(TourStep step) {
    if (!mounted || _tour == null || _tour!.finished || _tour!.step.id != step.id) return;
    _showLessonScreen(step);
    switch (step.id) {
      case 'r_unknown': // l10n-ok: step id
        final unknown = _controller.state.regions.values.where((r) => !r.isRevealed).firstOrNull;
        if (unknown != null) _openRegionSheet(unknown.id);
      case 'r_result': // l10n-ok: step id
        _resolveInvestigation(_tour!);
    }
  }

  /// Opens the control or the world screen of the step on its tab (or switches the tab when it is already open), or closes every
  /// screen and sheet over the map.
  void _showLessonScreen(TourStep step) {
    if (step.screen == TourScreen.keep) return;
    final want = switch (step.screen) { TourScreen.control => 'control', TourScreen.world => 'world', _ => null }; // l10n-ok: screen ids
    if (want != null && _lessonScreen == want) {
      _lessonTab.value = step.tab;
      return;
    }
    Navigator.of(context).popUntil((r) => r is PageRoute);
    _lessonScreen = null;
    if (want == null) return;
    _lessonTab.value = step.tab;
    final token = ++_lessonScreenToken;
    _lessonScreen = want;
    void closed() {
      if (_lessonScreenToken == token) _lessonScreen = null;
    }

    if (want == 'control') {
      _openFullScreen(() => ControlScreen(controller: _controller, tabNotifier: _lessonTab, onClose: () => Navigator.of(context).pop()), onClosed: closed);
    } else {
      _openFullScreen(() => RescuerWorldScreen(controller: _controller, tabNotifier: _lessonTab, onClose: () => Navigator.of(context).pop()), onClosed: closed);
    }
  }

  /// "The result of an investigation": the days of the mission pass (a team is sent by the lesson when the player skipped the
  /// step), then the map zooms on the country that is now known.
  void _resolveInvestigation(GuidedTourController tour) {
    final c = _controller;
    _fastForwarding = true;
    try {
      if (c.teams.every((t) => t.isIdle)) {
        final unknown = c.state.regions.values.where((r) => !r.isRevealed).toList()..sort((a, b) => (c.teamDays(a.id) ?? 0).compareTo(c.teamDays(b.id) ?? 0));
        if (unknown.isNotEmpty) c.sendTeam(c.teams.first.id, unknown.first.id);
      }
      tour.teamTargetId ??= c.teams.where((t) => !t.isIdle).firstOrNull?.targetId;
      tour.teamDays = c.runUntilTeamsIdle();
    } finally {
      _fastForwarding = false;
    }
    final target = tour.teamTargetId;
    if (target != null) c.focusOn([target]);
    tour.refresh();
  }

  /// (Re)inserts the tour overlay on top of everything: a screen opened after it (the AI screen) would otherwise cover it.
  void _insertTour() {
    final tour = _tour;
    if (tour == null || tour.finished || !mounted) return;
    _tourEntry?.remove();
    _tourEntry = OverlayEntry(builder: (_) => GuidedTourOverlay(tour: tour, anchor: context));
    Overlay.of(context, rootOverlay: true).insert(_tourEntry!);
  }

  /// After a screen opened or closed: the tour goes back on top and looks again for the widget it highlights.
  void _raiseTour() {
    if (_tour == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _insertTour();
      WidgetsBinding.instance.addPostFrameCallback((_) => _tour?.refresh());
    });
  }

  /// Leaving the app: the match stops by itself and is saved (docs/G11_SPEC.md 3.2).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (!_controller.isFinished) {
      _controller.setSpeed(0);
      unawaited(_controller.saveNow());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_ownsController && !_controller.isFinished) unawaited(_controller.saveNow());
    _tourEntry?.remove();
    _tourEntry = null;
    _tour?.dispose();
    _lessonTab.dispose();
    _controller.removeListener(_onControllerUpdate);
    ResultLeaveAds.matchClosed();
    AudioService.instance.stopMusic();
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (!mounted) return;
    AudioService.instance.setDangerFromProgress(_controller.opponentProgress);
    if (_fastForwarding) return; // the rescuer's lesson is running days: no window opens for them

    // the rescuer's lesson: a team was sent (dragged onto a country or Send) while the step waited for it
    final lesson = _tour;
    if (lesson != null && !lesson.finished && lesson.step.wait == TourWait.teamSent) {
      final busy = _controller.teams.where((t) => !t.isIdle).firstOrNull;
      if (busy != null) lesson.teamSent(busy.targetId);
    }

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
            pointsScale: _controller.pointsScale,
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

    // G11i: the info windows of free play (first breach, discovery): one at a time, the clock waits for the answer
    final info = _controller.pendingInfo;
    if (info != null && !_infoOpen && !_dialogOpen && !_controller.isFinished && !_sequence && !_choosingStart && !_lessonRunning) {
      _infoOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showInfoWindow(info);
      });
    }

    // G11j: the report of a paid reward (the intelligence report lists the countries it uncovered)
    final report = _controller.pendingReport;
    if (report != null && !_reportOpen && !_dialogOpen && !_controller.isFinished) {
      _reportOpen = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showReport(report);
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
              learn: widget.learn,
              aiName: _controller.aiName,
              onReplay: widget.learn
                  ? null
                  : () {
                      if (!ProgressService.instance.consumeEnergy()) return false;
                      _replayPending = true;
                      return true;
                    },
              onContinue: () => _continuePressed = true,
            ),
          ),
        );
        if (isLoss) _lossRewardPaid = true;
        if (!mounted) return;
        if (resume == true) {
          _resultShown = false; // the engine reopened the match: keep playing
        } else if (_replayPending) {
          unawaited(MatchSaveStore.clear());
          // G11i: the stack is emptied down to the menu (a window left open under the result must not stay behind)
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute<void>(
              builder: (_) => MatchScreen(scenarioId: widget.scenarioId, difficulty: widget.difficulty, setup: _controller.config),
            ),
            (r) => r.isFirst,
          );
        } else {
          // G11i: Home goes straight to the menu: every route above it (the match, an open decision window) is removed
          Navigator.of(context).popUntil((r) => r.isFirst);
          if (_continuePressed && !widget.learn) unawaited(ResultLeaveAds.afterResult()); // D33: the interstitial, if allowed
        }
      });
    }
  }

  void _openFullScreen(Widget Function() build, {VoidCallback? onClosed}) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      useSafeArea: false,
      builder: (ctx) => ListenableBuilder(
        listenable: _controller,
        builder: (context, _) => build(),
      ),
    ).then((_) {
      onClosed?.call();
      _raiseTour();
    });
    _raiseTour();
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

  /// A locked speed was tapped: x2 by an ad, x4 by a second ad once x2 is open (placements 1 and 2).
  Future<void> _unlockSpeed(int speed) async {
    final target = speed == 4 && !_controller.isSpeedUnlocked(2) ? 2 : speed;
    final outcome = await _controller.watchAdFor('speed_x$target');
    if (outcome == AdWatchOutcome.granted && mounted) _controller.setSpeed(target);
  }

  /// The pause menu (docs/G11_SPEC.md 3.2): continue / restart the match / home. Opened by the back button; the clock
  /// stands still while it is open and the match is saved.
  void _openPauseMenu() {
    if (_controller.isFinished) return;
    final prev = _controller.speed == 0 ? 1 : _controller.speed;
    _controller.setSpeed(0);
    unawaited(_controller.saveNow());
    _openFullScreen(
      () {
        final l = AppLocalizations.of(context);
        void resume() {
          Navigator.of(context).pop();
          if (mounted && !_controller.isFinished && !_choosingStart && !_sequence) _controller.setSpeed(prev);
        }

        return _PauseCard(
          title: l.pauseTitle,
          note: l.pauseSaved,
          continueLabel: l.pauseContinue,
          restartLabel: l.pauseRestart,
          homeLabel: l.pauseHome,
          onContinue: resume,
          restartEnabled: widget.learn || ProgressService.instance.energy.canStart(DateTime.now()),
          onRestart: () {
            // a new match costs energy like any other (Learn is free)
            if (!widget.learn && !ProgressService.instance.consumeEnergy()) return;
            final nav = Navigator.of(context);
            unawaited(MatchSaveStore.clear());
            nav.pushAndRemoveUntil(
              MaterialPageRoute<void>(
                builder: (_) => MatchScreen(scenarioId: widget.scenarioId, difficulty: widget.difficulty, setup: _controller.config, learn: widget.learn),
              ),
              (r) => r.isFirst,
            );
          },
          onHome: () {
            unawaited(_controller.saveNow());
            Navigator.of(context).popUntil((r) => r.isFirst);
          },
        );
      },
    );
  }

  void _openControlScreen() => _openFullScreen(() => ControlScreen(controller: _controller, tabNotifier: _lessonRunning ? _lessonTab : null, onClose: () => Navigator.of(context).pop()));

  void _openAiScreen() {
    _openFullScreen(() => AiScreen(controller: _controller, onClose: () => Navigator.of(context).pop()), onClosed: () => _tour?.aiClosed());
    _tour?.aiOpened();
  }

  void _openWorldSheet() => _controller.isFreeRescuer ? _openFullScreen(() => RescuerWorldScreen(controller: _controller, tabNotifier: _lessonRunning ? _lessonTab : null, onClose: () => Navigator.of(context).pop())) : _openWorldSheetDefault();

  void _openWorldSheetDefault() => _openFullScreen(() => WorldSheet(controller: _controller));

  void _openAdversarySheet() => _openFullScreen(
        () => AdversarySheet(
          controller: _controller,
          adEnabled: _controller.opponentDelayOffered && _controller.adBlock('delay_opponent') == null,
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
            isolation: _controller.isFreeRescuer ? CountryCuts(controller: _controller, regionId: region.id) : null,
            revealAd: _controller.isFreeRescuer && !region.isRevealed
                ? HookAdButton(controller: _controller, hookId: 'reveal_region', label: AppLocalizations.of(ctx).adReveal, payload: {'regionId': region.id})
                : null,
          );
        },
      ),
    ).whenComplete(() => _controller.selectRegion(null));
  }

  /// The regions the map draws. During the free AI role's start sequence the map is empty: no colour, nothing revealed.
  List<RegionState> _mapRegions(MatchState state) {
    if (_sequence && _controller.isFreeRogue) {
      return _hiddenRegions ??= [
        for (final r in state.regions.values) RegionState.fromJson(r.toJson())..isRevealed = false..aiPresence = 0,
      ];
    }
    return state.regions.values.toList();
  }

  /// "Strong infrastructure, but oversight is high": the selected country's edge and flaw in one line.
  String _edgeLine(AppLocalizations l, RegionState region, MatchState state) {
    final e = RegionEdge.of(region, state.regions.values);
    if (e.isNeutral) return l.setupEdgeNeutral;
    final pro = switch (e.pro) {
      EdgeMetric.infrastructure => l.setupProInfra,
      EdgeMetric.connectivity => l.setupProNet,
      EdgeMetric.population => l.setupProPop,
      EdgeMetric.trust => l.setupProTrust,
      EdgeMetric.quiet => l.setupProQuiet,
    };
    final con = switch (e.con) {
      EdgeMetric.infrastructure => l.setupConThin,
      EdgeMetric.connectivity => l.setupConWeakNet,
      EdgeMetric.population => l.setupConFew,
      EdgeMetric.trust => l.setupConDistrust,
      EdgeMetric.quiet => l.setupConOversight,
    };
    return l.setupEdgeLine(pro, con);
  }

  Widget _bottomButton({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Key? key,
    int flex = 2,
  }) {
    return Expanded(
      flex: flex,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          height: 52,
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

  /// G11l: the three-cell info strip right under the map: [breached | selected country | contained] (the rescuer's free play:
  /// investigated / selected / isolated). In the scenarios the adversary button sits at its end (the bottom row is [abilities | banner | world]).
  Widget _infoStrip(AppLocalizations l, NumFmt nf, MatchState state, double height) {
    final lang = Localizations.localeOf(context).languageCode;
    final sel = _controller.selectedRegionId == null ? null : state.regions[_controller.selectedRegionId!];
    final scenario = !(_controller.isFreeRogue || _controller.isFreeRescuer);
    Widget cell(Key key, String title, String value, Color color) => Expanded(
          child: Container(
            key: key,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(AppSizes.radiusSmall), border: Border.all(color: color.withValues(alpha: 0.6))),
            child: Row(
              children: [
                Flexible(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary, fontWeight: FontWeight.bold))),
                const SizedBox(width: 6),
                Flexible(flex: 2, child: Align(alignment: AlignmentDirectional.centerEnd, child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: AppSizes.fontBodySmall, color: color, fontWeight: FontWeight.bold)))),
              ],
            ),
          ),
        );
    return Container(
      key: const Key('info_strip'),
      height: height,
      color: AppColors.surface.withValues(alpha: 0.95),
      padding: const EdgeInsets.symmetric(horizontal: AppSizes.space12, vertical: 3),
      child: Row(
        children: [
          if (_controller.isFreeRescuer)
            cell(const Key('cell_investigated'), l.matchCellInvestigated, '${nf.n(state.regions.values.where((r) => r.isRevealed).length)} ${l.matchOf42(nf.n(state.regions.length))}', AppColors.primary) // l10n-ok: numbers + ARB text
          else
            cell(const Key('cell_breached'), l.matchBarBreached, '${nf.n(_controller.breachedCount)} ${l.matchOf42(nf.n(state.regions.length))}', AppColors.presence), // l10n-ok: numbers + ARB text
          const SizedBox(width: AppSizes.space8),
          cell(
            const Key('cell_selected'),
            l.matchBarSelected,
            sel == null
                ? l.matchBarSelectedNone
                : (_controller.isFreeRescuer && !sel.isRevealed
                    ? '${RegionSheet.regionName(sel, lang)} · ${l.matchUnknownRegion}' // l10n-ok: data name + ARB text
                    : '${RegionSheet.regionName(sel, lang)} · ${l.matchBarPresence(nf.n(sel.aiPresence))}'), // l10n-ok: data name + ARB text
            AppColors.primary,
          ),
          const SizedBox(width: AppSizes.space8),
          if (_controller.isFreeRescuer)
            cell(const Key('cell_isolated'), l.matchCellIsolated, nf.n(_controller.activeIsolationCount), AppColors.warning)
          else
            cell(const Key('cell_contained'), l.matchBarContained, nf.n(_controller.containedCount), AppColors.success),
          if (scenario) ...[
            const SizedBox(width: AppSizes.space8),
            InkWell(
              key: const Key('btn_adversary'),
              onTap: _openAdversarySheet,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(color: AppColors.surfaceElevated, borderRadius: BorderRadius.circular(AppSizes.radiusSmall), border: Border.all(color: AppColors.presence.withValues(alpha: 0.7), width: 1.5)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.shield_moon, size: 16, color: AppColors.presence),
                  const SizedBox(width: 6),
                  Text(l.matchBtnAdversary, style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: AppColors.text)),
                  const SizedBox(width: 6),
                  Text(nf.pct(_controller.opponentProgress), style: const TextStyle(fontSize: AppSizes.fontCaption, fontWeight: FontWeight.bold, color: AppColors.presence)),
                ]),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// G11l: the bottom row, as tall as the banner: [AI / control (or abilities)] | the banner | [world], with 8 dp or more between
  /// the banner and each button.
  Widget _bottomRow(AppLocalizations l, NumFmt nf, MatchState state, EdgeInsets inset) {
    final aiBar = _controller.isFreeRogue || _controller.isFreeRescuer;
    final themeAccent = state.role == 'rescuer' ? AppColors.primary : AppColors.secondary;
    return Container(
      key: const Key('bottom_row'),
      height: AppSizes.bannerRowHeight + inset.bottom,
      color: AppColors.surface.withValues(alpha: 0.95),
      padding: EdgeInsets.only(left: AppSizes.space12 + inset.left, right: AppSizes.space12 + inset.right, bottom: inset.bottom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (aiBar)
            _bottomButton(
              key: const Key('btn_ai'),
              icon: Icons.psychology,
              color: AppColors.secondary,
              title: _controller.isFreeRescuer ? l.matchBtnControl : l.matchBtnAi,
              subtitle: nf.n(state.globalVars.points * _controller.pointsScale),
              onTap: _controller.isFreeRescuer ? _openControlScreen : _openAiScreen,
            )
          else
            _bottomButton(
              key: const Key('btn_abilities'),
              icon: Icons.hub,
              color: themeAccent,
              title: l.matchBtnAbilities(nf.n(state.ownedAbilityIds.length)),
              subtitle: nf.n(state.globalVars.points * _controller.pointsScale),
              onTap: _openAbilitiesSheet,
            ),
          const SizedBox(width: AppSizes.bannerGap),
          Expanded(flex: 5, child: BannerSlot(hidden: widget.learn || _tour != null, compact: true)),
          const SizedBox(width: AppSizes.bannerGap),
          _bottomButton(
            key: const Key('btn_world'),
            icon: Icons.public,
            color: AppColors.primary,
            title: l.matchBtnWorld,
            subtitle: l.matchBtnProgressPair(nf.pct(_controller.ownProgress), nf.pct(_controller.opponentProgress)),
            onTap: _openWorldSheet,
          ),
        ],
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
    // G11l, from the bottom: the bottom row (two big buttons with the banner between them, as tall as the banner), the three-cell info
    // strip, the map (it takes everything that is left, nothing of it is under a bar), and ONE slim top row (ticker, day, speed, points).
    final aiBar = _controller.isFreeRogue || _controller.isFreeRescuer;
    final tall = MediaQuery.sizeOf(context).height >= 600;
    final topHeight = tall ? 48.0 : 40.0; // <= 56
    final stripHeight = tall ? 40.0 : 32.0; // <= 44
    final bottomHeight = AppSizes.bannerRowHeight + inset.bottom; // <= 64 + the system inset
    final mapTop = inset.top + topHeight;
    final mapBottom = bottomHeight + stripHeight;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _openPauseMenu();
      },
      child: Scaffold(
      body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final state = _controller.state;

            return Stack(
              children: [
                // Layer 1: the world map, always on screen: the area between the top bar and the news ticker
                Positioned(
                  top: mapTop,
                  left: 0,
                  right: 0,
                  bottom: mapBottom,
                  child: WorldMapWidget(
                    regions: _mapRegions(state),
                    worldData: repo.regionsRaw,
                    networkData: repo.networkRaw.isEmpty ? null : repo.networkRaw,
                    role: state.role,
                    bubbles: state.bubbles,
                    selectedRegionId: _controller.selectedRegionId,
                    onRegionSelected: (reg) => _openRegionSheet(reg.id),
                    onBubbleTapped: (bubble) => _controller.collectBubble(bubble.id),
                    focusRegionId: (widget.introZoom ?? _ownsController) ? _controller.focus?.regionId : null,
                    focusRegionIds: (widget.introZoom ?? _ownsController) ? (_controller.focus?.regionIds ?? const []) : const [],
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
                      state: state,
                      speed: _controller.speed,
                      height: topHeight,
                      ticker: NewsTickerBar(key: const Key('btn_newslog'), embedded: true, controller: _controller, onTap: _openNewsLog),
                      authority: _controller.isFreeRescuer ? _controller.authority : null,
                      authorityMax: _controller.isFreeRescuer ? _controller.authorityMax : 150,
                      lockedSpeeds: {for (final s in const [2, 4]) if (!_controller.isSpeedUnlocked(s)) s},
                      onLockedSpeed: _unlockSpeed,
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
                        title: aiBar ? l.setupPickCountry : l.startChooseTitle,
                        hint: aiBar
                            ? (_pendingBase == null ? l.setupPickCountryHint : _edgeLine(l, state.regions[_pendingBase!]!, state))
                            : l.startChooseHint,
                        pending: _pendingBase == null
                            ? null
                            : RegionSheet.regionName(state.regions[_pendingBase!]!, Localizations.localeOf(context).languageCode),
                        confirmLabel: _pendingBase == null
                            ? null
                            : (aiBar
                                ? l.setupStartHere
                                : l.startChooseConfirm(
                                    RegionSheet.regionName(state.regions[_pendingBase!]!, Localizations.localeOf(context).languageCode),
                                  )),
                        onConfirm: _confirmBase,
                      ),
                    ),
                  ),

                // Layer 3: the three-cell info strip right under the map
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: bottomHeight,
                  child: SafeArea(top: false, bottom: false, child: _infoStrip(l, nf, state, stripHeight)),
                ),

                // Layer 4: the bottom row: two big buttons with the banner between them
                PositionedDirectional(
                  start: 0,
                  end: 0,
                  bottom: 0,
                  child: _bottomRow(l, nf, state, inset),
                ),
              ],
            );
          },
        ),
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

/// The welcome window of a free-play match: one sentence about the mission and one button.
class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard({required this.title, required this.body, required this.okLabel, required this.onOk, this.cardKey = const Key('welcome_card'), this.okKey = const Key('welcome_ok')});
  final Key cardKey;
  final Key okKey;
  final String title;
  final String body;
  final String okLabel;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        key: cardKey,
        color: AppColors.surfaceElevated,
        elevation: 10,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          constraints: const BoxConstraints(maxWidth: AppSizes.eventDialogMaxWidth),
          padding: const EdgeInsets.all(AppSizes.space16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.primary.withValues(alpha: 0.7))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, color: AppColors.text)),
              const SizedBox(height: AppSizes.space8),
              Text(body, style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.textSecondary, height: 1.45)),
              const SizedBox(height: AppSizes.space12),
              Align(alignment: AlignmentDirectional.centerEnd, child: FilledButton(key: okKey, onPressed: onOk, child: Text(okLabel))),
            ],
          ),
        ),
      ),
    );
  }
}

/// The report window of a paid reward: a title, one line per uncovered country, one button.
class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.title, required this.lines, required this.okLabel, required this.onOk});
  final String title;
  final List<String> lines;
  final String okLabel;
  final VoidCallback onOk;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        key: const Key('reward_window_intel'),
        color: AppColors.surfaceElevated,
        elevation: 10,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          constraints: const BoxConstraints(maxWidth: AppSizes.eventDialogMaxWidth),
          padding: const EdgeInsets.all(AppSizes.space16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.primary.withValues(alpha: 0.7))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, color: AppColors.text)),
              const SizedBox(height: AppSizes.space8),
              for (var i = 0; i < lines.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSizes.space4),
                  child: Text(lines[i], key: Key('intel_line_$i'), style: const TextStyle(fontSize: AppSizes.fontBody, color: AppColors.textSecondary, height: 1.35)),
                ),
              const SizedBox(height: AppSizes.space8),
              Align(alignment: AlignmentDirectional.centerEnd, child: FilledButton(key: const Key('report_ok'), onPressed: onOk, child: Text(okLabel))),
            ],
          ),
        ),
      ),
    );
  }
}

/// The pause menu card: three buttons and a note that the match is saved.
class _PauseCard extends StatelessWidget {
  const _PauseCard({
    required this.title,
    required this.note,
    required this.continueLabel,
    required this.restartLabel,
    required this.homeLabel,
    required this.onContinue,
    required this.onRestart,
    required this.onHome,
    this.restartEnabled = true,
  });
  final String title;
  final String note;
  final String continueLabel;
  final String restartLabel;
  final String homeLabel;
  final VoidCallback onContinue;
  final VoidCallback onRestart;
  final VoidCallback onHome;
  final bool restartEnabled;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Material(
        key: const Key('pause_card'),
        color: AppColors.surfaceElevated,
        elevation: 10,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 360),
          padding: const EdgeInsets.all(AppSizes.space16),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppSizes.radiusMedium), border: Border.all(color: AppColors.primary.withValues(alpha: 0.7))),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: AppSizes.fontTitle, fontWeight: FontWeight.bold, color: AppColors.text)),
              const SizedBox(height: AppSizes.space4),
              Text(note, textAlign: TextAlign.center, style: const TextStyle(fontSize: AppSizes.fontCaption, color: AppColors.textSecondary)),
              const SizedBox(height: AppSizes.space12),
              FilledButton(key: const Key('pause_continue'), onPressed: onContinue, child: Text(continueLabel)),
              const SizedBox(height: AppSizes.space8),
              OutlinedButton(key: const Key('pause_restart'), onPressed: restartEnabled ? onRestart : null, child: Text(restartLabel)),
              const SizedBox(height: AppSizes.space8),
              OutlinedButton(key: const Key('pause_home'), onPressed: onHome, child: Text(homeLabel)),
            ],
          ),
        ),
      ),
    );
  }
}
