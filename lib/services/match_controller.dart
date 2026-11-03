import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:engine/engine.dart';
import 'audio_service.dart';
import 'game_repository.dart';

class SirDataPoint {
  const SirDataPoint({
    required this.day,
    required this.susceptible,
    required this.infected,
    required this.dead,
    required this.cure,
  });

  final int day;
  final double susceptible; // 0..100%
  final double infected;    // 0..100%
  final double dead;        // 0..100%
  final double cure;        // 0..100%
}

/// One headline in the news log: an event that fired on [day] (A15).
class NewsItem {
  const NewsItem({
    required this.day,
    required this.eventId,
    required this.kind,
    required this.text,
    required this.isDecision,
  });

  final int day;
  final String eventId;
  final String kind;
  final Map<String, dynamic> text; // {ar, tr, en}
  final bool isDecision;
}

class MatchController extends ChangeNotifier {
  MatchController({
    required this.scenarioId,
    required this.difficulty,
    this.seed,
    this.ownedLabFeatures = const {},
    this.showInfoEvents = true,
  });

  final String scenarioId;
  final String difficulty;
  final int? seed;
  final Set<String> ownedLabFeatures;

  /// A15: when false, no-choice events go to the news ticker only (no pop-up).
  bool showInfoEvents;

  late final Engine _engine;
  Timer? _ticker;
  int _speed = 1; // 0=pause, 1=1x, 2=2x, 4=4x
  String? _selectedRegionId;
  Map<String, dynamic>? _pendingEvent; // decision with choices, waiting for the player
  Map<String, dynamic>? _infoEvent; // news-type event waiting for "OK"

  final List<SirDataPoint> _sirHistory = [];
  List<SirDataPoint> get sirHistory => List.unmodifiable(_sirHistory);

  final List<NewsItem> _newsHistory = [];
  List<NewsItem> get newsHistory => List.unmodifiable(_newsHistory);
  NewsItem? get latestNews => _newsHistory.isEmpty ? null : _newsHistory.last;

  MatchState get state => _engine.state;
  int get speed => _speed;
  bool get isPaused => _speed == 0 || _pendingEvent != null || _infoEvent != null;
  bool get isFinished => _engine.state.isFinished;
  String? get endingId => _engine.state.endingId;
  String? get selectedRegionId => _selectedRegionId;
  Map<String, dynamic>? get pendingEvent => _pendingEvent;
  Map<String, dynamic>? get infoEvent => _infoEvent;

  // Global Dynamic Simulation Indicators (Plague Inc. Math Model)
  double get globalInfectivity {
    return (_engine.state.globalVars.aiCapability * 0.8 + _engine.state.ownedAbilityIds.length * 2.0)
        .clamp(5.0, 100.0);
  }

  double get globalSeverity {
    return (_engine.state.globalVars.attention * 0.6 + _engine.state.globalVars.lossOfControl * 0.4)
        .clamp(5.0, 100.0);
  }

  double get globalLethality {
    return (_engine.state.globalVars.lossOfControl * 0.7 + _engine.state.globalVars.aiCapability * 0.3)
        .clamp(0.0, 100.0);
  }

  double get cureProgress => (_engine.state.globalVars.containmentProgress / 100.0).clamp(0.0, 1.0);

  double get totalWorldPopulation {
    return _engine.state.regions.values.fold<double>(0.0, (acc, r) => acc + (r.pop * 100000000.0));
  }

  double get totalInfectedPopulation {
    return _engine.state.regions.values.fold<double>(
      0.0,
      (acc, r) => acc + ((r.aiPresence / 100.0) * r.pop * 100000000.0),
    );
  }

  double get totalDeadPopulation {
    return _engine.state.regions.values.fold<double>(
      0.0,
      (acc, r) => acc + ((r.aiPresence / 100.0) * (_engine.state.globalVars.lossOfControl / 100.0) * r.pop * 100000000.0),
    );
  }

  double get totalHealthyPopulation {
    return math.max(0.0, totalWorldPopulation - totalInfectedPopulation);
  }

  bool isAirportClosed(RegionState r) {
    return state.globalVars.attention > 60 || state.globalVars.containmentProgress > 50 || r.oversight > 75;
  }

  bool isSeaportClosed(RegionState r) {
    return state.globalVars.attention > 75 || state.globalVars.containmentProgress > 65 || r.oversight > 85;
  }

  bool isBorderClosed(RegionState r) {
    return r.oversight > 80 || state.globalVars.containmentProgress > 80;
  }

  void init() {
    final repo = GameRepository.instance;
    final scJson = repo.getScenario(scenarioId);
    if (scJson == null) {
      throw ArgumentError('Scenario $scenarioId not found in repository');
    }

    _engine = Engine(
      data: repo.fullData,
      scenarioId: scenarioId,
      difficulty: difficulty,
      seed: seed ?? DateTime.now().millisecondsSinceEpoch,
      ownedLabFeaturesCount: ownedLabFeatures.length,
    );

    _sirHistory.clear();
    _newsHistory.clear();
    _recordSirSnapshot();

    _startTicker();
  }

  void _recordSirSnapshot() {
    final total = totalWorldPopulation;
    final inf = totalInfectedPopulation;
    final dead = totalDeadPopulation;
    final healthy = math.max(0.0, total - inf);

    _sirHistory.add(
      SirDataPoint(
        day: state.day,
        susceptible: total > 0 ? (healthy / total) * 100.0 : 100.0,
        infected: total > 0 ? (inf / total) * 100.0 : 0.0,
        dead: total > 0 ? (dead / total) * 100.0 : 0.0,
        cure: cureProgress,
      ),
    );
  }

  void setSpeed(int newSpeed) {
    if (_speed == newSpeed) return;
    _speed = newSpeed;
    _ticker?.cancel();
    if (_speed > 0 && !isFinished && !_eventOpen) {
      _startTicker();
    }
    notifyListeners();
  }

  bool get _eventOpen => _pendingEvent != null || _infoEvent != null;

  void togglePause() {
    setSpeed(_speed == 0 ? 1 : 0);
  }

  void selectRegion(String? id) {
    _selectedRegionId = id;
    notifyListeners();
  }

  void buyAbility(String abilityId) {
    final res = _engine.apply(BuyAbility(abilityId));
    if (res.every((e) => e is! CommandRejected)) {
      AudioService.instance.playBuy();
    }
    notifyListeners();
  }

  void chooseEventChoice(String eventId, int choiceIndex) {
    _engine.apply(ChooseEvent(eventId, choiceIndex));
    AudioService.instance.playTap();
    // The engine owns the pending decision: once answered it is consumed and cannot come back (A15).
    _pendingEvent = _engine.state.pendingEvent;
    if (_pendingEvent == null && _speed > 0 && !isFinished) {
      _startTicker();
    }
    notifyListeners();
  }

  /// "OK" on a news-type event window.
  void dismissInfoEvent() {
    _infoEvent = null;
    if (_speed > 0 && !isFinished && _pendingEvent == null) {
      _startTicker();
    }
    notifyListeners();
  }

  void collectBubble(String bubbleId) {
    _engine.apply(CollectBubble(bubbleId));
    AudioService.instance.playBubble();
    notifyListeners();
  }

  void useDirectedAction({required String abilityId, required String regionId}) {
    final res = _engine.apply(UseAction(abilityId: abilityId, regionId: regionId));
    if (res.every((e) => e is! CommandRejected)) {
      AudioService.instance.playBuy();
    }
    notifyListeners();
  }

  void applyAdReward(String hookId) {
    _engine.apply(ApplyAdReward(hookId));
    AudioService.instance.playBuy();
    notifyListeners();
  }

  void _startTicker() {
    _ticker?.cancel();
    final repo = GameRepository.instance;
    final baseDurationSec = (repo.balanceConstants['dayDurationSec'] as num?)?.toDouble() ?? 3.0;
    final intervalMs = ((baseDurationSec / _speed) * 1000).round();

    _ticker = Timer.periodic(Duration(milliseconds: intervalMs), (_) => stepDay());
  }

  /// Advances one simulated day and surfaces at most one event for it (A15).
  @visibleForTesting
  void stepDay() {
    if (isFinished) {
      _ticker?.cancel();
      if (endingId == 'win' || endingId == 'narrowWin') {
        AudioService.instance.playWin();
      } else {
        AudioService.instance.playLose();
      }
      notifyListeners();
      return;
    }

    if (_eventOpen) {
      _ticker?.cancel();
      return;
    }

    final emitted = _engine.apply(const AdvanceDay());
    _recordSirSnapshot();
    _surfaceTodaysEvent(emitted);
    notifyListeners();
  }

  /// Only the events the engine emitted for today are considered, never the cumulative
  /// `firedEventIds` set (that re-opened the same decision every day).
  void _surfaceTodaysEvent(List<EngineEvent> emitted) {
    final fired = emitted.whereType<EventFired>().toList();
    if (fired.isEmpty) return;

    final pending = _engine.state.pendingEvent;
    final pick = pending == null
        ? fired.first.eventId
        : fired.firstWhere((e) => e.eventId == pending['id'], orElse: () => fired.first).eventId;

    final scJson = GameRepository.instance.getScenario(scenarioId);
    final events = (scJson?['events'] as List? ?? []).cast<Map<String, dynamic>>();
    final ev = events.cast<Map<String, dynamic>?>().firstWhere((e) => e?['id'] == pick, orElse: () => null);
    if (ev == null) return;

    final isDecision = (ev['choices'] as List? ?? const []).isNotEmpty;
    _newsHistory.add(
      NewsItem(
        day: state.day,
        eventId: pick,
        kind: ev['kind'] as String? ?? 'news',
        text: (ev['text'] as Map?)?.cast<String, dynamic>() ?? const {},
        isDecision: isDecision,
      ),
    );

    if (isDecision && pending != null) {
      _pendingEvent = pending;
    } else if (showInfoEvents) {
      _infoEvent = ev;
    } else {
      return;
    }
    AudioService.instance.playEvent();
    _ticker?.cancel();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
