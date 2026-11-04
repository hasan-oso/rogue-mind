import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  final String type; // 'grant', 'spend', 'reward_double'
  final String currency; // 'files', 'research'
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

class ProgressService extends ChangeNotifier {
  ProgressService._();
  static final ProgressService instance = ProgressService._();

  static const _storageKey = 'zero_oversight_progress_v1';
  static const _economyLogKey = 'zero_oversight_economy_log_v1';

  int _files = 4; // Start with a few files for onboarding testing
  int _research = 12; // Start with research points
  final Set<String> _unlockedScenarios = {'s1_first_signal'};
  final Set<String> _ownedFeatures = {};
  final Map<String, Set<String>> _completedDifficulties = {};
  int _dailyStreak = 0;
  String? _dailyLastDate;
  String? _languageCode;
  bool _tutorialDone = false;
  String _rewardedDay = '';
  int _rewardedCount = 0;

  final List<EconomyLogEntry> _economyLog = [];

  int get files => _files;
  int get research => _research;
  Set<String> get unlockedScenarios => Set.unmodifiable(_unlockedScenarios);
  Set<String> get ownedFeatures => Set.unmodifiable(_ownedFeatures);
  int get dailyStreak => _dailyStreak;
  String? get dailyLastDate => _dailyLastDate;
  String? get languageCode => _languageCode;

  /// The guided first match (G10c) has been shown or skipped: it never comes back.
  bool get tutorialDone => _tutorialDone;
  List<EconomyLogEntry> get economyLog => List.unmodifiable(_economyLog);

  static String _today() {
    final n = DateTime.now();
    return '${n.year}-${n.month}-${n.day}';
  }

  /// Rewarded ads earned today (a new calendar day starts from zero): `caps.rewardedPerDay` in ads_config.json.
  int get rewardedToday => _rewardedDay == _today() ? _rewardedCount : 0;

  void countRewardedToday() {
    if (_rewardedDay != _today()) {
      _rewardedDay = _today();
      _rewardedCount = 0;
    }
    _rewardedCount++;
    save();
  }

  /// Tests: brings the guided first match back.
  @visibleForTesting
  void resetTutorialForTests() => _tutorialDone = false;

  Future<void> setTutorialDone() async {
    if (_tutorialDone) return;
    _tutorialDone = true;
    await save();
    notifyListeners();
  }

  Future<void> setLanguageCode(String? code) async {
    _languageCode = code;
    await save();
    notifyListeners();
  }

  bool isScenarioUnlocked(String id) => _unlockedScenarios.contains(id);
  bool isFeatureOwned(String id) => _ownedFeatures.contains(id);

  bool hasCompletedDifficulty(String scenarioId, String difficulty) {
    return _completedDifficulties[scenarioId]?.contains(difficulty) ?? false;
  }

  Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null) {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        _files = (map['files'] as int?) ?? 4;
        _research = (map['research'] as int?) ?? 12;
        _unlockedScenarios.addAll((map['unlockedScenarios'] as List? ?? []).cast<String>());
        _ownedFeatures.addAll((map['ownedFeatures'] as List? ?? []).cast<String>());
        _dailyStreak = (map['dailyStreak'] as int?) ?? 0;
        _dailyLastDate = map['dailyLastDate'] as String?;
        _languageCode = map['languageCode'] as String?;
        _tutorialDone = (map['tutorialDone'] as bool?) ?? false;
        _rewardedDay = (map['rewardedDay'] as String?) ?? '';
        _rewardedCount = (map['rewardedCount'] as int?) ?? 0;

        final diffMap = map['completedDifficulties'] as Map<String, dynamic>? ?? {};
        for (final e in diffMap.entries) {
          _completedDifficulties[e.key] = (e.value as List).cast<String>().toSet();
        }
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
  }

  Future<void> save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final diffMap = <String, List<String>>{};
      for (final e in _completedDifficulties.entries) {
        diffMap[e.key] = e.value.toList();
      }

      final data = {
        'files': _files,
        'research': _research,
        'unlockedScenarios': _unlockedScenarios.toList(),
        'ownedFeatures': _ownedFeatures.toList(),
        'completedDifficulties': diffMap,
        'dailyStreak': _dailyStreak,
        'dailyLastDate': _dailyLastDate,
        'languageCode': _languageCode,
        'tutorialDone': _tutorialDone,
        'rewardedDay': _rewardedDay,
        'rewardedCount': _rewardedCount,
      };

      await prefs.setString(_storageKey, jsonEncode(data));

      // Persist last 100 economy logs in test mode
      final logData = _economyLog.take(100).map((e) => e.toJson()).toList();
      await prefs.setString(_economyLogKey, jsonEncode(logData));
    } catch (e) {
      debugPrint('ProgressService save error: $e');
    }
  }

  void grantCurrencies({required int files, required int research, required String reason}) {
    if (files > 0) {
      _files = (_files + files).clamp(0, 999);
      _log(type: 'grant', currency: 'files', amount: files, reason: reason, newBalance: _files);
    }
    if (research > 0) {
      _research = (_research + research).clamp(0, 9999);
      _log(type: 'grant', currency: 'research', amount: research, reason: reason, newBalance: _research);
    }
    notifyListeners();
    save();
  }

  bool spendFiles(int cost, {required String reason}) {
    if (_files < cost) return false;
    _files -= cost;
    _log(type: 'spend', currency: 'files', amount: cost, reason: reason, newBalance: _files);
    notifyListeners();
    save();
    return true;
  }

  bool spendResearch(int cost, {required String reason}) {
    if (_research < cost) return false;
    _research -= cost;
    _log(type: 'spend', currency: 'research', amount: cost, reason: reason, newBalance: _research);
    notifyListeners();
    save();
    return true;
  }

  void unlockScenario(String id, int cost) {
    if (spendFiles(cost, reason: 'Unlock scenario $id')) {
      _unlockedScenarios.add(id);
      notifyListeners();
      save();
    }
  }

  void unlockLabFeature(String id, int cost) {
    if (spendResearch(cost, reason: 'Unlock lab feature $id')) {
      _ownedFeatures.add(id);
      notifyListeners();
      save();
    }
  }

  void recordMatchWin({
    required String scenarioId,
    required String difficulty,
    required int filesReward,
    required int researchReward,
  }) {
    _completedDifficulties.putIfAbsent(scenarioId, () => <String>{}).add(difficulty);
    grantCurrencies(
      files: filesReward,
      research: researchReward,
      reason: 'Win $scenarioId ($difficulty)',
    );
  }

  void recordDailyComplete({required int filesReward, required int researchReward, required String dateStr}) {
    if (_dailyLastDate != dateStr) {
      _dailyStreak++;
      _dailyLastDate = dateStr;
      grantCurrencies(
        files: filesReward,
        research: researchReward,
        reason: 'Daily Challenge streak $_dailyStreak',
      );
    }
  }

  void _log({
    required String type,
    required String currency,
    required int amount,
    required String reason,
    required int newBalance,
  }) {
    _economyLog.insert(
      0,
      EconomyLogEntry(
        timestamp: DateTime.now(),
        type: type,
        currency: currency,
        amount: amount,
        reason: reason,
        newBalance: newBalance,
      ),
    );
  }
}

