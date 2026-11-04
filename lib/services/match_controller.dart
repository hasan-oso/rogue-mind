import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:engine/engine.dart';
import '../ads/ad_service.dart';
import '../ads/ads_hub.dart';
import '../ads/match_ad_gate.dart';
import 'audio_service.dart';
import 'game_repository.dart';
import 'progress_service.dart';

/// Result of pressing an ad button (A13/g9e): a reward is only ever granted after a completed watch.
enum AdWatchOutcome {
  /// The ad was watched to the end and the reward was applied.
  granted,

  /// The ad was closed early / failed / timed out: nothing is granted or consumed.
  notEarned,

  /// A pacing rule blocked the button (see [MatchController.adBlock]); no ad was shown.
  blocked,

  /// The ad completed but the engine refused the reward (e.g. its own cap): nothing is granted.
  rejected,
}

/// One day of the two sides' progress (0..100), for the world chart (A13 item 6).
class ProgressPoint {
  const ProgressPoint({required this.day, required this.own, required this.opponent});

  final int day;
  final double own; // the player's goal progress
  final double opponent; // the adversary's progress
}

/// One driver of the adversary's progress shown on the adversary screen (A13 item 7): a global stat and its value.
class AdversaryDriver {
  const AdversaryDriver(this.statKey, this.value);

  final String statKey; // GlobalVars name: e.g. 'ai_capability'
  final double value; // 0..100
}

/// One headline in the news log: an event that fired on [day] (A15).
class NewsItem {
  const NewsItem({
    required this.day,
    required this.eventId,
    required this.kind,
    required this.text,
    required this.isDecision,
    this.adHook,
    this.adHookOffer,
  });

  final int day;
  final String eventId;
  final String kind;
  final Map<String, dynamic> text; // {ar, tr, en}
  final bool isDecision;

  /// Rewarded-ad hook this headline offers (data: event.adHook) and the localized offer label.
  final String? adHook;
  final Map<String, dynamic>? adHookOffer;
}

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

  /// G10f: a headline (event without choices) stays on the ticker, and its ad offer in the news log, for this many days.
  static const int newsHeadlineDays = 6;

  late final Engine _engine;
  late MatchAdGate _gate;
  bool _adBusy = false;
  Timer? _ticker;
  int _speed = 1; // 0=pause, 1=1x, 2=2x, 4=4x
  String? _selectedRegionId;
  Map<String, dynamic>? _pendingEvent; // decision with choices, waiting for the player
  final Set<String> _claimedNewsHooks = {};

  final List<ProgressPoint> _progressHistory = [];
  List<ProgressPoint> get progressHistory => List.unmodifiable(_progressHistory);

  final List<NewsItem> _newsHistory = [];
  List<NewsItem> get newsHistory => List.unmodifiable(_newsHistory);
  NewsItem? get latestNews => _newsHistory.isEmpty ? null : _newsHistory.last;

  MatchState get state => _engine.state;
  int get speed => _speed;
  bool get isPaused => _speed == 0 || _pendingEvent != null;
  bool get isFinished => _engine.state.isFinished;
  String? get endingId => _engine.state.endingId;
  String? get selectedRegionId => _selectedRegionId;
  Map<String, dynamic>? get pendingEvent => _pendingEvent;

  /// An ad is being shown or loaded: the day clock is stopped and every ad button is disabled.
  bool get adBusy => _adBusy;

  /// Why the ad button of [hookId] cannot be used now, or null when it can (drives the disabled state of the buttons).
  MatchAdBlock? adBlock(String hookId) {
    final status = AdsHub.service.rewardedStatusFor(RewardedKind.matchHook);
    return _gate.blockFor(
      hookId,
      day: state.day,
      busy: _adBusy || status == RewardedStatus.loading,
      adAvailable: status != RewardedStatus.unavailable && status != RewardedStatus.grace,
    );
  }

  bool get isRescuer => _engine.state.role == 'rescuer';

  /// The player's goal progress: containment (rescuer) or autonomy (rogue AI), 0..100.
  double get ownProgress => (isRescuer ? state.globalVars.containmentProgress : state.globalVars.autonomyProgress).clamp(0.0, 100.0);

  /// The adversary's progress: the AI's autonomy (rescuer) or the human countermeasures (rogue AI), 0..100.
  double get opponentProgress =>
      (isRescuer ? state.globalVars.autonomyProgress : state.globalVars.countermeasureProgress).clamp(0.0, 100.0);

  /// Loss threshold the adversary is racing towards (loss_of_control 80 for the rescuer, 100 countermeasures for the rogue AI).
  double get opponentLimit => isRescuer
      ? ((GameRepository.instance.getScenario(scenarioId)?['loseCondition'] as Map?)?['value'] as num?)?.toDouble() ?? 80.0
      : 100.0;

  /// Stats that push the adversary forward, strongest first (top 3).
  List<AdversaryDriver> get opponentDrivers {
    final g = state.globalVars;
    final keys = isRescuer
        ? const ['ai_capability', 'loss_of_control', 'ai_stealth']
        : const ['oversight_global', 'attention', 'public_trust'];
    final list = [for (final k in keys) AdversaryDriver(k, g.getByName(k).clamp(0.0, 100.0))];
    list.sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  /// Ids of the regions linked to [regionId]: hex neighbours (odd-q from col/row) and data links (A13 item 4).
  List<String> neighborsOf(String regionId) {
    final regs = state.regions.values.toList();
    final me = regs.where((r) => r.id == regionId);
    if (me.isEmpty) return const [];
    final r = me.first;
    final c = r.col;
    final row = r.row;
    final coords = c.isEven
        ? [(c - 1, row - 1), (c + 1, row - 1), (c - 1, row), (c + 1, row), (c, row - 1), (c, row + 1)]
        : [(c - 1, row), (c + 1, row), (c - 1, row + 1), (c + 1, row + 1), (c, row - 1), (c, row + 1)];
    final out = <String>{};
    for (final o in regs) {
      if (coords.contains((o.col, o.row))) out.add(o.id);
    }
    for (final l in GameRepository.instance.linksData) {
      if (l['a'] == regionId) out.add(l['b'] as String);
      if (l['b'] == regionId) out.add(l['a'] as String);
    }
    return out.toList();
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

    _gate = MatchAdGate(
      adsConfig: repo.adsConfig,
      adHooksStartDay: (scJson['adHooksStartDay'] as num?)?.toInt() ?? 30,
      rewardedToday: () => ProgressService.instance.rewardedToday,
    );
    _progressHistory.clear();
    _newsHistory.clear();
    _recordProgress();

    _startTicker();
  }

  void _recordProgress() {
    _progressHistory.add(ProgressPoint(day: state.day, own: ownProgress, opponent: opponentProgress));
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

  /// Only a decision (event with choices) stops the clock; news never does (G10f).
  bool get _eventOpen => _pendingEvent != null;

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

  /// Starts the rewarded ad for [hookId] through the shared ad service (AdFlow). The match clock is stopped while the
  /// ad runs. The reward is applied only when the ad was watched to the end; a dismissed or failed ad consumes nothing.
  Future<AdWatchOutcome> watchAdFor(String hookId) async {
    if (_adBusy || adBlock(hookId) != null) return AdWatchOutcome.blocked;
    _adBusy = true;
    notifyListeners();

    var earned = false;
    try {
      earned = await AdsHub.service.showRewarded(RewardedKind.matchHook);
    } catch (_) {
      earned = false;
    } finally {
      _adBusy = false;
      _gate.recordShown();
    }

    if (!earned) {
      notifyListeners();
      return AdWatchOutcome.notEarned;
    }

    if (!_gate.isEndOfMatch(hookId) || hookId == 'second_chance') {
      final res = _engine.apply(ApplyAdReward(hookId));
      if (res.any((e) => e is CommandRejected)) {
        notifyListeners();
        return AdWatchOutcome.rejected;
      }
    }
    _gate.recordEarned(hookId);
    if (!_gate.isEndOfMatch(hookId)) ProgressService.instance.countRewardedToday();
    AudioService.instance.playBuy();
    if (hookId == 'second_chance') resumeAfterSecondChance();
    notifyListeners();
    return AdWatchOutcome.granted;
  }

  /// The headline whose ad offer is still open: the newest news item that carries an ad hook, within
  /// [newsHeadlineDays] days and not yet claimed. Shown as a button in the news log, never as a window.
  NewsItem? get openNewsAdOffer {
    for (final it in _newsHistory.reversed) {
      if (it.adHook == null) continue;
      if (state.day - it.day > newsHeadlineDays) return null;
      return _claimedNewsHooks.contains(it.eventId) ? null : it;
    }
    return null;
  }

  /// Watches the ad of a headline's offer; the offer is consumed only when the reward was granted.
  Future<AdWatchOutcome> watchNewsAd(NewsItem item) async {
    final hook = item.adHook;
    if (hook == null) return AdWatchOutcome.blocked;
    final outcome = await watchAdFor(hook);
    if (outcome == AdWatchOutcome.granted) {
      _claimedNewsHooks.add(item.eventId);
      notifyListeners();
    }
    return outcome;
  }

  /// Test hook: logs [event] as a headline as if the engine had fired it today.
  @visibleForTesting
  void debugRecordNews(Map<String, dynamic> event) {
    _recordNews(event, isDecision: false);
    notifyListeners();
  }

  /// After a granted second chance the engine reopened the match: restart the day clock.
  void resumeAfterSecondChance() {
    if (_speed > 0 && !isFinished && !_eventOpen) _startTicker();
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
    if (_adBusy) return;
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
    _recordProgress();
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
    _recordNews(ev, isDecision: isDecision);

    // G10f: only a decision opens a window and stops the clock; every other event is a headline in the news bar.
    if (isDecision && pending != null) {
      _pendingEvent = pending;
      AudioService.instance.playEvent();
      _ticker?.cancel();
    }
  }

  void _recordNews(Map<String, dynamic> ev, {required bool isDecision}) {
    _newsHistory.add(
      NewsItem(
        day: state.day,
        eventId: ev['id'] as String,
        kind: ev['kind'] as String? ?? 'news',
        text: (ev['text'] as Map?)?.cast<String, dynamic>() ?? const {},
        isDecision: isDecision,
        adHook: ev['adHook'] as String?,
        adHookOffer: (ev['adHookOffer'] as Map?)?.cast<String, dynamic>(),
      ),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
