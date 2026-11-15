import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'energy_model.dart';
import 'game_repository.dart';

class EconomyLogEntry {
  EconomyLogEntry({
    required this.timestamp,
    required this.type,
    required this.currency,
    required this.amount,
    required this.reason,
    required this.newBalance,
  });

  final DateTime timestamp;
  final String type; // 'grant', 'spend'
  final String currency; // 'research'
  final int amount;
  final String reason;
  final int newBalance;

  Map<String, dynamic> toJson() => {
        'timestamp': timestamp.toIso8601String(),
        'type': type,
        'currency': currency,
        'amount': amount,
        'reason': reason,
        'newBalance': newBalance,
      };

  factory EconomyLogEntry.fromJson(Map<String, dynamic> json) => EconomyLogEntry(
        timestamp: DateTime.parse(json['timestamp'] as String),
        type: json['type'] as String,
        currency: json['currency'] as String,
        amount: json['amount'] as int,
        reason: json['reason'] as String,
        newBalance: json['newBalance'] as int,
      );
}

/// What a finished match gave: research and the things it unlocked (role:rescuer, type:finance, scenario:s2_...).
class MatchReward {
  const MatchReward(this.research, this.unlocked);
  final int research;
  final List<String> unlocked;
}

/// Everything the player keeps between sessions (docs/G11_SPEC.md 1.2-1.6 and 5): research, what is unlocked and how far the
/// "3 ads" unlocks are, the lab (owned options and the 2-hour research), the daily gift, the energy, language, the
/// daily rewarded-ad count. Outside a match the only currency is research. Every time-dependent method takes `now`.
class ProgressService extends ChangeNotifier {
  ProgressService._();
  static final ProgressService instance = ProgressService._();

  static const _storageKey = 'zero_oversight_progress_v2';
  static const _economyLogKey = 'zero_oversight_economy_log_v2';

  int _research = -1; // -1: not yet read from data/economy.json
  final Set<String> _unlockedScenarios = {'s1_first_signal'};
  final Set<String> _unlockedAiTypes = {'chat'};
  bool _rescuerUnlocked = false;
  bool _rescuerIntroShown = false;
  bool _homeHintsSeen = false;
  final Set<String> _seenIndicators = <String>{};
  bool _firstAdNoticeSeen = false;
  final Set<String> _ownedLabOptions = {};
  final Map<String, Set<String>> _wins = {};
  int _totalWins = 0;
  final Map<String, int> _adUnlock = {};
  String? _labOption;
  int _labEndsMs = 0;
  String _giftDay = '';
  Map<String, dynamic>? _energySaved;
  EnergyModel? _energy;
  String? _languageCode;
  String _rewardedDay = '';
  int _rewardedCount = 0;

  final List<EconomyLogEntry> _economyLog = [];

  Map<String, dynamic> get _eco => GameRepository.instance.economy;

  /// Research the player holds (the one currency outside a match).
  int get research {
    if (_research < 0) _research = ((_eco['currencies'] as Map)['research'] as Map)['start'] as int;
    return _research;
  }

  Set<String> get unlockedScenarios => Set.unmodifiable(_unlockedScenarios);
  String? get languageCode => _languageCode;
  List<EconomyLogEntry> get economyLog => List.unmodifiable(_economyLog);

  /// Lab options the player owns (data/lab_slots.json); one per slot can be taken into a match.
  Set<String> get ownedLabOptions => Set.unmodifiable(_ownedLabOptions);

  /// Kept for the match controller's adaptive-difficulty count: the owned lab options.
  Set<String> get ownedFeatures => ownedLabOptions;

  Set<String> get unlockedAiTypes => Set.unmodifiable(_unlockedAiTypes);
  bool get rescuerUnlocked => _rescuerUnlocked;

  /// G11n: the "The rescuer is open" window (Learn / Play directly) was shown once; it never comes back.
  bool get rescuerIntroShown => _rescuerIntroShown;

  /// The window is due: the rescuer is open and the player has not seen it yet.
  bool get rescuerIntroDue => _rescuerUnlocked && !_rescuerIntroShown;

  /// Remembers that the window was shown (saved at once, so a restart does not show it again).
  Future<void> markRescuerIntroShown() async {
    if (_rescuerIntroShown) return;
    _rescuerIntroShown = true;
    notifyListeners();
    await save();
  }
  int get totalWins => _totalWins;

  /// G17: the one-line explanations under Research / Energy on the home screen were shown once (the small i button brings them back).
  bool get homeHintsSeen => _homeHintsSeen;

  Future<void> markHomeHintsSeen() async {
    if (_homeHintsSeen) return;
    _homeHintsSeen = true;
    await save();
  }

  /// G18: the indicators whose one-line bubble was shown (each is shown once in the player's life, outside the lesson).
  bool indicatorSeen(String key) => _seenIndicators.contains(key);

  Future<void> markIndicatorSeen(String key) async {
    if (!_seenIndicators.add(key)) return;
    await save();
  }

  /// G17: the one-time "a short ad will start" notice before the first rewarded ad of the player's life.
  bool get firstAdNoticeSeen => _firstAdNoticeSeen;

  Future<void> markFirstAdNoticeSeen() async {
    if (_firstAdNoticeSeen) return;
    _firstAdNoticeSeen = true;
    await save();
  }

  bool isAiTypeUnlocked(String id) => _unlockedAiTypes.contains(id);
  bool isScenarioUnlocked(String id) => _unlockedScenarios.contains(id);
  bool isLabOptionOwned(String id) => _ownedLabOptions.contains(id);
  bool hasWon(String key, String difficulty) => _wins[key]?.contains(difficulty) ?? false;
  bool hasWonKey(String key) => _wins[key]?.isNotEmpty ?? false;

  static String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  // ---------- rewarded ads of the day ----------

  /// Rewarded ads earned today (a new calendar day starts from zero): `caps.rewardedPerDay` in ads_config.json.
  int get rewardedToday => _rewardedDay == _dayKey(DateTime.now()) ? _rewardedCount : 0;

  /// Rewarded ads still allowed today (menu and end-of-match placements count against this only).
  int dailyAdsLeft() {
    final cap = ((GameRepository.instance.adsConfig['caps'] as Map)['rewardedPerDay'] as num).toInt();
    return (cap - rewardedToday).clamp(0, cap);
  }

  void countRewardedToday() {
    final today = _dayKey(DateTime.now());
    if (_rewardedDay != today) {
      _rewardedDay = today;
      _rewardedCount = 0;
    }
    _rewardedCount++;
    save();
  }

  // ---------- energy ----------

  /// The energy (docs/G11_SPEC.md 5.3), built from the `energy` block of ads_config.json.
  EnergyModel get energy {
    final e = _energy ??= EnergyModel.fromConfig((GameRepository.instance.adsConfig['energy'] as Map).cast<String, dynamic>(), saved: _energySaved);
    return e;
  }

  /// Pays for one match; false when there is no energy. Saves.
  bool consumeEnergy({DateTime? now}) {
    final ok = energy.consume(now ?? DateTime.now());
    if (ok) {
      notifyListeners();
      save();
    }
    return ok;
  }

  /// Fills the energy after a completed ad (counted against the 3 a day); false when not allowed.
  bool refillEnergy({DateTime? now}) {
    final ok = energy.refillFull(now ?? DateTime.now());
    if (ok) {
      notifyListeners();
      save();
    }
    return ok;
  }

  // ---------- research and the economy log ----------

  void grantResearch(int n, {required String reason}) {
    if (n <= 0) return;
    final max = (((_eco['currencies'] as Map)['research'] as Map)['max'] as num).toInt();
    _research = (research + n).clamp(0, max);
    _log(type: 'grant', amount: n, reason: reason);
    notifyListeners();
    save();
  }

  bool spendResearch(int cost, {required String reason}) {
    if (research < cost) return false;
    _research = research - cost;
    _log(type: 'spend', amount: cost, reason: reason);
    notifyListeners();
    save();
    return true;
  }

  // ---------- results and unlocks ----------

  /// A match ended: research (win 3, loss 1 from data/economy.json) and what the result unlocks - the rescuer by the first
  /// win of any kind, the next AI type by a win with a type on Normal, the next scenario by a win in a scenario.
  MatchReward recordMatchResult({required String role, String? aiTypeId, required String scenarioId, required String difficulty, required bool won}) {
    final rewards = _eco['matchRewards'] as Map;
    final gain = (won ? rewards['win'] : rewards['lose']) as int;
    final unlocked = <String>[];
    if (won) {
      _totalWins++;
      final rules = _eco['unlockRules'] as Map;
      if (!_rescuerUnlocked && (rules['rescuer'] as Map)['byFirstWin'] == true) {
        _rescuerUnlocked = true;
        unlocked.add('role:rescuer');
      }
      final isScenario = !scenarioId.startsWith('free_');
      if (isScenario) {
        _wins.putIfAbsent('scenario:$scenarioId', () => {}).add(difficulty);
        if (rules['scenarioByWin'] == true) {
          final ids = [for (final s in GameRepository.instance.scenarios) s['id'] as String];
          final i = ids.indexOf(scenarioId);
          if (i >= 0 && i + 1 < ids.length && _unlockedScenarios.add(ids[i + 1])) unlocked.add('scenario:${ids[i + 1]}');
        }
      } else if (role == 'rogue_ai' && aiTypeId != null) {
        _wins.putIfAbsent('type:$aiTypeId', () => {}).add(difficulty);
        if (difficulty == 'normal' && rules['aiTypeByWinOnNormal'] == true) {
          final order = (rules['aiTypeOrder'] as List).cast<String>();
          final i = order.indexOf(aiTypeId);
          if (i >= 0 && i + 1 < order.length && _unlockedAiTypes.add(order[i + 1])) unlocked.add('type:${order[i + 1]}');
        }
      }
    }
    grantResearch(gain, reason: 'Match $scenarioId ($difficulty) ${won ? 'won' : 'lost'}'); // l10n-ok: log text
    return MatchReward(gain, unlocked);
  }

  /// Opens something named by a key: `role:rescuer`, `type:` + an id, or `scenario:` + an id.
  Future<void> unlock(String key) async {
    final parts = key.split(':');
    switch (parts.first) {
      case 'role':
        _rescuerUnlocked = true;
      case 'type':
        _unlockedAiTypes.add(parts[1]);
      case 'scenario':
        _unlockedScenarios.add(parts[1]);
    }
    notifyListeners();
    await save();
  }

  /// Progress (0..required) of the "3 ads" unlock of [key].
  int adUnlockProgress(String key) => _adUnlock[key] ?? 0;

  int get adUnlockRequired => ((_eco['adUnlock'] as Map)['required'] as num).toInt();

  /// One more ad towards [key]; at the required number the thing is unlocked and the bar resets. Returns true when it unlocked.
  bool addAdUnlock(String key) {
    final n = adUnlockProgress(key) + 1;
    if (n >= adUnlockRequired) {
      _adUnlock.remove(key);
      unlock(key);
      return true;
    }
    _adUnlock[key] = n;
    notifyListeners();
    save();
    return false;
  }

  // ---------- the lab ----------

  /// The option being researched (null when none) and when it is done.
  String? get labResearchOption => _labOption;
  DateTime? get labResearchEnds => _labOption == null ? null : DateTime.fromMillisecondsSinceEpoch(_labEndsMs);

  Duration labResearchLeft({DateTime? now}) {
    if (_labOption == null) return Duration.zero;
    final left = DateTime.fromMillisecondsSinceEpoch(_labEndsMs).difference(now ?? DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Pays [cost] research and starts the real-time research (2 hours from data/economy.json, runs with the app closed). One
  /// at a time; false when already owned, busy, or too poor.
  bool startLabResearch(String optionId, int cost, {DateTime? now}) {
    if (_ownedLabOptions.contains(optionId) || _labOption != null) return false;
    if (!spendResearch(cost, reason: 'Lab research $optionId')) return false; // l10n-ok: log text
    final hours = (((_eco['lab'] as Map)['researchHours']) as num).toInt();
    _labOption = optionId;
    _labEndsMs = (now ?? DateTime.now()).add(Duration(hours: hours)).millisecondsSinceEpoch;
    notifyListeners();
    save();
    return true;
  }

  /// Takes the finished research into the collection; returns its id, or null when nothing is due.
  String? collectLabResearch({DateTime? now}) {
    if (_labOption == null || labResearchLeft(now: now) > Duration.zero) return null;
    return _finishLab();
  }

  /// Finishes the running research at once (after a completed ad); returns its id or null.
  String? finishLabResearchByAd() => _labOption == null ? null : _finishLab();

  String _finishLab() {
    final id = _labOption!;
    _ownedLabOptions.add(id);
    _labOption = null;
    _labEndsMs = 0;
    notifyListeners();
    save();
    return id;
  }

  // ---------- the daily gift ----------

  bool giftAvailable({DateTime? now}) => _giftDay != _dayKey(now ?? DateTime.now());

  /// The research the daily gift gives (data/economy.json).
  int get giftResearch => ((_eco['dailyGift'] as Map)['research'] as num).toInt();

  /// Claims the gift of the day (research from data/economy.json, once a day) after a completed ad; returns what was given.
  int claimGift({DateTime? now}) {
    if (!giftAvailable(now: now)) return 0;
    final n = ((_eco['dailyGift'] as Map)['research'] as num).toInt();
    _giftDay = _dayKey(now ?? DateTime.now());
    grantResearch(n, reason: 'Daily gift'); // l10n-ok: log text
    return n;
  }

  // ---------- settings ----------

  Future<void> setLanguageCode(String? code) async {
    _languageCode = code;
    await save();
    notifyListeners();
  }

  /// Test builds only (Settings > diagnostics): opens every type, the rescuer, every scenario and every lab option.
  Future<void> unlockEverythingForTests(Iterable<String> aiTypeIds, Iterable<String> labOptionIds) async {
    _unlockedAiTypes.addAll(aiTypeIds);
    _rescuerUnlocked = true;
    _rescuerIntroShown = true; // a tester who opens everything does not get the first-open window
    _ownedLabOptions.addAll(labOptionIds);
    _unlockedScenarios.addAll([for (final s in GameRepository.instance.scenarios) s['id'] as String]);
    await save();
    notifyListeners();
  }

  // ---------- tests ----------

  /// Tests: back to a brand-new player.
  @visibleForTesting
  void resetForTests() {
    _research = -1;
    _unlockedScenarios
      ..clear()
      ..add('s1_first_signal');
    _unlockedAiTypes
      ..clear()
      ..add('chat');
    _rescuerUnlocked = false;
    _rescuerIntroShown = false;
    _homeHintsSeen = false;
    _seenIndicators.clear();
    _firstAdNoticeSeen = false;
    _ownedLabOptions.clear();
    _wins.clear();
    _totalWins = 0;
    _adUnlock.clear();
    _labOption = null;
    _labEndsMs = 0;
    _giftDay = '';
    _energySaved = null;
    _energy = null;
    _rewardedDay = '';
    _rewardedCount = 0;
    _economyLog.clear();
  }

  /// Tests: back to a new player's unlocks (first type only, no rescuer, no lab options).
  @visibleForTesting
  void resetUnlocksForTests() {
    _unlockedAiTypes
      ..clear()
      ..add('chat');
    _rescuerUnlocked = false;
    _ownedLabOptions.clear();
  }

  // ---------- storage ----------

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _research = (map['research'] as int?) ?? -1;
        _unlockedScenarios.addAll((map['unlockedScenarios'] as List? ?? []).cast<String>());
        _unlockedAiTypes.addAll((map['unlockedAiTypes'] as List? ?? const []).cast<String>());
        _rescuerUnlocked = (map['rescuerUnlocked'] as bool?) ?? false;
        _rescuerIntroShown = (map['rescuerIntroShown'] as bool?) ?? false; // old saves: not shown yet
        _homeHintsSeen = (map['homeHintsSeen'] as bool?) ?? false;
        _seenIndicators
          ..clear()
          ..addAll(((map['seenIndicators'] as List?) ?? const []).cast<String>());
        _firstAdNoticeSeen = (map['firstAdNoticeSeen'] as bool?) ?? false;
        _ownedLabOptions.addAll((map['ownedLabOptions'] as List? ?? const []).cast<String>());
        _languageCode = map['languageCode'] as String?;
        _rewardedDay = (map['rewardedDay'] as String?) ?? '';
        _rewardedCount = (map['rewardedCount'] as int?) ?? 0;
        _totalWins = (map['totalWins'] as int?) ?? 0;
        _giftDay = (map['giftDay'] as String?) ?? '';
        _labOption = map['labOption'] as String?;
        _labEndsMs = (map['labEndsMs'] as int?) ?? 0;
        for (final e in ((map['wins'] as Map?) ?? const {}).entries) {
          _wins[e.key as String] = (e.value as List).cast<String>().toSet();
        }
        for (final e in ((map['adUnlock'] as Map?) ?? const {}).entries) {
          _adUnlock[e.key as String] = e.value as int;
        }
        _energySaved = (map['energy'] as Map?)?.cast<String, dynamic>();
      }

      final rawLog = prefs.getString(_economyLogKey);
      if (rawLog != null) {
        final list = jsonDecode(rawLog) as List;
        _economyLog.clear();
        for (final item in list) {
          _economyLog.add(EconomyLogEntry.fromJson(item as Map<String, dynamic>));
        }
      }
    } catch (e) {
      debugPrint('ProgressService init error: $e');
    }
    // the free first day starts at the first launch (by the device clock)
    try {
      if (GameRepository.instance.isLoaded && energy.firstRun == null) {
        energy.markFirstRun(DateTime.now());
        await save();
      }
    } catch (e) {
      debugPrint('ProgressService energy init note: $e');
    }
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final data = {
        'research': _research,
        'unlockedScenarios': _unlockedScenarios.toList(),
        'unlockedAiTypes': _unlockedAiTypes.toList(),
        'rescuerUnlocked': _rescuerUnlocked,
        'rescuerIntroShown': _rescuerIntroShown,
        'homeHintsSeen': _homeHintsSeen,
        'seenIndicators': _seenIndicators.toList(),
        'firstAdNoticeSeen': _firstAdNoticeSeen,
        'ownedLabOptions': _ownedLabOptions.toList(),
        'languageCode': _languageCode,
        'rewardedDay': _rewardedDay,
        'rewardedCount': _rewardedCount,
        'totalWins': _totalWins,
        'giftDay': _giftDay,
        if (_labOption != null) 'labOption': _labOption,
        'labEndsMs': _labEndsMs,
        'wins': _wins.map((k, v) => MapEntry(k, v.toList())),
        'adUnlock': _adUnlock,
        if (_energy != null || _energySaved != null) 'energy': _energy?.toJson() ?? _energySaved,
      };
      await prefs.setString(_storageKey, jsonEncode(data));

      final logData = _economyLog.take(100).map((e) => e.toJson()).toList();
      await prefs.setString(_economyLogKey, jsonEncode(logData));
    } catch (e) {
      debugPrint('ProgressService save error: $e');
    }
  }

  void _log({required String type, required int amount, required String reason}) {
    _economyLog.insert(
      0,
      EconomyLogEntry(timestamp: DateTime.now(), type: type, currency: 'research', amount: amount, reason: reason, newBalance: _research),
    );
  }
}
