import 'dart:math' as math;

import 'commands.dart';
import 'model/active_effect.dart';
import 'model/bubble.dart';
import 'model/global_vars.dart';
import 'model/lab_effects.dart';
import 'model/match_state.dart';
import 'model/region_state.dart';
import 'model/team_state.dart';
import 'rng.dart';
import 'rules/ai_types.dart';
import 'rules/effects.dart';
import 'rules/endings.dart';
import 'rules/network.dart';
import 'rules/rescuer.dart';
import 'rules/events.dart';
import 'rules/opponent.dart';
import 'rules/closures.dart';
import 'rules/roles.dart';
import 'rules/spread.dart';
import 'rules/strikes.dart';
import 'rules/tutorial.dart';

class Engine {
  Engine({
    required this.data,
    required this.scenarioId,
    this.difficulty = 'normal',
    LabEffects? labEffects,
    int? seed,
    this.ownedLabFeaturesCount = 0,
    this.aiTypeId,
    this.tutorial,
  })  : labEffects = labEffects ?? LabEffects(),
        seed = seed ?? DateTime.now().millisecondsSinceEpoch {
    _initNewMatch();
    // G12a: the lesson's facts of the first moment (see [TutorialScript])
    final t = tutorial;
    if (t != null) t.startFacts.forEach(_applyTutorialFact);
  }

  Engine.fromState({
    required this.data,
    required this.state,
  })  : scenarioId = state.scenarioId,
        difficulty = state.difficulty,
        labEffects = state.labEffects,
        seed = state.seed,
        ownedLabFeaturesCount = 0,
        tutorial = null,
        aiTypeId = state.aiTypeId {
    _initRules();
  }

  final Map<String, dynamic> data;
  final String scenarioId;
  final String difficulty;
  final LabEffects labEffects;
  final int seed;
  final int ownedLabFeaturesCount;

  /// The AI type of the match (data/ai_types.json). Free-play rescuer matches draw it from the seed when null.
  final String? aiTypeId;

  /// G12a: the script of a lesson (null in every real match: nothing below changes then).
  final TutorialScript? tutorial;

  /// Free play (docs/G11_SPEC.md): the pseudo scenarios of data/free_play.json.
  bool get isFree => scenarioId.startsWith('free_');

  late MatchState state;
  late SpreadSimulator _spreadSim;
  late Closures _closures;
  late RoleStepSimulator _roleSim;
  late OpponentSimulator _opponentSim;
  late EventSimulator _eventSim;

  /// G11m: the adversary's big strikes (free play only; null in the six scenarios).
  StrikeSimulator? _strikeSim;
  List<StrikePlanItem> get strikePlan => _strikeSim?.plan ?? const [];
  late EndingEvaluator _endingEvaluator;
  AiTypeRules _type = AiTypeRules.none;
  NetworkChannels? _network;
  RescuerRules? _rescuer;
  final Map<String, List<double>> _centroids = {};

  /// Rules of this match's AI type (neutral without a type).
  AiTypeRules get type => _type;

  // Active opponent parameters after difficulty & adaptive scaling
  double _oppParam1 = 1.0;
  double _oppParam2 = 1.0;
  double _oppParam3 = 1.0;
  double _oppParam4 = 1.0;

  Map<String, dynamic>? _scenarioMemo;

  /// The scenario of this match. A free-play scenario carries the decision events of data/free_events.json for its role too
  /// (G11i): they join its own events; the six scenarios of scenarios.json are never touched.
  Map<String, dynamic> get scenarioJson => _scenarioMemo ??= _buildScenario();

  Map<String, dynamic> _buildScenario() {
    final list = [
      ...(data['scenarios']['scenarios'] as List),
      ...((data['free_play'] as Map<String, dynamic>?)?['scenarios'] as List? ?? const []),
    ];
    final sc = list.firstWhere((s) => s['id'] == scenarioId) as Map<String, dynamic>;
    final extra = (data['free_events'] as Map<String, dynamic>?)?['events'] as List?;
    if (!isFree || extra == null) return sc;
    final mine = extra.where((e) => (e as Map)['role'] == sc['role']);
    return {...sc, 'events': [...(sc['events'] as List), ...mine]};
  }

  Map<String, dynamic> get balanceConstants =>
      data['balance']['constants'] as Map<String, dynamic>;

  /// data/actions.json `rules`: closures, economy, first-breach and status thresholds (D75).
  Map<String, dynamic> get rules => (data['actions'] as Map<String, dynamic>)['rules'] as Map<String, dynamic>;

  /// The strategic and local actions of data/actions.json.
  List<Map<String, dynamic>> get actionDefs =>
      ((data['actions'] as Map<String, dynamic>)['actions'] as List).cast<Map<String, dynamic>>();

  bool isAirportClosed(RegionState r) => _closures.airportClosed(state, r);
  bool isSeaportClosed(RegionState r) => _closures.seaportClosed(state, r);
  bool isBorderClosed(RegionState r) => _closures.borderClosed(state, r);

  /// calm / alert / closed.
  String regionStatus(RegionState r) => _closures.status(state, r);

  /// g9f: per-scenario calibration knobs live in balance.json `scenarioOverrides` (1.0 = the global constants).
  /// Keys: opponentPowerMult (all opponent parameters), locMult (AI progress: loss of control / autonomy), cmMult (human
  /// progress: containment / countermeasures).
  double scenarioOverride(String key) {
    final all = data['balance']['scenarioOverrides'] as Map<String, dynamic>?;
    final mine = all?[scenarioId] as Map<String, dynamic>?;
    final v = mine?[key];
    if (v == null) {
      throw StateError('balance.json scenarioOverrides.$scenarioId.$key is missing');
    }
    return (v as num).toDouble();
  }

  /// G11i: an optional key of the scenario's overrides (null when it has none): `incomeMult` (the daily points income) and
  /// `bubbleChance` (the chance of a bubble every day, instead of the global one) - only the free-play scenarios carry them.
  double? optionalOverride(String key) {
    final mine = (data['balance']['scenarioOverrides'] as Map<String, dynamic>?)?[scenarioId] as Map<String, dynamic>?;
    return (mine?[key] as num?)?.toDouble();
  }

  /// g9f: which opponent parameters the Hard/Expert multiplier scales (balance.json `difficultyScope`, per role).
  bool _difficultyScales(String role, String param) {
    // G11g: a free-play scenario may list its own scoped parameters in scenarioOverrides (`difficultyScope`)
    final own = ((data['balance']['scenarioOverrides'] as Map<String, dynamic>?)?[scenarioId] as Map<String, dynamic>?)?['difficultyScope'] as List?;
    if (own != null) return own.contains(param);
    final scope = data['balance']['difficultyScope'] as Map<String, dynamic>;
    return (scope[role] as List).contains(param);
  }

  void _initRules() {
    final regionList = (data['regions']['regions'] as List)
        .map((r) => RegionState.fromJson(r as Map<String, dynamic>))
        .toList();
    final links = SpreadSimulator.buildGraph(
      regionList,
      data['regions']['links'] as List,
    );

    _type = AiTypeRules.fromData(data['ai_types'] as Map<String, dynamic>?, state.aiTypeId, role: state.role, difficulty: difficulty);
    for (final r in (data['regions']['regions'] as List).cast<Map<String, dynamic>>()) {
      final c = (r['centroid'] as List).cast<num>();
      _centroids[r['id'] as String] = [c[0].toDouble(), c[1].toDouble()];
    }
    _closures = Closures(rules);
    final net = data['network'] as Map<String, dynamic>?;
    _network = isFree && net != null ? NetworkChannels.fromData(net) : null;
    _network?.isolationDelay = (((data['free_play'] as Map<String, dynamic>)['rescuerRules'] as Map)['isolationDelayDays'] as num).toInt();
    _rescuer = isFree && state.role == 'rescuer' ? RescuerRules.fromData(data['free_play'] as Map<String, dynamic>, _centroids, difficulty) : null;
    _spreadSim = SpreadSimulator(links: links, constants: balanceConstants, closures: _closures, network: _network);
    _roleSim = RoleStepSimulator(
      balanceConstants,
      rules: rules,
      locMult: scenarioOverride('locMult'),
      cmMult: scenarioOverride('cmMult'),
      autonomyMult: _type.autonomyMult * (state.role == 'rogue_ai' ? _type.difficultyMult(difficulty) : 1.0),
      incomeMult: (optionalOverride('incomeMult') ?? 1.0) * (isFree ? ((_scarcity('incomeByDifficulty') as Map<String, dynamic>)[difficulty] as num).toDouble() : 1.0),
      bubbleChance: optionalOverride('bubbleChance'),
    );
    _opponentSim = OpponentSimulator(
      constants: balanceConstants,
      links: links,
      scaleMovePeriod: _difficultyScales(scenarioJson['role'] as String, 'move_period'),
      campaignMult: _type.campaignMult,
    );
    _eventSim = EventSimulator(
      eventsJson: scenarioJson['events'] as List,
      milestonesJson: scenarioJson['milestones'] as List? ?? const [],
      tutorialStepsJson: scenarioJson['tutorialSteps'] as List? ?? const [],
      constants: balanceConstants,
      rules: rules,
    );
    final strikes = data['free_strikes'] as Map<String, dynamic>?;
    if (isFree && strikes != null && strikes.isNotEmpty) {
      _strikeSim = StrikeSimulator(
        config: strikes,
        role: scenarioJson['role'] as String,
        difficulty: difficulty,
        seed: seed,
        planOverride: tutorial == null ? null : _tutorialStrikePlan(strikes, scenarioJson['role'] as String),
      );
    }
    _endingEvaluator = EndingEvaluator(balanceConstants, freeRuleset: isFree);

    _calcOpponentParams();
  }

  void _calcOpponentParams() {
    final opp = scenarioJson['opponent'] as Map<String, dynamic>;
    final role = scenarioJson['role'] as String;

    // Difficulty multiplier (G11g: a free-play scenario may carry its own Hard / Expert multipliers in scenarioOverrides)
    final diffMults = balanceConstants['difficultyOpponentMult'] as List;
    final own = (data['balance']['scenarioOverrides'] as Map<String, dynamic>?)?[scenarioId] as Map<String, dynamic>?;
    double diffMult;
    switch (difficulty) {
      case 'expert':
        diffMult = (own?['difficultyExpertMult'] as num? ?? diffMults[2] as num).toDouble();
        break;
      case 'hard':
        diffMult = (own?['difficultyHardMult'] as num? ?? diffMults[1] as num).toDouble();
        break;
      default:
        diffMult = (diffMults[0] as num).toDouble();
        break;
    }

    // Adaptive difficulty (D15)
    final adaptive = scenarioJson['adaptiveDifficulty'] as Map<String, dynamic>?;
    var adaptMult = 1.0;
    if (adaptive != null && ownedLabFeaturesCount > 0) {
      final perOwned = (adaptive['perOwnedFeaturePct'] as num).toDouble();
      final capPct = (adaptive['capPct'] as num).toDouble();
      final addedPct = math.min(capPct, ownedLabFeaturesCount * perOwned);
      adaptMult = 1.0 + (addedPct / 100.0);
    }

    // Opponent speed reduction from labEffects
    var labSpeedMult = 1.0;
    if (labEffects.opponentSpeedPct != 0) {
      labSpeedMult += labEffects.opponentSpeedPct / 100.0;
    }

    // g9f: scenario power knob (balance.json) on every parameter; the difficulty multiplier only on the scoped ones.
    final sharedMult = adaptMult * labSpeedMult * scenarioOverride('opponentPowerMult');
    double p(String key) {
      final diff = _difficultyScales(role, key) ? diffMult : 1.0;
      return (opp[key] as num).toDouble() * diff * sharedMult;
    }

    if (role == 'rescuer') {
      _oppParam1 = p('ai_growth_rate');
      _oppParam2 = p('ai_stealth_base');
      _oppParam3 = p('ai_adaptation');
      _oppParam4 = p('ai_spread_rate');
    } else {
      _oppParam1 = p('human_response_rate');
      _oppParam2 = p('detection_sensitivity');
      _oppParam3 = p('regulation_speed');
      _oppParam4 = p('public_alarm_decay');
    }
  }

  void _initNewMatch() {
    final sc = scenarioJson;
    final rng = Rng(seed);
    final role = sc['role'] as String;

    // 1. Initial global variables
    final startCond = sc['startConditions'] as Map<String, dynamic>;
    final globalStart = startCond['globalStart'] as Map<String, dynamic>;
    final gVars = GlobalVars(
      lossOfControl: (globalStart['loss_of_control'] as num?)?.toDouble() ?? 0.0,
      publicTrust: (globalStart['public_trust'] as num?)?.toDouble() ?? 50.0,
      oversightGlobal: (globalStart['oversight_global'] as num?)?.toDouble() ?? 20.0,
      aiCapability: (globalStart['ai_capability'] as num?)?.toDouble() ?? 10.0,
      aiStealth: (globalStart['ai_stealth'] as num?)?.toDouble() ?? 30.0,
      attention: (globalStart['attention'] as num?)?.toDouble() ?? 0.0,
      containmentProgress: (globalStart['containment_progress'] as num?)?.toDouble() ?? 0.0,
      autonomyProgress: (globalStart['autonomy_progress'] as num?)?.toDouble() ?? 0.0,
      countermeasureProgress: (globalStart['countermeasure_progress'] as num?)?.toDouble() ?? 0.0,
      points: ((startCond['startPoints'] as num?)?.toDouble() ?? 10.0) +
          labEffects.startPointsAdd.toDouble(),
    );

    // Apply startVarAdd from labEffects
    for (final entry in labEffects.startVarAdd.entries) {
      gVars.setByName(entry.key, gVars.getByName(entry.key) + entry.value);
    }

    // 2. Load regions
    final regionsMap = <String, RegionState>{};
    for (final raw in (data['regions']['regions'] as List)) {
      final r = RegionState.fromJson(raw as Map<String, dynamic>);
      regionsMap[r.id] = r;
    }

    // 3. Visibility
    final baseVis = (startCond['visibilityPct'] as num).toInt();
    final totalVis = math.min(100, baseVis + labEffects.visibilityPctAdd);
    final allRegionList = regionsMap.values.toList();

    if (role == 'rogue_ai' || totalVis >= 100) {
      for (final r in allRegionList) {
        r.isRevealed = true;
      }
    } else {
      final countToReveal = math.min(
        allRegionList.length,
        ((allRegionList.length * totalVis) / 100).ceil() + labEffects.revealOnStart,
      );
      final shuffled = List<RegionState>.from(allRegionList);
      // Fisher-Yates with deterministic RNG
      for (var i = shuffled.length - 1; i > 0; i--) {
        final j = rng.nextInt(i + 1);
        final tmp = shuffled[i];
        shuffled[i] = shuffled[j];
        shuffled[j] = tmp;
      }
      for (var i = 0; i < countToReveal; i++) {
        shuffled[i].isRevealed = true;
      }
    }

    final economyStart = (rules['economyStart'] as num).toDouble();
    for (final r in allRegionList) {
      r.economy = economyStart;
    }

    // 4. Start regions
    final startIds = <String>[];
    final startRegionsList = startCond['startRegions'] as List;
    for (final sr in startRegionsList) {
      final tag = sr['tag'] as String;
      final count = sr['count'] as int;
      final pres = (sr['ai_presence'] as num).toDouble();

      final matching = allRegionList.where((r) => r.tags.contains(tag)).toList();
      matching.sort((a, b) => a.id.compareTo(b.id)); // Deterministic sort before shuffle
      for (var i = matching.length - 1; i > 0; i--) {
        final j = rng.nextInt(i + 1);
        final tmp = matching[i];
        matching[i] = matching[j];
        matching[j] = tmp;
      }
      for (var i = 0; i < math.min(count, matching.length); i++) {
        matching[i].aiPresence = pres;
        startIds.add(matching[i].id);
      }
    }

    state = MatchState(
      scenarioId: scenarioId,
      difficulty: difficulty,
      role: role,
      seed: seed,
      rng: rng,
      globalVars: gVars,
      regions: regionsMap,
      labEffects: labEffects,
      day: 0,
      startRegionIds: startIds,
      aiTypeId: aiTypeId ?? _drawEnemyType(role),
    );

    _initRules();

    // swarm enemy of a rescuer match: two more distant regions start infected too (the AI player's own swarm: see
    // ChooseStartRegion); the start news names them
    if (state.role == 'rescuer' && _type.extraStartRegions > 0 && startIds.isNotEmpty) {
      final extra = _pickDistantRegions(startIds.first, _type.extraStartRegions);
      for (final id in extra) {
        state.regions[id]!.aiPresence = state.regions[startIds.first]!.aiPresence;
        state.startRegionIds.add(id);
      }
    }

    // the player always knows where the AI began: its first region is shown from day 0 (fogged maps included)
    if (startIds.isNotEmpty) state.regions[startIds.first]!.isRevealed = true;

    // regions where the AI already stands at the start are not "first breaches"
    final breachAt = (rules['breachPresence'] as num).toDouble();
    for (final r in state.regions.values) {
      if (r.aiPresence >= breachAt) state.breachedRegionIds.add(r.id);
    }

    // rescuer (free play): authority and the idle teams
    _rescuer?.init(state, authorityBonus: state.labEffects.authorityStartAdd);

    // lab option "first ability free": granted at day 0 (the cheapest available one)
    if (state.labEffects.freeFirstAbility) {
      final id = _cheapestAvailableAbility();
      if (id != null) _applyBuyAbility(id, free: true);
    }

    // 5. Apply scenario modifiers on Day 0
    final mods = sc['modifiers'] as List? ?? const [];
    for (final m in mods) {
      final effects = m['effects'] as List;
      EffectApplier.applyAll(state, effects, source: 'modifier', sourceId: m['id'] as String);
    }
  }

  /// Applies a player command. Returns list of emitted events or [CommandRejected].
  List<EngineEvent> apply(Command cmd) {
    // The only command accepted after the end is the one-time second chance (g9e).
    final isSecondChance = cmd is ApplyAdReward && cmd.hookId == 'second_chance';
    if (state.ended && !isSecondChance) {
      return [const CommandRejected('Match has already ended')];
    }

    final events = _applyCommand(cmd);
    final t = tutorial;
    if (t != null) TutorialRunner(t).clampTeams(state); // G12a: a team sent in a lesson is on a short mission
    return events;
  }

  List<EngineEvent> _applyCommand(Command cmd) {
    switch (cmd) {
      case AdvanceDay():
        return step();

      case BuyAbility(abilityId: final id):
        return _applyBuyAbility(id);

      case ChooseEvent(eventId: final eId, choiceIndex: final cIdx):
        return _applyChooseEvent(eId, cIdx);

      case CollectBubble(bubbleId: final bId):
        return _applyCollectBubble(bId);

      case UseAction(abilityId: final abId, regionId: final regId):
        return _applyUseAction(abId, regId);

      case PerformAction(actionId: final aId, regionId: final regId):
        return _applyPerformAction(aId, regId);

      case SetIsolation(regionId: final rid, continent: final cont, channel: final ch, on: final on):
        if (_rescuer == null) return [const CommandRejected('Isolation belongs to the free-play rescuer')];
        if (!NetworkChannels.channels.contains(ch)) return [CommandRejected('Unknown channel: $ch')];
        if ((rid == null) == (cont == null)) return [const CommandRejected('Name a country or a continent')];
        return _rescuer!.setIsolation(state, regionId: rid, continent: cont, channel: ch, on: on);

      case SendTeam(teamId: final tid, regionId: final rid):
        if (_rescuer == null) return [const CommandRejected('Teams belong to the free-play rescuer')];
        return _rescuer!.sendTeam(state, tid, rid);

      case UseLiquidity(abilityId: final id):
        return _applyUseLiquidity(id);

      case ChooseStartRegion(regionId: final regId):
        return _applyChooseStartRegion(regId);

      case ApplyAdReward(hookId: final hId, payload: final p):
        return _applyAdReward(hId, p);
    }
  }

  /// The price of an ability in points (GAME_DESIGN §8): base x category x difficulty, lab discount, [priceFactor].
  int _costOf(Map<String, dynamic> ab, {double priceFactor = 1.0}) {
    final baseCost = (ab['baseCost'] as num).toDouble();
    final cat = ab['category'] as String;
    final catMults = scenarioJson['categoryCostMultipliers'] as Map<String, dynamic>;
    final catMult = (catMults[cat] as num?)?.toDouble() ?? 1.0;

    final diffMults = balanceConstants['difficultyCostMult'] as List;
    double diffCostMult;
    // g9f: the cost multiplier only applies when difficultyScope lists 'cost' for this role.
    switch (_difficultyScales(state.role, 'cost') ? difficulty : 'normal') {
      case 'expert':
        diffCostMult = (diffMults[2] as num).toDouble();
        break;
      case 'hard':
        diffCostMult = (diffMults[1] as num).toDouble();
        break;
      default:
        diffCostMult = (diffMults[0] as num).toDouble();
        break;
    }

    var cost = (baseCost * catMult * diffCostMult).round();
    if (labEffects.abilityCostPct != 0) {
      cost = (cost * (1.0 + labEffects.abilityCostPct / 100.0)).round();
    }
    // G11m, scarcity (free play only): every ability already owned makes the next one dearer
    if (isFree) {
      final esc = (_scarcity('priceEscalationPerOwned') as Map<String, dynamic>)[difficulty] as num;
      cost = (cost * (1.0 + esc.toDouble() * state.ownedAbilityIds.length)).round();
    }
    if (priceFactor != 1.0) cost = (cost * priceFactor).round();
    if (cost < 1) cost = 1;
    return cost;
  }

  /// data/balance.json constants.scarcity (G11m): `priceEscalationPerOwned` and `incomeByDifficulty`, each by difficulty.
  dynamic _scarcity(String key) {
    final s = balanceConstants['scarcity'] as Map<String, dynamic>?;
    final v = s?[key];
    if (v == null) throw StateError('balance.json constants.scarcity.$key is missing');
    return v;
  }

  /// What [abilityId] costs the player now (null for an unknown id): for the AI screen.
  int? abilityCostOf(String abilityId, {double priceFactor = 1.0}) {
    final list = (state.role == 'rescuer' ? data['abilities_rescuer']['abilities'] : data['abilities_rogue']['abilities']) as List;
    final ab = list.cast<Map<String, dynamic>?>().firstWhere((a) => a?['id'] == abilityId, orElse: () => null);
    return ab == null ? null : _costOf(ab, priceFactor: priceFactor);
  }

  List<EngineEvent> _applyBuyAbility(String abilityId, {double priceFactor = 1.0, bool free = false}) {
    if (state.ownedAbilityIds.contains(abilityId)) {
      return [const CommandRejected('Ability already owned')];
    }

    final abilitiesList = (state.role == 'rescuer'
        ? data['abilities_rescuer']['abilities']
        : data['abilities_rogue']['abilities']) as List;

    final ab = abilitiesList.cast<Map<String, dynamic>?>().firstWhere(
          (a) => a?['id'] == abilityId,
          orElse: () => null,
        );

    if (ab == null) return [CommandRejected('Ability not found: $abilityId')];

    // Check prerequisites
    final requires = ab['requires'] as List? ?? const [];
    for (final req in requires) {
      if (!state.ownedAbilityIds.contains(req as String)) {
        return [CommandRejected('Missing prerequisite: $req')];
      }
    }

    // Check conflicts (D28)
    final conflicts = ab['conflicts'] as List? ?? const [];
    for (final conf in conflicts) {
      if (state.ownedAbilityIds.contains(conf as String)) {
        return [CommandRejected('Conflicting ability already owned: $conf')];
      }
    }

    var cost = _costOf(ab, priceFactor: priceFactor);
    if (free) cost = 0;

    if (state.globalVars.points < cost) {
      return [CommandRejected('Not enough points: need $cost, have ${state.globalVars.points}')];
    }

    state.globalVars.points -= cost;
    state.ownedAbilityIds.add(abilityId);

    // Apply immediate effects
    final effects = ab['effects'] as List? ?? const [];
    EffectApplier.applyAll(state, effects, source: 'ability', sourceId: abilityId);

    // Accumulate rates
    final rates = ab['rates'] as Map<String, dynamic>? ?? const {};
    for (final entry in rates.entries) {
      final key = entry.key;
      final val = (entry.value as num).toDouble();
      state.rates[key] = (state.rates[key] ?? 0.0) + val;

      // Reveal unrevealed regions immediately if reveal rate (DATA_SPEC §4)
      if (key == 'reveal') {
        final toReveal = val.ceil();
        final unrevealed = state.regions.values.where((r) => !r.isRevealed).toList();
        for (var i = 0; i < math.min(toReveal, unrevealed.length); i++) {
          unrevealed[i].isRevealed = true;
        }
      }
    }

    return [AbilityBought(abilityId)];
  }

  List<EngineEvent> _applyChooseEvent(String eventId, int choiceIndex) {
    if (state.pendingEvent == null || state.pendingEvent!['id'] != eventId) {
      return [const CommandRejected('No such pending event')];
    }

    final choices = state.pendingEvent!['choices'] as List;
    if (choiceIndex < 0 || choiceIndex >= choices.length) {
      return [const CommandRejected('Invalid choice index')];
    }

    final choice = choices[choiceIndex] as Map<String, dynamic>;
    final costPoints = choice['costPoints'] as int? ?? 0;
    if (state.globalVars.points < costPoints) {
      return [const CommandRejected('Not enough points for choice')];
    }

    state.globalVars.points -= costPoints;

    // Apply event effects first, then choice effects (GAME_DESIGN §9)
    final eventEffects = state.pendingEvent!['effects'] as List? ?? const [];
    EffectApplier.applyAll(state, eventEffects, source: 'event', sourceId: eventId);

    final choiceEffects = choice['effects'] as List? ?? const [];
    EffectApplier.applyAll(
      state,
      choiceEffects,
      source: 'choice',
      sourceId: '${eventId}_c$choiceIndex',
    );

    state.pendingEvent = null;
    return [];
  }

  List<EngineEvent> _applyCollectBubble(String bubbleId) {
    final idx = state.bubbles.indexWhere((b) => b.id == bubbleId);
    if (idx < 0) return [const CommandRejected('Bubble not found')];

    final b = state.bubbles.removeAt(idx);
    if (b.isAlert) {
      if (state.role == 'rescuer') {
        state.globalVars.attention += b.value;
      } else {
        state.globalVars.attention -= b.value;
      }
    } else {
      state.globalVars.points += b.value;
    }

    return [];
  }

  List<EngineEvent> _applyUseAction(String abilityId, String regionId) {
    if (!state.ownedAbilityIds.contains(abilityId)) {
      return [const CommandRejected('Ability not owned')];
    }
    final target = state.regions[regionId];
    if (target == null) return [const CommandRejected('Region not found')];

    final cd = state.cooldowns['action_$abilityId'] ?? 0;
    if (cd > 0) return [const CommandRejected('Action is on cooldown')];

    // Find ability
    final abilitiesList = (state.role == 'rescuer'
        ? data['abilities_rescuer']['abilities']
        : data['abilities_rogue']['abilities']) as List;
    final ab = abilitiesList.cast<Map<String, dynamic>>().firstWhere(
          (a) => a['id'] == abilityId,
        );

    final act = ab['action'] as Map<String, dynamic>?;
    if (act == null) return [const CommandRejected('Ability has no action')];

    final cost = act['costPoints'] as int;
    if (state.globalVars.points < cost) {
      return [const CommandRejected('Not enough points for action')];
    }

    final adjRequired = act['adjacencyRequired'] as bool? ?? false;
    if (adjRequired) {
      // Must be adjacent to an active presence region
      final incoming = _spreadSim.links[regionId] ?? const [];
      final hasActiveNeighbor = incoming.any((l) => state.regions[l.targetId]!.aiPresence > 10);
      if (!hasActiveNeighbor) {
        return [const CommandRejected('Action requires adjacency to an active presence region')];
      }
    }

    state.globalVars.points -= cost;
    final cdDays = _shortenCooldown(act['cooldownDays'] as int);
    state.cooldowns['action_$abilityId'] = cdDays;

    final varName = act['var'] as String;
    final val = (act['value'] as num).toDouble();
    final cur = target.getByName(varName);
    target.setByName(varName, cur + val);

    return [ActionUsedEvent(abilityId: abilityId, regionId: regionId)];
  }

  /// Why [actionId] cannot be performed now (for the UI and for CommandRejected): points, cooldown, trust gate or a
  /// requirement. Null when it can.
  String? actionBlock(String actionId, [String? regionId]) {
    final def = actionDefs.where((a) => a['id'] == actionId).firstOrNull;
    if (def == null) return 'unknown';
    if (def['role'] != state.role) return 'role';
    final local = def['scope'] == 'local';
    RegionState? region;
    if (local) {
      region = regionId == null ? null : state.regions[regionId];
      if (region == null) return 'region';
    }
    final key = local ? 'action_a_$actionId@$regionId' : 'action_a_$actionId';
    if ((state.cooldowns[key] ?? 0) > 0) return 'cooldown';
    if (state.globalVars.points < (def['costPoints'] as num).toDouble()) return 'points';
    final gate = (rules['harshTrustGate'] as num).toDouble();
    if (def['harsh'] == true) {
      final trust = local ? region!.trust : state.globalVars.publicTrust;
      if (trust < gate) return 'trust';
    }
    final req = def['requires'] as Map<String, dynamic>?;
    if (req != null) {
      final minOg = req['minOversightGlobal'] as num?;
      if (minOg != null && state.globalVars.oversightGlobal < minOg) return 'requires';
      final maxSt = req['maxStealth'] as num?;
      if (maxSt != null && state.globalVars.aiStealth >= maxSt) return 'requires';
      final seaP = req['seaLinkPresence'] as num?;
      if (seaP != null) {
        final incoming = _spreadSim.links[regionId] ?? const [];
        final ok = incoming.any((l) => l.sea && state.regions[l.targetId]!.aiPresence >= seaP);
        if (!ok) return 'requires';
      }
    }
    return null;
  }

  List<EngineEvent> _applyPerformAction(String actionId, String? regionId) {
    final block = actionBlock(actionId, regionId);
    if (block != null) return [CommandRejected('Action blocked: $block')];
    final def = actionDefs.firstWhere((a) => a['id'] == actionId);
    final local = def['scope'] == 'local';

    state.globalVars.points -= (def['costPoints'] as num).toDouble();
    final cdMult = EffectApplier.getMulMultiplier(state, 'action_cooldown');
    final cd = def['once'] == true ? 999 : _shortenCooldown(((def['cooldownDays'] as num) * cdMult).round());
    state.cooldowns[local ? 'action_a_$actionId@$regionId' : 'action_a_$actionId'] = cd;

    List<dynamic> resolved(List<dynamic> effects) => [
          for (final e in effects)
            {
              ...(e as Map<String, dynamic>),
              if (e['target'] == '@region') 'target': {'region': regionId},
            },
        ];

    EffectApplier.applyAll(state, resolved(def['effects'] as List), source: 'action', sourceId: 'act_${actionId}_${state.day}');
    var i = 0;
    for (final c in (def['chance'] as List? ?? const [])) {
      i++;
      if (state.rng.nextDouble() < (c['probability'] as num).toDouble()) {
        EffectApplier.applyAll(state, resolved(c['effects'] as List), source: 'action', sourceId: 'act_${actionId}_${state.day}_c$i');
      }
    }
    if (def['reveals'] == true && regionId != null) state.regions[regionId]!.isRevealed = true;
    for (final r in state.regions.values) {
      r.clampAll();
    }
    state.globalVars.clampAll((balanceConstants['pointsMax'] as num).toDouble());
    // a harsh action in a country that does not trust the agency costs authority (rebellion, G11d)
    final rebellion = def['harsh'] == true && regionId != null && _rescuer != null
        ? _rescuer!.onHarsh(state, state.regions[regionId]!)
        : const <EngineEvent>[];
    return [ActionPerformed(actionId: actionId, regionId: regionId), ...rebellion];
  }

  /// G17: the adversary has not been discovered yet. Its progress is under `undetectedBelowPct`; and, for the AI player, the human
  /// response is also held back as "undetected" until the first day of the level (`discoveryMinDay*`: normal 20, hard 15, expert 10)
  /// unless the player did something visible (the world's attention reached `discoveryVisibleAttention`). The baseline drift of the
  /// countermeasures alone used to cross the 2% line on day 4 of a quiet match.
  bool get adversaryUndetected {
    final progress = state.role == 'rescuer' ? state.globalVars.lossOfControl : state.globalVars.countermeasureProgress;
    if (progress < (rules['undetectedBelowPct'] as num).toDouble()) return true;
    if (state.role == 'rescuer' || !isFree) return false;
    final minDay = (rules[switch (difficulty) { 'hard' => 'discoveryMinDayHard', 'expert' => 'discoveryMinDayExpert', _ => 'discoveryMinDayNormal' }] as num).toInt();
    return state.day < minDay && state.globalVars.attention < (rules['discoveryVisibleAttention'] as num).toDouble();
  }

  /// Second chance (ads_config endOfMatch.secondChance): after a loss by loss of control / complete countermeasures
  /// (never a time-out) the match reopens once, with the loss variable pulled back.
  List<EngineEvent> _applySecondChance() {
    final cfg = ((data['ads_config'] as Map<String, dynamic>)['endOfMatch'] as Map<String, dynamic>)['secondChance']
        as Map<String, dynamic>;
    if (cfg['enabled'] != true) return [const CommandRejected('Second chance is disabled')];
    final lost = state.endResult == 'lose' || state.endResult == 'narrowLose';
    if (!state.ended || !lost) return [const CommandRejected('Second chance is only available after a loss')];
    if (state.endReason == 'time_expired') return [const CommandRejected('Second chance cannot undo a time-out')];
    if (state.secondChanceUsed) return [const CommandRejected('Second chance already used')];
    if (state.role != 'rescuer' && _type.noSecondChance) return [const CommandRejected('This AI type has no second chance')];
    final minDay = (cfg['minDay'] as num?)?.toInt() ?? 0;
    if (state.day < minDay) return [const CommandRejected('Second chance is not available yet')];

    final eff = cfg['effect'] as Map<String, dynamic>;
    if (state.role == 'rescuer') {
      final reset = (eff['lossOfControlResetTo'] as num).toDouble();
      if (state.globalVars.lossOfControl > reset) state.globalVars.lossOfControl = reset;
      final back = _rescuer?.secondChanceAuthority;
      if (back != null && state.globalVars.authority < back) state.globalVars.authority = back;
    } else {
      final cut = (eff['countermeasureCut'] as num).toDouble();
      state.globalVars.countermeasureProgress = math.max(0.0, state.globalVars.countermeasureProgress - cut);
      // G13: "the world remembers": the AI's second chance leaves a trace (more attention, less trust)
      state.globalVars.attention += (eff['aiAttentionAdd'] as num?)?.toDouble() ?? 0.0;
      state.globalVars.publicTrust -= (eff['aiTrustCut'] as num?)?.toDouble() ?? 0.0;
      state.globalVars.clampAll((balanceConstants['pointsMax'] as num).toDouble());
    }
    state.ended = false;
    state.endResult = null;
    state.endReason = null;
    state.secondChanceUsed = true;
    return [];
  }

  List<EngineEvent> _applyAdReward(String hookId, Map<String, dynamic>? payload) {
    if (hookId == 'second_chance') return _applySecondChance();
    final adsCfg = data['ads_config'] as Map<String, dynamic>;
    final caps = adsCfg['caps'] as Map<String, dynamic>;
    final maxPerMatch = caps['rewardedPerMatch'] as int;

    if (state.adsUsedThisMatch >= maxPerMatch) {
      return [const CommandRejected('Max rewarded ads per match reached')];
    }

    final rewardedHooks = adsCfg['rewarded'] as Map<String, dynamic>;
    if (!rewardedHooks.containsKey(hookId)) {
      return [CommandRejected('Unknown rewarded hook: $hookId')];
    }

    final hook = rewardedHooks[hookId] as Map<String, dynamic>;
    if (hook['enabled'] != true) {
      return [const CommandRejected('Ad hook is disabled')];
    }

    // G11e: validate the new rewards before they are counted (a refused request must not use up an ad)
    final pre = _preCheckAdReward(hook['effect'] as Map<String, dynamic>, payload);
    if (pre != null) return [CommandRejected(pre)];

    state.adsUsedThisMatch++;
    final eff = hook['effect'] as Map<String, dynamic>;
    final kind = eff['kind'] as String;
    // G11g: the rescuer's points are on a much smaller scale (its prices are 3-20), so a hook may carry its own `rescuerValue`
    final double val = (((state.role == 'rescuer' ? eff['rescuerValue'] : null) ?? eff['value']) as num).toDouble();
    final revealed = <String>[];
    var amount = val;

    switch (kind) {
      case 'points_add':
        state.globalVars.points += val;
        break;
      case 'opponent_pause_days':
        final cur = state.cooldowns['opponent_paused_days'] ?? 0;
        state.cooldowns['opponent_paused_days'] = cur + val.toInt();
        break;
      case 'reveal_regions_and_next_event':
        final unrev = state.regions.values.where((r) => !r.isRevealed).toList();
        for (var i = 0; i < math.min(val.toInt(), unrev.length); i++) {
          unrev[i].isRevealed = true;
          revealed.add(unrev[i].id);
        }
        break;
      case 'presence_shift_best_region':
        if (state.role == 'rescuer') {
          // Cut presence in region with highest presence
          final highest = state.regions.values.toList()
            ..sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
          highest.first.aiPresence -= val;
          if (highest.first.aiPresence < 0) highest.first.aiPresence = 0;
        } else {
          // Boost presence in region with highest compute
          final highest = state.regions.values.toList()
            ..sort((a, b) => b.compute.compareTo(a.compute));
          highest.first.aiPresence += val;
        }
        break;
      case 'speed_unlock':
        state.unlockedSpeeds.add(val.toInt());
        break;
      case 'reveal_region':
        state.regions[payload!['regionId'] as String]!.isRevealed = true;
        revealed.add(payload['regionId'] as String);
        break;
      case 'extra_team':
        state.teams.add(TeamState(id: state.teams.length));
        break;
      case 'undo_half':
        amount = _undoAbility(payload!['abilityId'] as String, val / 100.0).toDouble();
        break;
      case 'points_pct':
        // Advisor
        final durationSec = eff['durationSec'] as int? ?? 180;
        // In simulation, advisor gives 3 minutes (≈ 60 game days at 3s/day)
        state.rates['points_pct'] = (state.rates['points_pct'] ?? 0.0) + val;
        state.activeEffects.add(
          ActiveEffect(
            id: 'advisor_boost',
            target: 'global',
            variable: 'points',
            op: 'add',
            value: 0,
            remainingDays: (durationSec / 3.0).ceil(),
          ),
        );
        break;
    }

    return [AdRewardApplied(hookId: hookId, kind: kind, value: amount, regionIds: revealed)];
  }

  /// Why a G11e ad reward cannot be given now (null when it can).
  String? _preCheckAdReward(Map<String, dynamic> eff, Map<String, dynamic>? payload) {
    final v = (eff['value'] as num).toInt();
    switch (eff['kind']) {
      case 'speed_unlock':
        if (state.unlockedSpeeds.contains(v)) return 'This speed is already unlocked';
        if (v == 4 && !state.unlockedSpeeds.contains(2)) return 'Speed x4 needs x2 first';
        return null;
      case 'reveal_region':
        final r = state.regions[payload?['regionId']];
        if (r == null) return 'Name a country';
        if (r.isRevealed) return 'This country is already known';
        return null;
      case 'extra_team':
        final rescuer = _rescuer;
        if (rescuer == null) return 'Teams belong to the free-play rescuer';
        if (state.teams.length >= rescuer.teamsMax) return 'No more teams';
        if (state.teams.any((t) => t.isIdle)) return 'A team is free';
        return null;
      case 'undo_half':
        if (!state.ownedAbilityIds.contains(payload?['abilityId'])) return 'You do not own this ability';
        return null;
    }
    return null;
  }

  /// "Undo at half price" (placement 10): the ability is taken back, its rates removed, [refund] of its price returned.
  /// One-off immediate effects it already applied stay (they cannot be unwound).
  int _undoAbility(String abilityId, double refund) {
    final list = (state.role == 'rescuer' ? data['abilities_rescuer']['abilities'] : data['abilities_rogue']['abilities']) as List;
    final ab = list.cast<Map<String, dynamic>>().firstWhere((a) => a['id'] == abilityId);
    state.ownedAbilityIds.remove(abilityId);
    for (final e in ((ab['rates'] as Map?) ?? const {}).entries) {
      state.rates[e.key as String] = (state.rates[e.key] ?? 0.0) - (e.value as num).toDouble();
    }
    final back = (_costOf(ab) * refund).round();
    state.globalVars.points += back;
    return back;
  }

  /// Rescuer only, day 0, once: the first base. The region is revealed and gets a little oversight and trust.
  List<EngineEvent> _applyChooseStartRegion(String regionId) {
    if (state.role != 'rescuer' && !(state.role == 'rogue_ai' && isFree)) {
      return [const CommandRejected('Only the rescuer (and the free-play AI) chooses a start region')];
    }
    if (state.day != 0 || state.baseRegionId != null) return [const CommandRejected('The start region is already chosen')];
    final r = state.regions[regionId];
    if (r == null) return [const CommandRejected('Region not found')];
    if (state.role == 'rogue_ai') {
      // the AI begins in the chosen country (and, for a swarm, in two distant ones the engine adds)
      state.baseRegionId = regionId;
      final presence = (rules['freeStartPresence'] as num).toDouble() + state.labEffects.startPresenceAdd;
      r.aiPresence = presence;
      r.isRevealed = true;
      state.startRegionIds
        ..clear()
        ..add(regionId);
      state.breachedRegionIds.add(regionId);
      final extra = _pickDistantRegions(regionId, _type.extraStartRegions);
      for (final id in extra) {
        final x = state.regions[id]!;
        x.aiPresence = presence;
        x.isRevealed = true;
        state.startRegionIds.add(id);
        state.breachedRegionIds.add(id);
      }
      return [StartRegionChosen(regionId), if (extra.isNotEmpty) StartRegionsExtended(extra)];
    }
    state.baseRegionId = regionId;
    r.isRevealed = true;
    r.oversight += (rules['startBaseOversight'] as num).toDouble();
    r.trust += (rules['startBaseTrust'] as num).toDouble();
    r.clampAll();
    return [StartRegionChosen(regionId)];
  }

  /// Free-play rescuer matches: the enemy type is drawn from the seed (a separate stream, the match RNG is untouched).
  String? _drawEnemyType(String role) {
    if (!isFree || role != 'rescuer') return null;
    final types = ((data['ai_types'] as Map<String, dynamic>?)?['types'] as List?) ?? const [];
    if (types.isEmpty) return null;
    final r = Rng(seed ^ 0x5eed5);
    return (types[r.nextInt(types.length)] as Map<String, dynamic>)['id'] as String;
  }

  double _degDistance(String a, String b) {
    final ca = _centroids[a]!, cb = _centroids[b]!;
    var dx = (ca[0] - cb[0]).abs();
    if (dx > 180) dx = 360 - dx;
    final dy = ca[1] - cb[1];
    return math.sqrt(dx * dx + dy * dy);
  }

  /// [count] regions at least `minStartDistanceDeg` from [anchor] and from each other, picked with the match RNG.
  List<String> _pickDistantRegions(String anchor, int count) {
    if (count <= 0) return const [];
    final minD = _type.minStartDistanceDeg;
    final chosen = <String>[];
    final ids = state.regions.keys.toList()..sort();
    for (var k = 0; k < count; k++) {
      final ok = ids.where((id) => id != anchor && !chosen.contains(id) && _degDistance(id, anchor) >= minD && chosen.every((c) => _degDistance(id, c) >= minD)).toList();
      if (ok.isEmpty) break;
      chosen.add(ok[state.rng.nextInt(ok.length)]);
    }
    return chosen;
  }

  /// Research type, "learning": the cheapest ability whose prerequisites hold and that conflicts with nothing is
  /// granted for free. Returns its id, or null when nothing is available.
  String? _cheapestAvailableAbility() {
    final list = (state.role == 'rescuer' ? data['abilities_rescuer']['abilities'] : data['abilities_rogue']['abilities'] as List)
        .cast<Map<String, dynamic>>();
    final catMults = scenarioJson['categoryCostMultipliers'] as Map<String, dynamic>;
    String? best;
    var bestCost = double.infinity;
    for (final ab in list) {
      final id = ab['id'] as String;
      if (state.ownedAbilityIds.contains(id)) continue;
      if (!((ab['requires'] as List? ?? const []).every((r) => state.ownedAbilityIds.contains(r)))) continue;
      if ((ab['conflicts'] as List? ?? const []).any((c) => state.ownedAbilityIds.contains(c))) continue;
      final cost = (ab['baseCost'] as num).toDouble() * ((catMults[ab['category']] as num?)?.toDouble() ?? 1.0);
      if (cost < bestCost) {
        bestCost = cost;
        best = id;
      }
    }
    return best;
  }

  List<EngineEvent> _applyUseLiquidity(String abilityId) {
    final period = _type.liquidityPeriodDays;
    if (period == null || state.role != 'rogue_ai') return [const CommandRejected('Liquidity belongs to the finance AI')];
    if (state.day < (state.cooldowns['liquidity_ready_day'] ?? 0)) return [const CommandRejected('Liquidity is not ready yet')];
    final events = _applyBuyAbility(abilityId, priceFactor: _type.liquidityDiscount);
    if (events.any((e) => e is AbilityBought)) state.cooldowns['liquidity_ready_day'] = state.day + period;
    return events;
  }

  /// Today's authority loss by cause (null outside the free-play rescuer).
  /// The most teams the free-play rescuer may have (0 outside it).
  int get teamsMax => _rescuer?.teamsMax ?? 0;

  ({double attention, double spread, double isolation, double total})? get authorityBreakdown => _rescuer?.authorityBreakdown(state);

  /// Days a team needs to reach [regionId] (null outside the free-play rescuer).
  int? teamTravelDays(String regionId) => _rescuer?.travelDays(state, regionId);

  /// G11o: days left before the isolation of [channel] in [regionId] may be cancelled (0 when it can).
  int isolationLockedDaysLeft(String regionId, String channel) => _rescuer?.lockedDaysLeft(state, regionId, channel) ?? 0;

  /// G11p: is the isolation of [channel] in [regionId] justified (a known infected country, or a whole continent that holds one)?
  bool isolationJustified(String regionId, String channel) => _rescuer?.isJustified(state, regionId, channel) ?? false;

  /// G12: authority lost per day by one switched-on [channel] in one country (a justified one: a third).
  double isolationPanicPerDay(String channel, {required bool justified}) => _rescuer?.isolationPanic(channel, justified: justified) ?? 0;

  /// G12: the one-time payment of switching on the isolation of [channel] for one country ([regionId]) or the not yet cut
  /// countries of a continent, and whether it is justified (a known infected country; a continent that holds one).
  ({int payment, bool justified}) isolationQuote({String? regionId, String? continent, required String channel}) =>
      _rescuer?.isolationQuote(state, regionId: regionId, continent: continent, channel: channel) ?? (payment: 0, justified: false);

  /// Lab option "shorter cooldowns": [days] reduced by labEffects.actionCooldownPct percent (never below one day).
  int _shortenCooldown(int days) {
    final pct = state.labEffects.actionCooldownPct;
    if (pct == 0 || days <= 1) return days;
    final d = (days * (100 + pct) / 100).round();
    return d < 1 ? 1 : d;
  }

  /// Days until liquidity can be used again (0 = ready); null for a type without the rule.
  int? get liquidityDaysLeft {
    if (_type.liquidityPeriodDays == null) return null;
    final left = (state.cooldowns['liquidity_ready_day'] ?? 0) - state.day;
    return left < 0 ? 0 : left;
  }

  /// A bubble of a special moment (G11i; the bubbles of every day are gone): the lab's bubble gains apply to it as to any bubble.
  void _addEventBubble(String id, String regionId, int baseValue) {
    if (state.bubbles.any((b) => b.id == id)) return;
    final life = (balanceConstants['bubbleLifeDays'] as num).toInt();
    final value = (baseValue * (1.0 + state.labEffects.bubbleChancePct / 100.0)).round() + state.labEffects.bubbleValueAdd;
    state.bubbles.add(Bubble(id: id, regionId: regionId, isAlert: false, value: value, remainingDays: life));
  }

  /// G11o: a country the rescuer has investigated whose AI presence reaches `warnFrom` is announced once (it is about to open its links).
  List<EngineEvent> _spreadWarnings(NetworkChannels net) {
    if (state.role != 'rescuer') return const [];
    final out = <EngineEvent>[];
    for (final r in state.regions.values) {
      final key = 'spreadwarn_${r.id}';
      if (!r.isRevealed || r.aiPresence < net.warnFrom || state.firedEventIds.contains(key)) continue;
      state.firedEventIds.add(key);
      out.add(SpreadWarning(r.id));
    }
    return out;
  }

  List<EngineEvent> _scanBreaches() {
    final out = <EngineEvent>[];
    final threshold = (rules['breachPresence'] as num).toDouble();
    final value = (rules['breachBubbleValue'] as num).toInt();
    for (final r in state.regions.values) {
      if (r.aiPresence < threshold || state.breachedRegionIds.contains(r.id)) continue;
      state.breachedRegionIds.add(r.id);
      _addEventBubble('breach_${r.id}', r.id, value); // entering a new country: a bubble over it
      out.add(RegionBreached(r.id));
    }
    return out;
  }

  // ---------- G12a: the tutorial hook ----------

  /// Applies one fact of a lesson now (the lesson reached a step). Refused in a match without a [TutorialScript].
  List<EngineEvent> inject(TutorialFact fact) {
    if (tutorial == null) return [const CommandRejected('Only a lesson injects facts')];
    _applyTutorialFact(fact);
    return const [];
  }

  void _applyTutorialFact(TutorialFact fact) {
    final pointsMax = (balanceConstants['pointsMax'] as num).toDouble();
    void atLeast(double v) {
      if (state.globalVars.points < v) state.globalVars.points = math.min(v, pointsMax);
    }

    switch (fact) {
      case TutorialPoints(:final minimum):
        atLeast(minimum);
      case TutorialAffordAbility(:final abilityId):
        atLeast((abilityCostOf(abilityId) ?? 0).toDouble());
      case TutorialAffordIsolation(:final continent, :final channel):
        atLeast(isolationQuote(continent: continent, channel: channel).payment.toDouble());
      case TutorialBubble(:final id, :final regionId, :final value):
        final at = regionId ?? state.baseRegionId ?? (state.startRegionIds.isEmpty ? null : state.startRegionIds.first);
        if (at != null && state.regions.containsKey(at)) _addEventBubble(id, at, value ?? (rules['breachBubbleValue'] as num).toInt());
      case TutorialPresence(:final regionId, :final minimum):
        final at = regionId ?? state.baseRegionId ?? (state.startRegionIds.isEmpty ? null : state.startRegionIds.first);
        final r = at == null ? null : state.regions[at];
        if (r == null) return;
        final justified = ((data['free_play'] as Map<String, dynamic>?)?['rescuerRules'] as Map?)?['isolationJustifiedPresence'] as num?;
        final level = minimum ?? 2.0 * math.max((rules['breachPresence'] as num).toDouble(), justified?.toDouble() ?? 0.0);
        if (r.aiPresence < level) r.aiPresence = level;
        r.clampAll();
        state.breachedRegionIds.add(r.id);
      case TutorialReveal(:final regionId):
        state.regions[regionId]?.isRevealed = true;
    }
  }

  /// The plan of strikes of a lesson: the one strike (the script's, or the gentlest of the role) on [TutorialScript.strikeHitDay],
  /// luck 1; none when the script names no day.
  List<StrikePlanItem> _tutorialStrikePlan(Map<String, dynamic> config, String role) {
    final day = tutorial?.strikeHitDay;
    if (day == null) return const [];
    final mine = [for (final s in (config['strikes'] as List).cast<Map<String, dynamic>>()) if (s['role'] == role) s];
    if (mine.isEmpty) return const [];
    final id = tutorial?.strikeId;
    final def = id == null
        ? (mine.toList()..sort((a, b) => (a['tier'] as num).compareTo(b['tier'] as num))).first
        : mine.firstWhere((s) => s['id'] == id);
    return [StrikePlanItem(def['id'] as String, day, def)];
  }

  /// Advances the match by one day (D04).
  List<EngineEvent> step() {
    if (state.ended) return [];
    if (isFree && state.role == 'rogue_ai' && state.baseRegionId == null) {
      return [const CommandRejected('Choose a start country first')];
    }
    if (state.pendingEvent != null) {
      return [const CommandRejected('Cannot advance day while event choice is pending')];
    }

    final emitted = <EngineEvent>[];
    state.day++;
    emitted.add(DayAdvanced(state.day));

    // research type, "learning": every N days the cheapest available ability is free (AI role)
    final learnEvery = _type.freeUpgradePeriodDays;
    if (learnEvery != null && state.role == 'rogue_ai' && state.day % learnEvery == 0) {
      final id = _cheapestAvailableAbility();
      if (id != null && _applyBuyAbility(id, free: true).any((e) => e is AbilityBought)) {
        emitted.add(FreeUpgradeGranted(id));
      }
    }

    // Decrement action cooldowns at day start
    for (final k in state.cooldowns.keys.toList()) {
      if (k.startsWith('action_')) {
        final cur = state.cooldowns[k]!;
        if (cur > 0) state.cooldowns[k] = cur - 1;
      }
    }

    // 1. Scripted events, Milestones, Tutorial, Random Event (D04)
    final eventEvents = tutorial?.suppressEvents == true ? const <EngineEvent>[] : _eventSim.step(state);
    emitted.addAll(eventEvents);

    // G11m (before the check below: a decision window never delays a strike): the adversary's big strikes (announced, then landing)
    final strikeSim = _strikeSim;
    if (strikeSim != null) emitted.addAll(strikeSim.step(state, pointsMax: (balanceConstants['pointsMax'] as num).toDouble()));

    // If an event fired that requires player choice, pause day progression
    if (state.pendingEvent != null) {
      return emitted;
    }

    // 3. Opponent move (D04)
    final opponentMoves = _opponentSim.step(
      state,
      aiAdaptation: _oppParam3,
      humanResponseRate: _oppParam1,
    );
    emitted.addAll(opponentMoves);
    // G11i: a human campaign in a country the AI holds is a special moment: a bubble over that country
    for (final m in opponentMoves) {
      if (isFree && m is OpponentMoved && m.kind == 'campaign' && m.regionId != null) { // l10n-ok: event kind (free play only: the six scenarios keep their calibration)
        _addEventBubble('campaign_${m.regionId}_${state.day}', m.regionId!, (rules['campaignBubbleValue'] as num).toInt());
      }
    }

    // 4. Spread simulation step (D04)
    _spreadSim.step(
      state,
      aiSpreadRate: state.role == 'rescuer' ? _oppParam4 : 1.0,
      aiGrowthRate: state.role == 'rescuer' ? _oppParam1 : 1.0,
      detectionSensitivity: state.role == 'rogue_ai' ? _oppParam2 : 1.0,
      publicAlarmDecay: state.role == 'rogue_ai' ? _oppParam4 : 1.0,
      regulationSpeed: state.role == 'rogue_ai' ? _oppParam3 : 1.0,
      type: _type,
    );

    // 4a. G11o: count how long each country holds the crossing threshold, and announce the ones that near it
    _network?.ageSources(state);
    if (_network != null) emitted.addAll(_spreadWarnings(_network!));

    // 4b. First foothold in a region: a one-time bubble (D75)
    emitted.addAll(_scanBreaches());

    // 5. Role growth and rewards step (D04)
    _roleSim.step(
      state,
      opponentParam1: _oppParam1,
      opponentParam2: _oppParam2,
      opponentParam3: _oppParam3,
    );

    // 5a. Rescuer (free play): teams, isolation upkeep, authority
    final rescuer = _rescuer;
    if (rescuer != null) emitted.addAll(rescuer.dailyStep(state));

    // 5b. The world's economy recovers slowly towards its start value (D75)
    final ecoStart = (rules['economyStart'] as num).toDouble();
    final ecoRecover = (rules['economyRecover'] as num).toDouble();
    for (final r in state.regions.values) {
      if (r.economy < ecoStart) r.economy = math.min(ecoStart, r.economy + ecoRecover);
    }

    // 5c. G12a: a lesson forces its facts and eases the match to a win on its last day (never in a real match)
    final tut = tutorial;
    if (tut != null) TutorialRunner(tut).day(state, _applyTutorialFact);

    // 6. Clamping (0..100, points 0..pointsMax) (D04)
    final pointsMax = (balanceConstants['pointsMax'] as num).toDouble();
    state.globalVars.clampAll(pointsMax);
    for (final r in state.regions.values) {
      r.clampAll();
    }

    // 6b. G11i: the day the AI is discovered (the adversary starts to move) is a special moment: a bubble over its strongest country
    if (isFree && !state.discoveryDone) {
      if (!adversaryUndetected) {
        state.discoveryDone = true;
        final held = state.regions.values.where((r) => state.breachedRegionIds.contains(r.id) && (state.role != 'rescuer' || r.isRevealed)).toList()
          ..sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
        if (held.isNotEmpty) _addEventBubble('discovery', held.first.id, (rules['discoveryBubbleValue'] as num).toInt());
      }
    }

    // 7. Tick active effects (D03/D04)
    EffectApplier.tickActiveEffects(state);

    // 8. Loss warning at 90% (D04)
    final lossWarn = (balanceConstants['lossWarningPct'] as num).toDouble();
    if (state.role == 'rescuer' && state.globalVars.lossOfControl >= (0.80 * lossWarn)) {
      if (!state.firedEventIds.contains('warn_loss_of_control')) {
        state.firedEventIds.add('warn_loss_of_control');
        emitted.add(const WarningEmitted('loss_of_control_90'));
      }
    } else if (state.role == 'rogue_ai' && state.globalVars.countermeasureProgress >= lossWarn) {
      if (!state.firedEventIds.contains('warn_countermeasure')) {
        state.firedEventIds.add('warn_countermeasure');
        emitted.add(const WarningEmitted('countermeasure_90'));
      }
    }

    // 9. End condition evaluation (D06)
    final durationDays = scenarioJson['durationDays'] as int? ?? 240;
    final endEv = _endingEvaluator.evaluate(state, durationDays: durationDays);
    if (endEv != null) {
      emitted.add(endEv);
    }

    return emitted;
  }
}

