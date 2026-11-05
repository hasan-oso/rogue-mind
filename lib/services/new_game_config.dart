import 'package:engine/engine.dart';
import 'game_repository.dart';

/// Everything the start sequence collects before a free-play match (docs/G11_SPEC.md section 2): role, AI type,
/// difficulty, the AI's name and the lab options taken into the match.
class NewGameConfig {
  NewGameConfig({
    this.role = 'rogue_ai',
    this.aiTypeId = 'chat',
    this.difficulty = 'normal',
    this.aiName = '',
    Map<String, String>? labPicks,
  }) : labPicks = labPicks ?? {};

  /// 'rogue_ai' (the player is the AI) or 'rescuer'.
  String role;

  /// The AI type the player plays (AI role). For the rescuer the enemy type is drawn from the match seed.
  String aiTypeId;

  /// normal / hard / expert.
  String difficulty;

  /// The AI's name (AI role); the rescuer is the agency.
  String aiName;

  /// slot id -> chosen option id (at most one per slot).
  final Map<String, String> labPicks;

  /// A lab option the player does not own, borrowed for this match only by an ad (placement 13); one per match.
  String? borrowedOptionId;

  /// A locked AI type played once by an ad (placement 14); one trial per match.
  String? trialTypeId;

  bool get isRescuer => role == 'rescuer';

  /// The free-play pseudo scenario (data/free_play.json) of the role.
  String get scenarioId => isRescuer ? 'free_rescuer' : 'free_rogue'; // l10n-ok: data ids

  /// The chosen lab options (data/lab_slots.json), in slot order.
  List<Map<String, dynamic>> chosenLabOptions(GameRepository repo) =>
      [for (final o in repo.labOptions) if (labPicks.containsValue(o['id'])) o];

  LabEffects labEffects(GameRepository repo) => LabEffects.fromOptions(chosenLabOptions(repo), role);
}

/// The AI's name: typed by the player (cleaned) or drawn from the syllables of data/ai_types.json.
class AiNames {
  AiNames._();

  static const int maxLength = 16;
  static final RegExp _allowed = RegExp(r'[^\p{L}\p{N} \-]', unicode: true);

  /// Letters of any script, digits, spaces and hyphens only; spaces collapsed; at most [maxLength] characters.
  static String sanitize(String raw) {
    var s = raw.replaceAll(_allowed, '').replaceAll(RegExp(r'\s+'), ' ').trim();
    if (s.length > maxLength) s = s.substring(0, maxLength).trimRight();
    return s;
  }

  /// A made-up technical name such as "Zevex-42" from the syllables in data/ai_types.json [nameParts].
  static String random(Map<String, dynamic> nameParts, int seed) {
    final rnd = Rng(seed);
    final pre = (nameParts['prefix'] as List).cast<String>();
    final suf = (nameParts['suffix'] as List).cast<String>();
    final max = (nameParts['maxNumber'] as num).toInt();
    return '${pre[rnd.nextInt(pre.length)]}${suf[rnd.nextInt(suf.length)]}-${1 + rnd.nextInt(max)}';
  }
}

/// Which AI types and roles the player may pick (G11c): the first type is free, the others open by beating the previous
/// type on Normal or by three ads (the ad unlock arrives with G11e; test builds can open everything in Settings).
class SetupAccess {
  SetupAccess._();

  static String? previousTypeId(List<Map<String, dynamic>> types, String id) {
    final i = types.indexWhere((t) => t['id'] == id);
    return i > 0 ? types[i - 1]['id'] as String : null;
  }
}
