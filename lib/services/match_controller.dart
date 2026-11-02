import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:engine/engine.dart';
import 'audio_service.dart';
import 'game_repository.dart';

class MatchController extends ChangeNotifier {
  MatchController({
    required this.scenarioId,
    required this.difficulty,
    this.seed,
    this.ownedLabFeatures = const {},
  });

  final String scenarioId;
  final String difficulty;
  final int? seed;
  final Set<String> ownedLabFeatures;

  late final Engine _engine;
  Timer? _ticker;
  int _speed = 1; // 0=pause, 1=1x, 2=2x, 4=4x
  String? _selectedRegionId;
  Map<String, dynamic>? _pendingEvent;

  MatchState get state => _engine.state;
  int get speed => _speed;
  bool get isPaused => _speed == 0 || _pendingEvent != null;
  bool get isFinished => _engine.state.isFinished;
  String? get endingId => _engine.state.endingId;
  String? get selectedRegionId => _selectedRegionId;
  Map<String, dynamic>? get pendingEvent => _pendingEvent;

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

    _startTicker();
  }

  void setSpeed(int newSpeed) {
    if (_speed == newSpeed) return;
    _speed = newSpeed;
    _ticker?.cancel();
    if (_speed > 0 && !isFinished && _pendingEvent == null) {
      _startTicker();
    }
    notifyListeners();
  }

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
    _pendingEvent = null;
    if (_speed > 0 && !isFinished) {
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

    _ticker = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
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

      if (_pendingEvent != null) {
        _ticker?.cancel();
        return;
      }

      _engine.apply(const AdvanceDay());

      // Check if an event was fired today that has choices
      final scJson = repo.getScenario(scenarioId);
      final events = (scJson?['events'] as List? ?? []).cast<Map<String, dynamic>>();
      for (final evId in _engine.state.firedEventIds) {
        final ev = events.firstWhere((e) => e['id'] == evId, orElse: () => {});
        if (ev.isNotEmpty) {
          final choices = ev['choices'] as List? ?? [];
          if (choices.isNotEmpty && _pendingEvent == null) {
            _pendingEvent = ev;
            AudioService.instance.playEvent();
            _ticker?.cancel();
            break;
          }
        }
      }

      notifyListeners();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
