import 'dart:convert';
import 'package:flutter/services.dart';

class GameRepository {
  GameRepository._();
  static final GameRepository instance = GameRepository._();

  Map<String, dynamic>? _scenariosJson;
  Map<String, dynamic>? _regionsJson;
  Map<String, dynamic>? _balanceJson;
  Map<String, dynamic>? _abilitiesRescuerJson;
  Map<String, dynamic>? _abilitiesRogueJson;
  Map<String, dynamic>? _labFeaturesJson;
  Map<String, dynamic>? _freeStrikesJson;
  Map<String, dynamic>? _economyJson;
  Map<String, dynamic>? _adsConfigJson;
  Map<String, dynamic>? _actionsJson;
  Map<String, dynamic>? _networkJson;
  Map<String, dynamic>? _aiTypesJson;
  Map<String, dynamic>? _freePlayJson;
  Map<String, dynamic>? _labSlotsJson;
  Map<String, dynamic>? _freeEventsJson;

  bool _isLoaded = false;
  bool get isLoaded => _isLoaded;

  Future<void> loadAll() async {
    if (_isLoaded) return;

    _scenariosJson = jsonDecode(await rootBundle.loadString('data/scenarios.json')) as Map<String, dynamic>;
    _regionsJson = jsonDecode(await rootBundle.loadString('data/regions.json')) as Map<String, dynamic>;
    _balanceJson = jsonDecode(await rootBundle.loadString('data/balance.json')) as Map<String, dynamic>;
    _abilitiesRescuerJson = jsonDecode(await rootBundle.loadString('data/abilities_rescuer.json')) as Map<String, dynamic>;
    _abilitiesRogueJson = jsonDecode(await rootBundle.loadString('data/abilities_rogue.json')) as Map<String, dynamic>;
    _labFeaturesJson = jsonDecode(await rootBundle.loadString('data/lab_features.json')) as Map<String, dynamic>;
    _economyJson = jsonDecode(await rootBundle.loadString('data/economy.json')) as Map<String, dynamic>;
    _adsConfigJson = jsonDecode(await rootBundle.loadString('data/ads_config.json')) as Map<String, dynamic>;
    _actionsJson = jsonDecode(await rootBundle.loadString('data/actions.json')) as Map<String, dynamic>;

    _networkJson = jsonDecode(await rootBundle.loadString('data/network.json')) as Map<String, dynamic>;

    _aiTypesJson = jsonDecode(await rootBundle.loadString('data/ai_types.json')) as Map<String, dynamic>;
    _freePlayJson = jsonDecode(await rootBundle.loadString('data/free_play.json')) as Map<String, dynamic>;

    _labSlotsJson = jsonDecode(await rootBundle.loadString('data/lab_slots.json')) as Map<String, dynamic>;
    _freeEventsJson = jsonDecode(await rootBundle.loadString('data/free_events.json')) as Map<String, dynamic>;
    _freeStrikesJson = jsonDecode(await rootBundle.loadString('data/free_strikes.json')) as Map<String, dynamic>;

    _isLoaded = true;
  }

  List<Map<String, dynamic>> get scenarios =>
      (_scenariosJson?['scenarios'] as List? ?? []).cast<Map<String, dynamic>>();

  /// A scenario of scenarios.json or a free-play pseudo scenario of free_play.json.
  Map<String, dynamic>? getScenario(String id) {
    final plain = scenarios.cast<Map<String, dynamic>?>().firstWhere((s) => s?['id'] == id, orElse: () => null);
    if (plain != null) return plain;
    return _freeMemo[id] ??= _withFreeEvents(freeScenarios.cast<Map<String, dynamic>?>().firstWhere((s) => s?['id'] == id, orElse: () => null));
  }

  final Map<String, Map<String, dynamic>?> _freeMemo = {};

  /// A free scenario with the decision events of data/free_events.json for its role (the same merge the engine makes), so the
  /// match screen finds the text of every event the engine fires (G11i).
  Map<String, dynamic>? _withFreeEvents(Map<String, dynamic>? sc) {
    if (sc == null) return null;
    final extra = (_freeEventsJson?['events'] as List?)?.where((e) => (e as Map)['role'] == sc['role']).toList() ?? const [];
    if (extra.isEmpty) return sc;
    return {...sc, 'events': [...(sc['events'] as List), ...extra]};
  }

  List<Map<String, dynamic>> get freeScenarios => (_freePlayJson?['scenarios'] as List? ?? []).cast<Map<String, dynamic>>();

  /// Decoded data/regions.json as a whole (polygons, centroids, links, seaRoutes) for the world map.
  Map<String, dynamic> get regionsRaw => _regionsJson ?? const {};

  List<Map<String, dynamic>> get regionsData =>
      (_regionsJson?['regions'] as List? ?? []).cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get linksData =>
      (_regionsJson?['links'] as List? ?? []).cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get continentsData =>
      (_regionsJson?['continents'] as List? ?? []).cast<Map<String, dynamic>>();

  Map<String, dynamic> get balanceConstants =>
      (_balanceJson?['constants'] as Map<String, dynamic>?) ?? {};

  List<Map<String, dynamic>> abilitiesForRole(String role) {
    final src = role == 'rescuer' ? _abilitiesRescuerJson : _abilitiesRogueJson;
    return (src?['abilities'] as List? ?? []).cast<Map<String, dynamic>>();
  }

  List<Map<String, dynamic>> get labFeatures =>
      (_labFeaturesJson?['features'] as List? ?? []).cast<Map<String, dynamic>>();

  List<Map<String, dynamic>> get labBranches =>
      (_labFeaturesJson?['branches'] as List? ?? []).cast<Map<String, dynamic>>();

  Map<String, dynamic> get economy => _economyJson ?? {};

  Map<String, dynamic> get adsConfig => _adsConfigJson ?? {};

  /// data/network.json: fibre links, sea cables with landing points and the satellite orbit (G11b).
  Map<String, dynamic> get networkRaw => _networkJson ?? const {};

  /// data/ai_types.json: the six AI types (G11c).
  Map<String, dynamic> get aiTypesRaw => _aiTypesJson ?? const {};

  List<Map<String, dynamic>> get aiTypes => (_aiTypesJson?['types'] as List? ?? []).cast<Map<String, dynamic>>();

  /// data/lab_slots.json: the mandatory lab step, 5 slots x 3 options (G11c).
  Map<String, dynamic> get labSlotsRaw => _labSlotsJson ?? const {};

  List<Map<String, dynamic>> get labSlots => (_labSlotsJson?['slots'] as List? ?? []).cast<Map<String, dynamic>>();

  /// Every lab option of every slot, in slot order.
  List<Map<String, dynamic>> get labOptions =>
      [for (final s in labSlots) ...(s['options'] as List).cast<Map<String, dynamic>>()];

  /// Research cost of an option: by its index in the slot (6 / 10 / 14).
  int labOptionCost(Map<String, dynamic> option) =>
      ((_labSlotsJson?['costsResearch'] as List)[option['index'] as int] as num).toInt();

  /// data/free_play.json: the free-play pseudo scenarios (G11c).
  Map<String, dynamic> get freePlayRaw => _freePlayJson ?? const {};

  /// data/actions.json: strategic and local actions (D75) and the world rules (closures, economy, breach, status).
  Map<String, dynamic> get actionsRaw => _actionsJson ?? {};

  /// G12a: how many days ahead a strike is announced (data/free_strikes.json schedule.warnDays).
  int get strikeWarnDays => (((_freeStrikesJson?['schedule'] as Map?)?['warnDays']) as num? ?? 5).toInt();

  /// G11m: the adversary's big strikes (data/free_strikes.json): the texts of the warnings and of the windows.
  Map<String, dynamic>? strikeDef(String id) {
    for (final s in (_freeStrikesJson?['strikes'] as List? ?? const [])) {
      if ((s as Map)['id'] == id) return s.cast<String, dynamic>();
    }
    return null;
  }

  Map<String, dynamic> get fullData => {
        'scenarios': _scenariosJson ?? {},
        'regions': _regionsJson ?? {},
        'balance': _balanceJson ?? {},
        'abilities_rescuer': _abilitiesRescuerJson ?? {},
        'abilities_rogue': _abilitiesRogueJson ?? {},
        'lab_features': _labFeaturesJson ?? {},
        'economy': _economyJson ?? {},
        'ads_config': _adsConfigJson ?? {},
        'actions': _actionsJson ?? {},
        'ai_types': _aiTypesJson ?? {},
        'free_play': _freePlayJson ?? {},
        'free_events': _freeEventsJson ?? {},
        'free_strikes': _freeStrikesJson ?? {},
        'lab_slots': _labSlotsJson ?? {},
        'network': _networkJson ?? {},
      };
}
