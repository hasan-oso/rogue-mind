import 'dart:math' as math;

import 'commands.dart';
import 'model/active_effect.dart';
import 'model/bubble.dart';
import 'model/global_vars.dart';
import 'model/lab_effects.dart';
import 'model/match_state.dart';
import 'model/region_state.dart';
import 'rng.dart';
import 'rules/effects.dart';
import 'rules/endings.dart';
import 'rules/events.dart';
import 'rules/opponent.dart';
import 'rules/closures.dart';
import 'rules/roles.dart';
import 'rules/spread.dart';

class Engine {
  Engine({
    required this.data,
    required this.scenarioId,
    this.difficulty = 'normal',
    LabEffects? labEffects,
    int? seed,
    this.ownedLabFeaturesCount = 0,
  })  : labEffects = labEffects ?? LabEffects(),
        seed = seed ?? DateTime.now().millisecondsSinceEpoch {
    _initNewMatch();
  }

  Engine.fromState({
    required this.data,
    required this.state,
  })  : scenarioId = state.scenarioId,
        difficulty = state.difficulty,
        labEffects = state.labEffects,
        seed = state.seed,
        ownedLabFeaturesCount = 0 {
    _initRules();
  }

  final Map<String, dynamic> data;
  final String scenarioId;
  final String difficulty;
  final LabEffects labEffects;
  final int seed;
  final int ownedLabFeaturesCount;

  late MatchState state;
  late SpreadSimulator _spreadSim;
  late Closures _closures;
  late RoleStepSimulator _roleSim;
  late OpponentSimulator _opponentSim;
  late EventSimulator _eventSim;
  late EndingEvaluator _endingEvaluator;

  // Active opponent parameters after difficulty & adaptive scaling
  double _oppParam1 = 1.0;
  double _oppParam2 = 1.0;
  double _oppParam3 = 1.0;
  double _oppParam4 = 1.0;

  Map<String, dynamic> get scenarioJson {
    final list = data['scenarios']['scenarios'] as List;
    return list.firstWhere((s) => s['id'] == scenarioId) as Map<String, dynamic>;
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

  /// g9f: which opponent parameters the Hard/Expert multiplier scales (balance.json `difficultyScope`, per role).
  bool _difficultyScales(String role, String param) {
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

    _closures = Closures(rules);
    _spreadSim = SpreadSimulator(links: links, constants: balanceConstants, closures: _closures);
    _roleSim = RoleStepSimulator(
      balanceConstants,
      rules: rules,
      locMult: scenarioOverride('locMult'),
      cmMult: scenarioOverride('cmMult'),
    );
    _opponentSim = OpponentSimulator(
      constants: balanceConstants,
      links: links,
      scaleMovePeriod: _difficultyScales(scenarioJson['role'] as String, 'move_period'),
    );
    _eventSim = EventSimulator(
      eventsJson: scenarioJson['events'] as List,
      milestonesJson: scenarioJson['milestones'] as List? ?? const [],
      tutorialStepsJson: scenarioJson['tutorialSteps'] as List? ?? const [],
      constants: balanceConstants,
      rules: rules,
    );
    _endingEvaluator = EndingEvaluator(balanceConstants);

    _calcOpponentParams();
  }

  void _calcOpponentParams() {
    final opp = scenarioJson['opponent'] as Map<String, dynamic>;
    final role = scenarioJson['role'] as String;

    // Difficulty multiplier
    final diffMults = balanceConstants['difficultyOpponentMult'] as List;
    double diffMult;
    switch (difficulty) {
      case 'expert':
        diffMult = (diffMults[2] as num).toDouble();
        break;
      case 'hard':
        diffMult = (diffMults[1] as num).toDouble();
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
    );

    _initRules();

    // the player always knows where the AI began: its first region is shown from day 0 (fogged maps included)
    if (startIds.isNotEmpty) state.regions[startIds.first]!.isRevealed = true;

    // regions where the AI already stands at the start are not "first breaches"
    final breachAt = (rules['breachPresence'] as num).toDouble();
    for (final r in state.regions.values) {
      if (r.aiPresence >= breachAt) state.breachedRegionIds.add(r.id);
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

      case ChooseStartRegion(regionId: final regId):
        return _applyChooseStartRegion(regId);

      case ApplyAdReward(hookId: final hId, payload: final p):
        return _applyAdReward(hId, p);
    }
  }

  List<EngineEvent> _applyBuyAbility(String abilityId) {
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

    // Calculate cost (GAME_DESIGN §8)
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
    if (cost < 1) cost = 1;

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
    final cdDays = act['cooldownDays'] as int;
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
    final cd = def['once'] == true ? 999 : ((def['cooldownDays'] as num) * cdMult).round();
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
    return [ActionPerformed(actionId: actionId, regionId: regionId)];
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
    final minDay = (cfg['minDay'] as num?)?.toInt() ?? 0;
    if (state.day < minDay) return [const CommandRejected('Second chance is not available yet')];

    final eff = cfg['effect'] as Map<String, dynamic>;
    if (state.role == 'rescuer') {
      final reset = (eff['lossOfControlResetTo'] as num).toDouble();
      if (state.globalVars.lossOfControl > reset) state.globalVars.lossOfControl = reset;
    } else {
      final cut = (eff['countermeasureCut'] as num).toDouble();
      state.globalVars.countermeasureProgress = math.max(0.0, state.globalVars.countermeasureProgress - cut);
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

    state.adsUsedThisMatch++;
    final eff = hook['effect'] as Map<String, dynamic>;
    final kind = eff['kind'] as String;
    final val = (eff['value'] as num).toDouble();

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

    return [];
  }

  /// Rescuer only, day 0, once: the first base. The region is revealed and gets a little oversight and trust.
  List<EngineEvent> _applyChooseStartRegion(String regionId) {
    if (state.role != 'rescuer') return [const CommandRejected('Only the rescuer chooses a start region')];
    if (state.day != 0 || state.baseRegionId != null) return [const CommandRejected('The start region is already chosen')];
    final r = state.regions[regionId];
    if (r == null) return [const CommandRejected('Region not found')];
    state.baseRegionId = regionId;
    r.isRevealed = true;
    r.oversight += (rules['startBaseOversight'] as num).toDouble();
    r.trust += (rules['startBaseTrust'] as num).toDouble();
    r.clampAll();
    return [StartRegionChosen(regionId)];
  }

  List<EngineEvent> _scanBreaches() {
    final out = <EngineEvent>[];
    final threshold = (rules['breachPresence'] as num).toDouble();
    final value = (rules['breachBubbleValue'] as num).toInt();
    final life = (balanceConstants['bubbleLifeDays'] as num).toInt();
    for (final r in state.regions.values) {
      if (r.aiPresence < threshold || state.breachedRegionIds.contains(r.id)) continue;
      state.breachedRegionIds.add(r.id);
      state.bubbles.add(Bubble(id: 'breach_${r.id}', regionId: r.id, isAlert: false, value: value, remainingDays: life));
      out.add(RegionBreached(r.id));
    }
    return out;
  }

  /// Advances the match by one day (D04).
  List<EngineEvent> step() {
    if (state.ended) return [];
    if (state.pendingEvent != null) {
      return [const CommandRejected('Cannot advance day while event choice is pending')];
    }

    final emitted = <EngineEvent>[];
    state.day++;
    emitted.add(DayAdvanced(state.day));

    // Decrement action cooldowns at day start
    for (final k in state.cooldowns.keys.toList()) {
      if (k.startsWith('action_')) {
        final cur = state.cooldowns[k]!;
        if (cur > 0) state.cooldowns[k] = cur - 1;
      }
    }

    // 1. Scripted events, Milestones, Tutorial, Random Event (D04)
    final eventEvents = _eventSim.step(state);
    emitted.addAll(eventEvents);

    // If an event fired that requires player choice, pause day progression
    if (state.pendingEvent != null) {
      return emitted;
    }

    // 3. Opponent move (D04)
    emitted.addAll(_opponentSim.step(
      state,
      aiAdaptation: _oppParam3,
      humanResponseRate: _oppParam1,
    ));

    // 4. Spread simulation step (D04)
    _spreadSim.step(
      state,
      aiSpreadRate: state.role == 'rescuer' ? _oppParam4 : 1.0,
      aiGrowthRate: state.role == 'rescuer' ? _oppParam1 : 1.0,
      detectionSensitivity: state.role == 'rogue_ai' ? _oppParam2 : 1.0,
      publicAlarmDecay: state.role == 'rogue_ai' ? _oppParam4 : 1.0,
      regulationSpeed: state.role == 'rogue_ai' ? _oppParam3 : 1.0,
    );

    // 4b. First foothold in a region: a one-time bubble (D75)
    emitted.addAll(_scanBreaches());

    // 5. Role growth and rewards step (D04)
    _roleSim.step(
      state,
      opponentParam1: _oppParam1,
      opponentParam2: _oppParam2,
      opponentParam3: _oppParam3,
    );

    // 5b. The world's economy recovers slowly towards its start value (D75)
    final ecoStart = (rules['economyStart'] as num).toDouble();
    final ecoRecover = (rules['economyRecover'] as num).toDouble();
    for (final r in state.regions.values) {
      if (r.economy < ecoStart) r.economy = math.min(ecoStart, r.economy + ecoRecover);
    }

    // 6. Clamping (0..100, points 0..pointsMax) (D04)
    final pointsMax = (balanceConstants['pointsMax'] as num).toDouble();
    state.globalVars.clampAll(pointsMax);
    for (final r in state.regions.values) {
      r.clampAll();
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

