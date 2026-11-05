import 'dart:convert';
import 'package:engine/engine.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'new_game_config.dart';

/// A match that can be continued (docs/G11_SPEC.md 3.2): the engine's complete state plus the choices of the start
/// sequence. One save at a time; it is written every 10 simulated days (D24), when the match is left and when the app goes
/// to the background, and removed when the match ends.
class MatchSave {
  MatchSave({
    required this.scenarioId,
    required this.difficulty,
    required this.seed,
    required this.config,
    required this.engineState,
    this.news = const [],
  });

  static const int version = 1;

  final String scenarioId;
  final String difficulty;
  final int seed;

  /// The start sequence's choices (null for a scenario match).
  final NewGameConfig? config;

  /// `MatchState.toJson()`.
  final Map<String, dynamic> engineState;

  /// The last headlines ({day, kind, id, text{ar,tr,en}}), so that the news bar is not empty after a resume.
  final List<Map<String, dynamic>> news;

  /// Day the match had reached.
  int get day => (engineState['day'] as num).toInt();

  MatchState get state => MatchState.fromJson(engineState);

  Map<String, dynamic> toJson() => {
        'version': version,
        'scenarioId': scenarioId,
        'difficulty': difficulty,
        'seed': seed,
        if (config != null)
          'config': {
            'role': config!.role,
            'aiTypeId': config!.aiTypeId,
            'difficulty': config!.difficulty,
            'aiName': config!.aiName,
            'labPicks': config!.labPicks,
          },
        'engine': engineState,
        'news': news,
      };

  factory MatchSave.fromJson(Map<String, dynamic> j) {
    if (j['version'] != version) throw FormatException('unknown match save version ${j['version']}');
    final c = j['config'] as Map<String, dynamic>?;
    return MatchSave(
      scenarioId: j['scenarioId'] as String,
      difficulty: j['difficulty'] as String,
      seed: (j['seed'] as num).toInt(),
      config: c == null
          ? null
          : NewGameConfig(
              role: c['role'] as String,
              aiTypeId: c['aiTypeId'] as String,
              difficulty: c['difficulty'] as String,
              aiName: c['aiName'] as String,
              labPicks: (c['labPicks'] as Map).cast<String, String>(),
            ),
      engineState: (j['engine'] as Map).cast<String, dynamic>(),
      news: ((j['news'] as List?) ?? const []).cast<Map<String, dynamic>>(),
    );
  }
}

/// Where the one saved match lives (SharedPreferences). Every call is safe to make when storage is unavailable.
class MatchSaveStore {
  MatchSaveStore._();
  static const String _key = 'zero_oversight_match_v1';

  /// Tells listeners (the menu) that a save appeared or went away.
  static final ValueNotifier<bool> hasSave = ValueNotifier<bool>(false);

  static Future<MatchSave?> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) {
        hasSave.value = false;
        return null;
      }
      final save = MatchSave.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      hasSave.value = true;
      return save;
    } catch (e) {
      debugPrint('MatchSaveStore.load: $e'); // a broken save is dropped, never fatal
      await clear();
      return null;
    }
  }

  static Future<void> save(MatchSave s) async {
    try {
      await (await SharedPreferences.getInstance()).setString(_key, jsonEncode(s.toJson()));
      hasSave.value = true;
    } catch (e) {
      debugPrint('MatchSaveStore.save: $e');
    }
  }

  static Future<void> clear() async {
    try {
      await (await SharedPreferences.getInstance()).remove(_key);
    } catch (_) {}
    hasSave.value = false;
  }
}
