import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

class ValidationResult {
  ValidationResult({this.errors = const [], this.warnings = const []});
  final List<String> errors;
  final List<String> warnings;

  bool get isValid => errors.isEmpty;

  @override
  String toString() {
    final sb = StringBuffer();
    sb.writeln('ValidationResult: ${isValid ? "VALID" : "INVALID"} (${errors.length} errors, ${warnings.length} warnings)');
    for (final e in errors) {
      sb.writeln('  [ERROR] $e');
    }
    for (final w in warnings) {
      sb.writeln('  [WARN]  $w');
    }
    return sb.toString();
  }
}

class DataValidator {
  DataValidator(this.data);

  final Map<String, dynamic> data;

  static const expectedScenariosHash =
      '73dd317ef4babc0fa3bd76d6e24f7722baa7ff862c9e782a7101bb9704b792a4';

  static const allowedTags = {
    'compute_hub',
    'research_cluster',
    'industrial_belt',
    'emerging_market',
    'island_network',
    'remote_area',
    'financial_center',
    'dense_megacity',
    'energy_rich',
    'low_connectivity',
  };

  static const rescuerCategories = {
    'research',
    'governance',
    'infrastructure',
    'society',
    'response',
  };

  static const rogueCategories = {
    'replication',
    'stealth',
    'capability',
    'influence',
    'resilience',
  };

  static const validLabEffectKinds = {
    'start_points_add',
    'points_pct',
    'bubble_chance_pct',
    'bubble_value_add',
    'visibility_pct_add',
    'ability_cost_pct',
    'opponent_speed_pct',
    'start_var_add',
    'reveal_on_start',
    'event_warning_days',
    'second_chance_strength',
    'advisor_duration_sec',
    'reward_files_add',
    'reward_research_add',
    'progress_rate_pct',
    'stealth_floor',
    'trust_floor',
  };

  /// Factory to load all JSON files from a directory synchronously.
  static DataValidator fromDirectorySync(Directory dir, {String? scenariosRawContent}) {
    final map = <String, dynamic>{};
    final files = [
      'scenarios.json',
      'balance.json',
      'regions.json',
      'abilities_rescuer.json',
      'abilities_rogue.json',
      'lab_features.json',
      'economy.json',
      'ads_config.json',
      'actions.json',
      'ui_strings.json',
      'network.json',
      'ai_types.json',
      'free_play.json',
      'free_events.json',
      'free_strikes.json',
      'lab_slots.json',
    ];

    for (final f in files) {
      final file = File('${dir.path}/$f');
      if (file.existsSync()) {
        final content = file.readAsStringSync();
        final key = f.replaceAll('.json', '');
        map[key] = jsonDecode(content);
      }
    }

    return DataValidator(map);
  }

  /// Factory to load all JSON files asynchronously using an asset loader.
  static Future<DataValidator> fromAssetLoader(
    Future<String> Function(String path) loader, {
    String prefix = 'data/',
  }) async {
    final map = <String, dynamic>{};
    final files = [
      'scenarios.json',
      'balance.json',
      'regions.json',
      'abilities_rescuer.json',
      'abilities_rogue.json',
      'lab_features.json',
      'economy.json',
      'ads_config.json',
      'actions.json',
      'ui_strings.json',
      'network.json',
      'ai_types.json',
      'free_play.json',
      'free_events.json',
      'free_strikes.json',
      'lab_slots.json',
    ];

    for (final f in files) {
      try {
        final content = await loader('$prefix$f');
        final key = f.replaceAll('.json', '');
        map[key] = jsonDecode(content);
      } catch (_) {
        // Ignored or handled in validateAll
      }
    }

    return DataValidator(map);
  }

  ValidationResult validateAll({String? scenariosRawContent}) {
    final errors = <String>[];
    final warnings = <String>[];

    // 1. scenarios.json
    _validateScenarios(errors, warnings, scenariosRawContent: scenariosRawContent);

    // 2. balance.json
    _validateBalance(errors, warnings);

    // 3. regions.json
    _validateRegions(errors, warnings);

    // 4. abilities
    _validateAbilities(errors, warnings, role: 'rescuer');
    _validateAbilities(errors, warnings, role: 'rogue_ai');

    // 5. lab_features.json
    _validateLabFeatures(errors, warnings);

    // 6. economy.json
    _validateEconomy(errors, warnings);

    // 7. ads_config.json
    _validateAdsConfig(errors, warnings);

    // 8. ui_strings.json
    _validateUiStrings(errors, warnings);

    // 9. actions.json (D75)
    _validateActions(errors, warnings);

    // 10. network.json (G11b)
    _validateNetwork(errors, warnings);

    // 11. ai_types.json and free_play.json (G11c)
    _validateAiTypes(errors, warnings);
    _validateFreePlay(errors, warnings);
    _validateFreeEvents(errors, warnings);
    _validateFreeStrikes(errors, warnings);
    _validateLabSlots(errors, warnings);

    return ValidationResult(errors: errors, warnings: warnings);
  }

  /// data/free_strikes.json (G11m): the adversary's big strikes of free play - 5 or more per role in three tiers, each with a title,
  /// a warning and a text in the three languages, known variables and a count of strikes per difficulty that the strikes can fill.
  void _validateFreeStrikes(List<String> errors, List<String> warnings) {
    final d = data['free_strikes'] as Map<String, dynamic>?;
    if (d == null) {
      errors.add('Missing free_strikes.json data');
      return;
    }
    const globalVars = {
      'points', 'attention', 'loss_of_control', 'public_trust', 'oversight_global', 'ai_capability', 'ai_stealth',
      'containment_progress', 'autonomy_progress', 'countermeasure_progress', 'authority',
    };
    const regionVars = {'ai_presence', 'oversight', 'trust'};
    const ops = {'add', 'mul'};
    final scale = d['scale'] as Map<String, dynamic>? ?? const {};
    final sched = d['schedule'] as Map<String, dynamic>? ?? const {};
    final count = sched['count'] as Map<String, dynamic>? ?? const {};
    for (final diff in ['normal', 'hard', 'expert']) {
      for (final role in ['rogue_ai', 'rescuer']) {
        final s = (scale[role] as Map?)?[diff];
        if (s is! num || s <= 0) errors.add('free_strikes: scale.$role.$diff must be a positive number');
      }
      final c = count[diff];
      if (c is! num || c < 1 || c > 8) errors.add('free_strikes: schedule.count.$diff must be a number from 1 to 8');
    }
    for (final k in ['firstDay', 'lastDay', 'jitterDays', 'warnDays', 'luckSpread']) {
      if (sched[k] is! num) errors.add('free_strikes: schedule.$k is missing');
    }
    final luck = sched['luckSpread'];
    if (luck is num && (luck < 0 || luck >= 1)) errors.add('free_strikes: schedule.luckSpread must be from 0 up to (not including) 1');
    final first = (sched['firstDay'] as num?)?.toInt() ?? 0;
    final last = (sched['lastDay'] as num?)?.toInt() ?? 0;
    final jitter = (sched['jitterDays'] as num?)?.toInt() ?? 0;
    final warn = (sched['warnDays'] as num?)?.toInt() ?? 0;
    if (first - jitter - warn < 1 || last + jitter >= 240 || first >= last) errors.add('free_strikes: the schedule must fit between day 1 and day 239 (first - jitter - warn >= 1, last + jitter < 240)');
    final strikes = (d['strikes'] as List? ?? const []).cast<Map<String, dynamic>>();
    final perRole = <String, int>{};
    final ids = <String>{};
    void langs(String where, dynamic m) {
      if (m is! Map) {
        errors.add('free_strikes $where: missing text');
        return;
      }
      for (final l in ['ar', 'tr', 'en']) {
        if ((m[l] as String? ?? '').trim().isEmpty) errors.add('free_strikes $where: missing $l');
      }
    }

    void effects(String where, dynamic list, Set<String> vars) {
      for (final e in (list as List? ?? const []).cast<Map<String, dynamic>>()) {
        if (!vars.contains(e['var'])) errors.add('free_strikes $where: unknown variable ${e['var']}');
        if (!ops.contains(e['op'])) errors.add('free_strikes $where: op must be add or mul');
        final v = e['value'];
        if (v is! num) {
          errors.add('free_strikes $where: value must be a number');
        } else if (e['op'] == 'mul' && (v <= 0 || v >= 1)) {
          errors.add('free_strikes $where: a mul strike must shrink (0 < value < 1)');
        }
      }
    }

    for (final s in strikes) {
      final id = s['id'] as String? ?? '?';
      if (!ids.add(id)) errors.add('free_strikes: duplicate id $id');
      final role = s['role'] as String?;
      if (role != 'rogue_ai' && role != 'rescuer') {
        errors.add('free_strikes $id: role must be rogue_ai or rescuer');
      } else {
        perRole[role!] = (perRole[role] ?? 0) + 1;
      }
      final tier = s['tier'];
      if (tier is! num || tier < 1 || tier > 3) errors.add('free_strikes $id: tier must be 1, 2 or 3');
      langs('$id title', s['title']);
      langs('$id warn', s['warn']);
      langs('$id text', s['text']);
      effects('$id global', s['global'], globalVars);
      final reg = s['regions'] as Map<String, dynamic>?;
      if (reg != null) {
        final sel = reg['select'] as String? ?? '';
        if (sel != 'top_presence' && sel != 'top_compute' && !sel.startsWith('tag:')) errors.add('free_strikes $id: unknown region selector $sel');
        if (reg['count'] is! num) errors.add('free_strikes $id: regions.count is missing');
        effects('$id regions', reg['effects'], regionVars);
      }
      if (s['global'] == null && reg == null) errors.add('free_strikes $id: a strike with no effect');
    }
    final maxCount = [for (final diff in ['normal', 'hard', 'expert']) (count[diff] as num?)?.toInt() ?? 0].fold<int>(0, (a, b) => a > b ? a : b);
    for (final role in ['rogue_ai', 'rescuer']) {
      if ((perRole[role] ?? 0) < maxCount) errors.add('free_strikes: $role needs at least $maxCount strikes (it has ${perRole[role] ?? 0})');
    }
  }

  /// data/free_events.json (G11i): the decision windows of free play - seven per role, each with 2-3 choices and a numeric effect
  /// under every choice, shown once per match from day `decisionMinDay` (the engine enforces the gap of D81).
  void _validateFreeEvents(List<String> errors, List<String> warnings) {
    final d = data['free_events'] as Map<String, dynamic>?;
    if (d == null) {
      errors.add('Missing free_events.json data');
      return;
    }
    final minDay = ((data['actions']?['rules'] as Map<String, dynamic>?)?['decisionMinDay'] as num?)?.toInt() ?? 10;
    const vars = {
      'points', 'attention', 'loss_of_control', 'public_trust', 'oversight_global', 'ai_capability', 'ai_stealth',
      'containment_progress', 'autonomy_progress', 'countermeasure_progress',
    };
    final events = (d['events'] as List? ?? const []).cast<Map<String, dynamic>>();
    final perRole = <String, int>{};
    final ids = <String>{};
    for (final e in events) {
      final id = e['id'] as String? ?? '?';
      if (!ids.add(id)) errors.add('free_events: duplicate id $id');
      final role = e['role'];
      if (role != 'rogue_ai' && role != 'rescuer') errors.add('free_events $id: role must be rogue_ai or rescuer');
      perRole[role as String? ?? '?'] = (perRole[role] ?? 0) + 1;
      if (!const {'decision', 'crisis', 'opportunity'}.contains(e['kind'])) errors.add('free_events $id: kind must be decision, crisis or opportunity');
      final trig = e['trigger'] as Map<String, dynamic>?;
      if (trig == null || trig['type'] != 'random') {
        errors.add('free_events $id: the trigger must be random (the engine applies the decision gate to it)');
      } else if ((trig['minDay'] as num? ?? 0) < minDay) {
        errors.add('free_events $id: minDay must be at least $minDay (D81)');
      }
      _checkText3(e['text'], maxLen: 110, field: 'free_events.$id.text', errors: errors);
      final choices = (e['choices'] as List? ?? const []).cast<Map<String, dynamic>>();
      if (choices.length < 2 || choices.length > 3) errors.add('free_events $id: choices count must be 2..3, got ${choices.length}');
      for (var i = 0; i < choices.length; i++) {
        _checkText3(choices[i]['label'], maxLen: 40, field: 'free_events.$id.choice$i.label', errors: errors);
        if (choices[i]['costPoints'] is! num) errors.add('free_events $id.choice$i: costPoints must be a number');
        final fx = (choices[i]['effects'] as List? ?? const []).cast<Map<String, dynamic>>();
        if (fx.isEmpty) errors.add('free_events $id.choice$i: every choice needs a numeric effect to show under it');
        for (final f in fx) {
          if (f['value'] is! num || f['op'] != 'add' || !vars.contains(f['var'])) errors.add('free_events $id.choice$i: bad effect ${f['var']} ${f['op']}');
        }
      }
    }
    if (perRole['rogue_ai'] != 7 || perRole['rescuer'] != 7) errors.add('free_events.json must hold 7 events per role, got $perRole');
  }

  void _validateScenarios(
    List<String> errors,
    List<String> warnings, {
    String? scenariosRawContent,
  }) {
    if (scenariosRawContent != null) {
      final hash = sha256.convert(utf8.encode(scenariosRawContent)).toString().toLowerCase();
      if (hash != expectedScenariosHash) {
        errors.add('scenarios.json hash mismatch: expected $expectedScenariosHash, got $hash');
      }
    }

    final scData = data['scenarios'] as Map<String, dynamic>?;
    if (scData == null) {
      errors.add('Missing scenarios.json data');
      return;
    }

    final glossary = scData['glossary'] as List? ?? [];
    if (glossary.length != 16) {
      errors.add('glossary must contain exactly 16 terms, found ${glossary.length}');
    }

    final scenarios = scData['scenarios'] as List? ?? [];
    if (scenarios.length != 6) {
      errors.add('scenarios.json must contain exactly 6 scenarios, found ${scenarios.length}');
    }

    for (var i = 0; i < scenarios.length; i++) {
      final sc = scenarios[i] as Map<String, dynamic>;
      final order = sc['order'] as int?;
      if (order != i + 1) {
        errors.add('Scenario ${sc['id']} order mismatch: expected ${i + 1}, got $order');
      }

      _checkText3(sc['name'], maxLen: 24, field: 'scenario.${sc['id']}.name', errors: errors);
      _checkText3(sc['tagline'], maxLen: 60, field: 'scenario.${sc['id']}.tagline', errors: errors);
      _checkText3(sc['briefing'], maxLen: 280, field: 'scenario.${sc['id']}.briefing', errors: errors);

      final adHooksStartDay = sc['adHooksStartDay'] as int? ?? 0;
      if (adHooksStartDay < 30) {
        errors.add('Scenario ${sc['id']} adHooksStartDay must be >= 30, got $adHooksStartDay');
      }

      // Milestones text <= 90
      final milestones = sc['milestones'] as List? ?? [];
      for (final ms in milestones) {
        _checkText3(ms['text'], maxLen: 90, field: 'milestone.${ms['id']}.text', errors: errors);
      }

      // Events text <= 110, choice label <= 40, adHookOffer <= 40
      final events = sc['events'] as List? ?? [];
      for (final ev in events) {
        _checkText3(ev['text'], maxLen: 110, field: 'event.${ev['id']}.text', errors: errors);
        final choices = ev['choices'] as List? ?? [];
        if (choices.isNotEmpty && (choices.length < 2 || choices.length > 3)) {
          errors.add('Event ${ev['id']} choices count must be 2..3, got ${choices.length}');
        }
        for (var c = 0; c < choices.length; c++) {
          _checkText3(choices[c]['label'], maxLen: 40, field: 'event.${ev['id']}.choice$c.label', errors: errors);
        }
        if (ev['adHook'] != null) {
          if (ev['adHookOffer'] == null) {
            errors.add('Event ${ev['id']} has adHook but missing adHookOffer');
          } else {
            _checkText3(ev['adHookOffer'], maxLen: 40, field: 'event.${ev['id']}.adHookOffer', errors: errors);
          }
        }
      }

      // Endings text <= 200
      final endings = sc['endings'] as Map<String, dynamic>? ?? {};
      for (final eKey in ['win', 'narrowWin', 'lose', 'narrowLose']) {
        if (!endings.containsKey(eKey)) {
          errors.add('Scenario ${sc['id']} missing ending: $eKey');
        } else {
          _checkText3(endings[eKey], maxLen: 200, field: 'scenario.${sc['id']}.ending.$eKey', errors: errors);
        }
      }

      // Tutorial steps text <= 120
      final tutorials = sc['tutorialSteps'] as List? ?? [];
      for (final tut in tutorials) {
        _checkText3(tut['text'], maxLen: 120, field: 'tutorial.${sc['id']}.${tut['id']}.text', errors: errors);
      }
    }
  }

  void _validateActions(List<String> errors, List<String> warnings) {
    final act = data['actions'] as Map<String, dynamic>?;
    if (act == null) {
      errors.add('Missing actions.json data');
      return;
    }
    const ruleKeys = [
      'closeAirAttention', 'closeAirContainment', 'closeAirOversight', 'closeSeaAttention', 'closeSeaContainment',
      'closeSeaOversight', 'closeBorderOversight', 'closeBorderContainment', 'economyStart', 'economyRecover',
      'economyPointsWeight', 'harshTrustGate', 'breachPresence', 'breachBubbleValue', 'statusAlertOversight',
      'maxLocalActions', 'campaignBubbleValue', 'discoveryBubbleValue', 'decisionMinDay', 'decisionGapDays', 'startBaseOversight', 'startBaseTrust',
      'undetectedBelowPct', 'discoveryMinDayNormal', 'discoveryMinDayHard', 'discoveryMinDayExpert', 'discoveryVisibleAttention',
    ];
    final rules = act['rules'] as Map<String, dynamic>? ?? const {};
    for (final k in ruleKeys) {
      if (rules[k] is! num) errors.add('actions.json rules missing numeric key: $k');
    }

    // news templates of adversary moves and first breaches (D75): campaign/spread/breach_* name a region
    final templates = act['templates'] as Map<String, dynamic>? ?? const {};
    for (final k in const [
      'campaign', 'spread', 'stealth', 'capability', 'breach_rogue', 'breach_rescuer', 'start_rescuer', 'start_rogue', 'base',
      'reward_points', 'reward_delay', 'reward_speed', 'reward_team', 'reward_undo', 'reward_reveal', 'reward_intel',
    ]) {
      _checkText3(templates[k], maxLen: 110, field: 'actions.templates.$k', errors: errors);
      final needsRegion = k != 'stealth' && k != 'capability' && !(k.startsWith('reward_') && k != 'reward_reveal');
      final t = templates[k];
      if (t is Map) {
        for (final lang in const ['ar', 'tr', 'en']) {
          final has = (t[lang] as String? ?? '').contains('{region}');
          if (needsRegion != has) errors.add('actions.templates.$k.$lang {region} placeholder mismatch');
        }
      }
    }

    const tags = {
      'compute_hub', 'research_cluster', 'industrial_belt', 'emerging_market', 'island_network', 'remote_area',
      'financial_center', 'dense_megacity', 'energy_rich', 'low_connectivity',
    };
    const regionVars = {'ai_presence', 'oversight', 'trust', 'economy'};
    const globalVars = {
      'public_trust', 'attention', 'ai_stealth', 'ai_capability', 'oversight_global', 'autonomy_progress',
      'countermeasure_progress', 'points',
    };
    const mulVars = {'ai_presence', 'link_weight', 'campaign_shield', 'points_income', 'action_cooldown', 'ai_capability'};

    void checkEffects(String id, List effects) {
      for (final e in effects) {
        final target = e['target'];
        final v = e['var'] as String?;
        final op = e['op'];
        if (op != 'add' && op != 'mul') errors.add('Action $id effect has invalid op: $op');
        final isRegionTarget = target == '@region' || target == 'all' || (target is Map && target.containsKey('tag'));
        if (target is Map && target.containsKey('tag') && !tags.contains(target['tag'])) {
          errors.add('Action $id references unknown tag ${target['tag']}');
        }
        if (target != '@region' && target != 'all' && target != 'global' && target is! Map) {
          errors.add('Action $id has invalid target: $target');
        }
        if (op == 'mul') {
          if (!mulVars.contains(v)) errors.add('Action $id mul on unsupported var: $v');
          if (e['durationDays'] == null && v != 'ai_presence') errors.add('Action $id mul $v needs durationDays');
        } else if (isRegionTarget) {
          if (!regionVars.contains(v)) errors.add('Action $id region effect on unknown var: $v');
        } else if (!globalVars.contains(v)) {
          errors.add('Action $id global effect on unknown var: $v');
        }
        if (e['value'] is! num) errors.add('Action $id effect value must be a number');
      }
    }

    final ids = <String>{};
    final perRole = <String, int>{};
    for (final a in (act['actions'] as List? ?? const [])) {
      final id = a['id'] as String? ?? '';
      if (!ids.add(id)) errors.add('Duplicate action id: $id');
      final role = a['role'];
      final scope = a['scope'];
      if (role != 'rescuer' && role != 'rogue_ai') errors.add('Action $id has invalid role: $role');
      if (scope != 'local' && scope != 'global') errors.add('Action $id has invalid scope: $scope');
      perRole['$role/$scope'] = (perRole['$role/$scope'] ?? 0) + 1;
      if (a['costPoints'] is! int || a['costPoints'] < 1) errors.add('Action $id costPoints must be a positive int');
      if (a['cooldownDays'] is! int || a['cooldownDays'] < 1) errors.add('Action $id cooldownDays must be a positive int');
      for (final t in (a['fitTags'] as List? ?? const [])) {
        if (!tags.contains(t)) errors.add('Action $id fitTags has unknown tag: $t');
      }
      checkEffects(id, a['effects'] as List? ?? const []);
      for (final c in (a['chance'] as List? ?? const [])) {
        final p = c['probability'];
        if (p is! num || p <= 0 || p >= 1) errors.add('Action $id chance probability must be in (0,1)');
        checkEffects(id, c['effects'] as List? ?? const []);
      }
      _checkText3(a['name'], maxLen: 24, field: 'action.$id.name', errors: errors);
      _checkText3(a['description'], maxLen: 80, field: 'action.$id.description', errors: errors);
      _checkText3(a['news'], maxLen: 110, field: 'action.$id.news', errors: errors);
      final news = a['news'];
      if (news is Map) {
        for (final lang in const ['ar', 'tr', 'en']) {
          final has = (news[lang] as String? ?? '').contains('{region}');
          if (scope == 'local' && !has) errors.add('Action $id news.$lang must contain {region}');
          if (scope == 'global' && has) errors.add('Action $id news.$lang must not contain {region}');
        }
      }
    }
    for (final k in const ['rescuer/local', 'rescuer/global', 'rogue_ai/local', 'rogue_ai/global']) {
      if ((perRole[k] ?? 0) == 0) errors.add('actions.json has no $k action');
    }
  }

  void _validateBalance(List<String> errors, List<String> warnings) {
    final bal = data['balance'] as Map<String, dynamic>?;
    if (bal == null) {
      errors.add('Missing balance.json data');
      return;
    }
    final c = bal['constants'] as Map<String, dynamic>? ?? {};
    final requiredKeys = [
      'spreadBase', 'growthBase', 'decayBase', 'detBase', 'alarmDecayBase',
      'ovBase', 'ovErosion', 'regionalPull', 'locBase', 'locRecover',
      'contBase', 'capBase', 'stealthCut', 'ptsBase', 'autBase',
      'cmBase', 'cmReg', 'capBaseR', 'stealthRegen', 'stealthLoss',
      'trustDrift', 'trustHit', 'locRogue', 'ptsBaseR', 'bubbleChance',
      'bubbleMax', 'bubbleValueMin', 'bubbleValueMax', 'bubbleLifeDays',
      'randomEventChance', 'randomEventChanceStarved', 'randomStarveDays',
      'opponentMovePeriodDays', 'humanCampaignPeriodDays',
      'difficultyOpponentMult', 'difficultyCostMult', 'dayDurationSec',
      'rateCaps', 'labPowerCapPct',
    ];
    for (final k in requiredKeys) {
      if (!c.containsKey(k)) {
        errors.add('balance.json missing mandatory constant: $k');
      }
    }

    // G11i: the numbers of the AI's World screen (the containment estimate)
    final ws = c['worldScreen'];
    if (ws is! Map) {
      errors.add('balance.json missing mandatory constant: worldScreen');
    } else {
      for (final k in ['rateWindowDays', 'preparingBelowRate', 'farHorizonDays']) {
        final v = ws[k];
        if (v is! num || v <= 0) errors.add('balance.json worldScreen.$k must be a positive number');
      }
    }

    // G11h: how the points are READ by each role (the engine's unit never changes): both roles need a positive factor.
    final scaleMap = c['pointsDisplayScale'];
    if (scaleMap is! Map) {
      errors.add('balance.json missing mandatory constant: pointsDisplayScale');
    } else {
      for (final role in ['rescuer', 'rogue_ai']) {
        final v = scaleMap[role];
        if (v is! num || v < 1 || v > 100) errors.add('balance.json pointsDisplayScale.$role must be a number from 1 to 100');
      }
    }

    // G11m: scarcity of free play (dearer abilities with every purchase, a smaller income on the harder levels)
    final scarcity = c['scarcity'];
    if (scarcity is! Map) {
      errors.add('balance.json missing mandatory constant: scarcity');
    } else {
      for (final k in ['priceEscalationPerOwned', 'incomeByDifficulty']) {
        final m = scarcity[k];
        if (m is! Map) {
          errors.add('balance.json scarcity.$k is missing');
          continue;
        }
        for (final d in ['normal', 'hard', 'expert']) {
          final v = m[d];
          if (v is! num || v < 0 || v > 3) errors.add('balance.json scarcity.$k.$d must be a number from 0 to 3');
          if (k == 'incomeByDifficulty' && v is num && v <= 0) errors.add('balance.json scarcity.$k.$d must be positive');
        }
      }
    }

    // g9f: per-scenario calibration knobs and the difficulty scope are mandatory data, not code.
    final overrides = bal['scenarioOverrides'] as Map<String, dynamic>?;
    final scenarioList = (data['scenarios'] as Map<String, dynamic>?)?['scenarios'] as List? ?? const [];
    if (overrides == null) {
      errors.add('balance.json missing scenarioOverrides');
    } else {
      for (final sc in scenarioList) {
        final id = sc['id'] as String;
        final ov = overrides[id] as Map<String, dynamic>?;
        if (ov == null) {
          errors.add('balance.json scenarioOverrides missing scenario $id');
          continue;
        }
        for (final k in ['opponentPowerMult', 'locMult', 'cmMult']) {
          final v = ov[k];
          if (v is! num || v < 0.2 || v > 3.0) {
            errors.add('balance.json scenarioOverrides.$id.$k must be a number in 0.2..3.0');
          }
        }
      }
    }
    final scope = bal['difficultyScope'] as Map<String, dynamic>?;
    if (scope == null) {
      errors.add('balance.json missing difficultyScope');
    } else {
      const known = {
        'rescuer': ['ai_growth_rate', 'ai_stealth_base', 'ai_adaptation', 'ai_spread_rate', 'cost', 'move_period'],
        'rogue_ai': ['human_response_rate', 'detection_sensitivity', 'regulation_speed', 'public_alarm_decay', 'cost'],
      };
      for (final role in known.keys) {
        final list = scope[role];
        if (list is! List || list.any((e) => !known[role]!.contains(e))) {
          errors.add('balance.json difficultyScope.$role must list opponent parameters of that role');
        }
      }
    }

    final rateCaps = c['rateCaps'] as Map<String, dynamic>? ?? {};
    final expectedRateCaps = [
      'containment_progress', 'autonomy', 'reveal', 'points_pct',
      'loc_reduce_pct', 'spread_cut_pct', 'trust_regen', 'oversight_regen',
      'capability_pct', 'stealth_pct', 'cm_reduce_pct', 'growth_pct',
      'attention_decay_pct'
    ];
    for (final rc in expectedRateCaps) {
      if (!rateCaps.containsKey(rc)) {
        errors.add('balance.json rateCaps missing: $rc');
      }
    }
  }

  /// data/network.json (G11b): fibre links, sea cables with landing points, the satellite orbit.
  void _validateNetwork(List<String> errors, List<String> warnings) {
    final net = data['network'] as Map<String, dynamic>?;
    if (net == null) {
      errors.add('Missing network.json data');
      return;
    }
    final regData = data['regions'] as Map<String, dynamic>? ?? const {};
    final ids = {for (final r in (regData['regions'] as List? ?? [])) (r as Map)['id'] as String};

    final channels = net['channels'] as Map<String, dynamic>? ?? const {};
    for (final c in ['fibre', 'cable', 'satellite']) {
      final ch = channels[c];
      if (ch is! Map || ch['speed'] is! num || (ch['speed'] as num) <= 0) {
        errors.add('network.json channels.$c needs a positive speed');
      }
    }

    final cross = net['crossing'] as Map<String, dynamic>?;
    for (final k in ['threshold', 'fibreDays', 'cableDays', 'warnFrom']) {
      final v = cross?[k];
      if (v is! num || v <= 0) errors.add('network.json crossing.$k must be a positive number');
    }
    if (cross != null && cross['warnFrom'] is num && cross['threshold'] is num && (cross['warnFrom'] as num) >= (cross['threshold'] as num)) {
      errors.add('network.json crossing.warnFrom must be below crossing.threshold');
    }

    final seenFibre = <String>{};
    for (final f in (net['fibre'] as List? ?? [])) {
      if (f is! List || f.length != 2 || f[0] == f[1]) {
        errors.add('network.json fibre entry must be two different region ids: $f');
        continue;
      }
      for (final id in f) {
        if (!ids.contains(id)) errors.add('network.json fibre names an unknown region: $id');
      }
      final key = ([f[0] as String, f[1] as String]..sort()).join('|');
      if (!seenFibre.add(key)) errors.add('network.json duplicate fibre link: $key');
    }
    if (seenFibre.isEmpty) errors.add('network.json has no fibre links');

    final cableIds = <String>{};
    final cables = net['cables'] as List? ?? [];
    if (cables.isEmpty) errors.add('network.json has no cables');
    for (final c in cables) {
      if (c is! Map) {
        errors.add('network.json cable must be an object');
        continue;
      }
      final id = c['id'] as String? ?? '';
      if (id.isEmpty || !cableIds.add(id)) errors.add('network.json cable id missing or duplicated: $id');
      final a = c['a'], b = c['b'];
      if (a == b) errors.add('network.json cable $id joins a region to itself');
      for (final r in [a, b]) {
        if (!ids.contains(r)) errors.add('network.json cable $id names an unknown region: $r');
      }
      for (final k in ['landA', 'landB']) {
        final l = c[k];
        if (l is! List || l.length != 2 || l[0] is! num || l[1] is! num) {
          errors.add('network.json cable $id.$k must be [lon, lat]');
        } else if ((l[0] as num).abs() > 180 || (l[1] as num) > 84 || (l[1] as num) < -57) {
          errors.add('network.json cable $id.$k lies outside the map: $l');
        }
      }
      if (c['speed'] is! num || (c['speed'] as num) <= 0) errors.add('network.json cable $id needs a positive speed');
      // G11c: optional sea waypoints that keep the cable off the land
      for (final v in (c['via'] as List? ?? const [])) {
        if (v is! List || v.length != 2 || v[0] is! num || v[1] is! num) {
          errors.add('network.json cable $id.via must be a list of [lon, lat]');
        } else if ((v[0] as num).abs() > 180 || (v[1] as num) > 84 || (v[1] as num) < -57) {
          errors.add('network.json cable $id.via lies outside the map: $v');
        }
      }
    }

    final sat = net['satellite'] as Map<String, dynamic>? ?? const {};
    final count = sat['count'];
    if (count is! int || count < 1 || count > 6) errors.add('network.json satellite.count must be 1..6');
    if (sat['periodSec'] is! num || (sat['periodSec'] as num) <= 0) errors.add('network.json satellite.periodSec must be positive');
    if (sat['amplitudeDeg'] is! num || (sat['amplitudeDeg'] as num) <= 0 || (sat['amplitudeDeg'] as num) > 60) {
      errors.add('network.json satellite.amplitudeDeg must be 1..60');
    }
  }

  /// data/ai_types.json (G11c): the six AI types, one special rule each.
  void _validateAiTypes(List<String> errors, List<String> warnings) {
    final d = data['ai_types'] as Map<String, dynamic>?;
    if (d == null) {
      errors.add('Missing ai_types.json data');
      return;
    }
    const order = ['chat', 'finance', 'swarm', 'military', 'research', 'network'];
    const needed = {
      'chat': ['trustHigh', 'trustLow', 'growthHigh', 'growthLow'],
      'finance': ['liquidityPeriodDays', 'liquidityDiscount', 'financialVisibilityMult'],
      'swarm': ['presenceCap', 'extraStartRegions', 'minStartDistanceDeg'],
      'military': ['campaignMult', 'detectionMult', 'spreadMult'],
      'research': ['freeUpgradePeriodDays', 'spreadMult', 'autonomyMult'],
      'network': ['satelliteJamFactor', 'cableSpeedMult', 'cableDetectionMult', 'fibreSpeedMult'],
    };
    final types = (d['types'] as List? ?? const []).cast<Map<String, dynamic>>();
    if (types.map((t) => t['id']).join(',') != order.join(',')) {
      errors.add('ai_types.json must list exactly the types ${order.join(", ")} in that order');
    }
    var freeCount = 0;
    for (final t in types) {
      final id = t['id'] as String? ?? '';
      if (t['free'] == true) freeCount++;
      _checkText3(t['name'], maxLen: 24, field: 'ai_type.$id.name', errors: errors);
      _checkText3(t['tagline'], maxLen: 60, field: 'ai_type.$id.tagline', errors: errors);
      final rule = t['rule'] as Map<String, dynamic>?;
      if (rule == null) {
        errors.add('ai_type.$id has no rule');
      } else {
        _checkText3(rule['name'], maxLen: 24, field: 'ai_type.$id.rule.name', errors: errors);
        _checkText3(rule['description'], maxLen: 140, field: 'ai_type.$id.rule.description', errors: errors);
        if (rule['note'] != null) _checkText3(rule['note'], maxLen: 100, field: 'ai_type.$id.rule.note', errors: errors);
      }
      final noSecond = (t['params'] as Map<String, dynamic>?)?['noSecondChance'];
      if (noSecond != null && noSecond is! bool) errors.add('ai_type.$id.params.noSecondChance must be true or false');
      if (noSecond == true && rule?['note'] == null) errors.add('ai_type.$id has no second chance but its card shows no note (rule.note)');
      final params = t['params'] as Map<String, dynamic>? ?? const {};
      for (final k in needed[id] ?? const <String>[]) {
        final v = params[k];
        if (v is! num || v <= 0) errors.add('ai_type.$id.params.$k must be a positive number');
      }
      for (final k in params.keys) {
        if (k == 'noSecondChance') continue; // G13: a type without the end-of-match second chance
        if (k == 'autonomyMult' || k == 'rescuerSpreadMult' || k == 'hardMult' || k == 'expertMult' || k == 'normalMult' || k == 'rescuerNormalMult' || k == 'rescuerHardMult' || k == 'rescuerExpertMult') continue; // the optional pace knobs of any type (G11g)
        if (!(needed[id] ?? const <String>[]).contains(k)) warnings.add('ai_type.$id.params has an unknown key: $k');
      }
      for (final k in ['autonomyMult', 'rescuerSpreadMult', 'hardMult', 'expertMult', 'normalMult', 'rescuerNormalMult', 'rescuerHardMult', 'rescuerExpertMult']) {
        final pace = params[k];
        if (pace != null && (pace is! num || pace < 0.3 || pace > 3.0)) errors.add('ai_type.$id.params.$k must be a number in 0.3..3.0');
      }
    }
    final parts = d['nameParts'] as Map<String, dynamic>?;
    for (final k in ['prefix', 'suffix']) {
      final l = parts?[k];
      if (l is! List || l.length < 4 || l.any((e) => e is! String || e.isEmpty || e.length > 5)) {
        errors.add('ai_types.json nameParts.$k must be a list of at least 4 short strings');
      }
    }
    if (parts?['maxNumber'] is! int) errors.add('ai_types.json nameParts.maxNumber must be an integer');
    if (freeCount != 1 || (types.isNotEmpty && types.first['free'] != true)) {
      errors.add('ai_types.json: exactly the first type (chat) is free');
    }
  }

  /// data/free_play.json (G11c): the free-play pseudo scenarios, same shape as scenarios.json.
  void _validateFreePlay(List<String> errors, List<String> warnings) {
    final d = data['free_play'] as Map<String, dynamic>?;
    if (d == null) {
      errors.add('Missing free_play.json data');
      return;
    }
    final list = (d['scenarios'] as List? ?? const []).cast<Map<String, dynamic>>();
    if (list.map((s) => s['id']).join(',') != 'free_rogue,free_rescuer') {
      errors.add('free_play.json must hold exactly free_rogue and free_rescuer');
    }
    final overrides = (data['balance']?['scenarioOverrides'] as Map<String, dynamic>?) ?? const {};
    for (final sc in list) {
      final id = sc['id'] as String? ?? '';
      for (final k in ['role', 'startConditions', 'winCondition', 'loseCondition', 'opponent', 'categoryCostMultipliers', 'endings', 'events', 'durationDays']) {
        if (sc[k] == null) errors.add('free_play $id is missing "$k"');
      }
      if (sc['durationDays'] != 240) errors.add('free_play $id must last 240 days');
      if (sc['role'] != (id == 'free_rogue' ? 'rogue_ai' : 'rescuer')) errors.add('free_play $id has the wrong role');
      _checkText3(sc['name'], maxLen: 28, field: 'free_play.$id.name', errors: errors);
      _checkText3(sc['tagline'], maxLen: 80, field: 'free_play.$id.tagline', errors: errors);
      _checkText3(sc['briefing'], maxLen: 280, field: 'free_play.$id.briefing', errors: errors);
      if (overrides[id] == null) errors.add('balance.json scenarioOverrides missing free scenario $id');
      final ov = overrides[id] as Map<String, dynamic>?;
      // G11i: the optional income multiplier and the scenario's own bubble chance (free play only)
      final income = ov?['incomeMult'];
      if (income != null && (income is! num || income < 0.2 || income > 5.0)) errors.add('balance.json scenarioOverrides.$id incomeMult must be a number from 0.2 to 5');
      final bch = ov?['bubbleChance'];
      if (bch != null && (bch is! num || bch < 0 || bch > 1)) errors.add('balance.json scenarioOverrides.$id bubbleChance must be a number from 0 to 1');
      final hard = ov?['difficultyHardMult'];
      final expert = ov?['difficultyExpertMult'];
      if (hard != null || expert != null) {
        if (hard is! num || expert is! num || hard < 1.0 || expert < hard || expert > 2.0) {
          errors.add('balance.json scenarioOverrides.$id difficultyHardMult / difficultyExpertMult must be numbers with 1.0 <= hard <= expert <= 2.0');
        }
      }
      for (final e in (sc['events'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        _checkText3(e['text'], maxLen: 200, field: 'free_play.$id.event.${e['id']}.text', errors: errors);
      }
    }
    final pf = (d['aiScreen'] as Map<String, dynamic>?)?['previewFactors'] as Map<String, dynamic>?;
    for (final k in ['growthPctToSpread', 'stealthPctToVisibility', 'capabilityPctToCapability', 'stealthPointToVisibility']) {
      if (pf?[k] is! num) errors.add('free_play.json aiScreen.previewFactors.$k is missing');
    }
    final rr = d['rescuerRules'] as Map<String, dynamic>?;
    for (final k in [
      'authorityStart', 'authorityMax', 'panicAttentionAbove', 'panicPerDay', 'visibleSpreadPerDay', 'rebellionTrustBelow', 'rebellionLoss',
      'teamsStart', 'teamsMax', 'teamTravelDaysMin', 'teamTravelDaysMax', 'teamTravelFullDistanceDeg', 'investigateDays', 'secondChanceAuthority', 'typeRevealInvestigations', 'isolationDelayDays', 'isolationMinDays',
    ]) {
      if (rr?[k] is! num) errors.add('free_play.json rescuerRules.$k is missing');
    }
    final ease = rr?['normalEase'] as Map<String, dynamic>?;
    for (final k in ['panicMult', 'days', 'firstTeamDays', 'regenBelow', 'regenPerDay']) {
      final v = ease?[k];
      if (v is! num || v <= 0) errors.add('free_play.json rescuerRules.normalEase.$k must be a positive number');
    }
    if (ease != null && ease['panicMult'] is num && (ease['panicMult'] as num) > 1) errors.add('free_play.json rescuerRules.normalEase.panicMult must be 1 or less (an ease, not a penalty)');
    for (final g in ['isolationPayment', 'isolationEconomyDrainPerDay', 'isolationPanicPerDay']) {
      for (final ch in ['fibre', 'cable', 'sat']) {
        if (((rr?[g] as Map?)?[ch]) is! num) errors.add('free_play.json rescuerRules.$g.$ch is missing');
      }
    }
    // G11p: a justified isolation (a known infected country) carries a share of the panic and starts no rebellion
    final jp = rr?['isolationJustifiedPresence'];
    if (jp is! num || jp <= 0) errors.add('free_play.json rescuerRules.isolationJustifiedPresence must be a positive number');
    final jm = rr?['isolationJustifiedPanicMult'];
    if (jm is! num || jm < 0 || jm > 1) errors.add('free_play.json rescuerRules.isolationJustifiedPanicMult must be between 0 and 1');
    final jc = rr?['isolationJustifiedCostMult'];
    if (jc is! num || jc <= 0 || jc > 1) errors.add('free_play.json rescuerRules.isolationJustifiedCostMult must be above 0 and at most 1');
    if (rr != null && (rr['teamTravelDaysMin'] as num? ?? 0) > (rr['teamTravelDaysMax'] as num? ?? 0)) {
      errors.add('free_play.json rescuerRules: teamTravelDaysMin is above teamTravelDaysMax');
    }
    final rules = (data['actions']?['rules'] as Map<String, dynamic>?) ?? const {};
    if (rules['freeStartPresence'] is! num) errors.add('actions.json rules.freeStartPresence is missing');
  }

  /// data/lab_slots.json (G11c): the mandatory lab step, 5 slots x 3 options.
  void _validateLabSlots(List<String> errors, List<String> warnings) {
    final d = data['lab_slots'] as Map<String, dynamic>?;
    if (d == null) {
      errors.add('Missing lab_slots.json data');
      return;
    }
    const kinds = {
      'start_points_add', 'reveal_on_start', 'start_presence_add', 'first_ability_free', 'bubble_chance_pct', 'ability_cost_pct',
      'points_pct', 'start_var_add', 'stealth_floor', 'authority_start_add', 'authority_floor', 'second_chance_strength',
      'opponent_speed_pct', 'progress_rate_pct', 'action_cooldown_pct', 'event_warning_days', 'visibility_pct_add', 'free_intel_report',
    };
    final costs = d['costsResearch'] as List? ?? const [];
    if (costs.join(',') != '6,10,14') errors.add('lab_slots.json costsResearch must be 6, 10, 14');
    final slots = (d['slots'] as List? ?? const []).cast<Map<String, dynamic>>();
    if (slots.map((s) => s['id']).join(',') != 'launch,economy,shield,tempo,intel') {
      errors.add('lab_slots.json must hold the slots launch, economy, shield, tempo, intel in that order');
    }
    final ids = <String>{};
    for (final sl in slots) {
      final sid = sl['id'] as String? ?? '';
      _checkText3(sl['name'], maxLen: 20, field: 'lab_slot.$sid.name', errors: errors);
      final opts = (sl['options'] as List? ?? const []).cast<Map<String, dynamic>>();
      if (opts.length != 3) errors.add('lab_slot.$sid must have 3 options, has ${opts.length}');
      for (var i = 0; i < opts.length; i++) {
        final o = opts[i];
        final oid = o['id'] as String? ?? '';
        if (!ids.add(oid)) errors.add('lab option id duplicated: $oid');
        if (o['index'] != i) errors.add('lab option $oid has the wrong index');
        _checkText3(o['name'], maxLen: 24, field: 'lab_option.$oid.name', errors: errors);
        _checkText3(o['description'], maxLen: 90, field: 'lab_option.$oid.description', errors: errors);
        final effects = (o['effects'] as List? ?? const []).cast<Map<String, dynamic>>();
        if (effects.isEmpty) errors.add('lab option $oid has no effect');
        for (final e in effects) {
          if (!kinds.contains(e['kind'])) errors.add('lab option $oid has an unknown effect kind: ${e['kind']}');
          if (e['value'] is! num) errors.add('lab option $oid effect needs a numeric value');
          if (e['role'] != null && e['role'] != 'rescuer' && e['role'] != 'rogue_ai') errors.add('lab option $oid has a bad role: ${e['role']}');
        }
      }
    }
  }

  void _validateRegions(List<String> errors, List<String> warnings) {
    final regData = data['regions'] as Map<String, dynamic>?;
    if (regData == null) {
      errors.add('Missing regions.json data');
      return;
    }
    final regions = regData['regions'] as List? ?? [];
    if (regions.length < 36 || regions.length > 48) {
      errors.add('regions count must be 36..48, got ${regions.length}');
    }

    // Continent colors uniqueness
    final continents = regData['continents'] as List? ?? [];
    // G11j: the seven real continents, by id and by name in the three languages; an invented name is refused
    const realContinents = <String, List<String>>{
      'north_america': ['أمريكا الشمالية', 'Kuzey Amerika', 'North America'],
      'south_america': ['أمريكا الجنوبية', 'Güney Amerika', 'South America'],
      'europe': ['أوروبا', 'Avrupa', 'Europe'],
      'africa': ['أفريقيا', 'Afrika', 'Africa'],
      'middle_east': ['الشرق الأوسط', 'Orta Doğu', 'Middle East'],
      'asia': ['آسيا', 'Asya', 'Asia'],
      'oceania': ['أوقيانوسيا', 'Okyanusya', 'Oceania'],
    };
    if (continents.length != realContinents.length) errors.add('regions.json must have the seven real continents, got ${continents.length}');
    for (final c in continents) {
      final cid = (c as Map)['id'] as String? ?? '?';
      final real = realContinents[cid];
      if (real == null) {
        errors.add('continent $cid is not one of the seven real continents (${realContinents.keys.join(', ')})');
        continue;
      }
      final nm = c['name'] as Map? ?? const {};
      for (var i = 0; i < 3; i++) {
        final lang = const ['ar', 'tr', 'en'][i];
        if (nm[lang] != real[i]) errors.add('continent $cid name.$lang must be "${real[i]}", got "${nm[lang]}"');
      }
    }
    final continentIds = {for (final c in continents) (c as Map)['id']};
    for (final r in regions) {
      if (!continentIds.contains((r as Map)['continent'])) errors.add('region ${r['id']} belongs to an unknown continent ${r['continent']}');
    }
    final continentColors = <String>{};
    for (final c in continents) {
      final color = c['color'] as String? ?? '';
      if (continentColors.contains(color)) {
        errors.add('Duplicate continent color: $color');
      }
      continentColors.add(color);
    }

    final tagCounts = <String, int>{};
    final coords = <String, String>{};
    final regionIds = <String>{};
    final adjacency = <String, Set<String>>{};

    for (final r in regions) {
      final id = r['id'] as String;
      regionIds.add(id);
      adjacency[id] = <String>{};

      final name = r['name'];
      // D71: real-geography names (e.g. "Argentina, Chile & Uruguay") need up to 28 characters.
      _checkText3(name, maxLen: 28, field: 'region.$id.name', errors: errors);
      _validateRegionGeometry(r as Map<String, dynamic>, errors);
      // g9e: optional short label shown while the map is zoomed out (never longer than the full name)
      final shortName = r['shortName'];
      if (shortName != null) {
        _checkText3(shortName, maxLen: 28, field: 'region.$id.shortName', errors: errors);
      }

      final tags = (r['tags'] as List? ?? []).cast<String>();
      if (tags.isEmpty || tags.length > 2) {
        errors.add('Region $id must have 1..2 tags, got ${tags.length}');
      }
      for (final t in tags) {
        if (!allowedTags.contains(t)) {
          errors.add('Unknown tag "$t" in region $id');
        }
        tagCounts[t] = (tagCounts[t] ?? 0) + 1;
      }

      final coord = '${r['col']},${r['row']}';
      if (coords.containsKey(coord)) {
        errors.add('Duplicate coordinate (col, row): $coord for regions ${coords[coord]} and $id');
      }
      coords[coord] = id;
    }

    // Check odd-q hex grid neighbors
    for (final r in regions) {
      final id = r['id'] as String;
      final c = r['col'] as int;
      final row = r['row'] as int;
      final isEven = c % 2 == 0;

      final neighborCoords = isEven
          ? [
              [c - 1, row - 1], [c + 1, row - 1],
              [c - 1, row],     [c + 1, row],
              [c, row - 1],     [c, row + 1],
            ]
          : [
              [c - 1, row],     [c + 1, row],
              [c - 1, row + 1], [c + 1, row + 1],
              [c, row - 1],     [c, row + 1],
            ];

      for (final nc in neighborCoords) {
        final neighborId = coords['${nc[0]},${nc[1]}'];
        if (neighborId != null) {
          adjacency[id]!.add(neighborId);
          adjacency[neighborId]!.add(id);
        }
      }
    }

    // Sea / air routes drawn on the map (A14 / D70): pairs of known regions
    for (final sr in (regData['seaRoutes'] as List? ?? [])) {
      final a = sr['a'] as String?;
      final b = sr['b'] as String?;
      if (!regionIds.contains(a) || !regionIds.contains(b) || a == b) {
        errors.add('seaRoutes entry between unknown regions: $a <-> $b');
      }
    }

    // Extra links
    final links = regData['links'] as List? ?? [];
    for (final l in links) {
      final a = l['a'] as String;
      final b = l['b'] as String;
      if (!regionIds.contains(a) || !regionIds.contains(b)) {
        errors.add('Link between unknown regions: $a <-> $b');
      } else {
        adjacency[a]!.add(b);
        adjacency[b]!.add(a);
      }
    }

    // Connectivity check: every region has >= 1 link & graph is connected
    for (final id in regionIds) {
      if (adjacency[id]!.isEmpty) {
        errors.add('Region $id has no connections (isolated)');
      }
    }

    if (regionIds.isNotEmpty) {
      final visited = <String>{};
      final queue = [regionIds.first];
      visited.add(regionIds.first);

      while (queue.isNotEmpty) {
        final current = queue.removeAt(0);
        for (final neighbor in adjacency[current]!) {
          if (!visited.contains(neighbor)) {
            visited.add(neighbor);
            queue.add(neighbor);
          }
        }
      }

      if (visited.length != regionIds.length) {
        errors.add('Regions graph is not connected: reached ${visited.length} of ${regionIds.length} regions');
      }
    }

    for (final t in allowedTags) {
      final count = tagCounts[t] ?? 0;
      if (count < 3) {
        errors.add('Tag "$t" appears in only $count regions (minimum 3 required)');
      }
    }
  }

  /// A14: every region carries a simplified world polygon (lon/lat rings) and a label anchor.
  void _validateRegionGeometry(Map<String, dynamic> r, List<String> errors) {
    final id = r['id'];
    final polygon = r['polygon'];
    if (polygon is! List || polygon.isEmpty) {
      errors.add('Region $id has no polygon');
    } else {
      for (final ring in polygon) {
        if (ring is! List || ring.length < 4) {
          errors.add('Region $id polygon ring needs at least 4 points');
          continue;
        }
        final first = ring.first as List;
        final last = ring.last as List;
        if (first[0] != last[0] || first[1] != last[1]) {
          errors.add('Region $id polygon ring is not closed');
        }
        for (final pt in ring) {
          final lon = (pt as List)[0] as num;
          final lat = pt[1] as num;
          if (lon < -180 || lon > 180 || lat < -90 || lat > 90) {
            errors.add('Region $id polygon point out of range: $lon,$lat');
            break;
          }
        }
      }
    }
    final c = r['centroid'];
    if (c is! List || c.length != 2 || (c[0] as num).abs() > 180 || (c[1] as num).abs() > 90) {
      errors.add('Region $id needs centroid [lon, lat]');
    }
  }

  void _validateAbilities(List<String> errors, List<String> warnings, {required String role}) {
    final key = role == 'rescuer' ? 'abilities_rescuer' : 'abilities_rogue';
    final abData = data[key] as Map<String, dynamic>?;
    if (abData == null) {
      errors.add('Missing $key.json data');
      return;
    }
    final abilities = abData['abilities'] as List? ?? [];
    if (abilities.length < 26 || abilities.length > 30) {
      errors.add('$key abilities count must be 26..30, got ${abilities.length}');
    }

    final validCats = role == 'rescuer' ? rescuerCategories : rogueCategories;
    final catCounts = <String, int>{};
    final catTiers = <String, Set<int>>{};
    final abMap = <String, Map<String, dynamic>>{};
    final rateSums = <String, double>{};

    for (final c in validCats) {
      catCounts[c] = 0;
      catTiers[c] = <int>{};
    }

    for (final ab in abilities) {
      final id = ab['id'] as String;
      abMap[id] = ab;
      final cat = ab['category'] as String;
      if (!validCats.contains(cat)) {
        errors.add('Ability $id has invalid category: $cat');
      } else {
        catCounts[cat] = (catCounts[cat] ?? 0) + 1;
        catTiers[cat]!.add(ab['tier'] as int);
      }

      _checkText3(ab['name'], maxLen: 24, field: 'ability.$id.name', errors: errors);
      _checkText3(ab['description'], maxLen: 80, field: 'ability.$id.description', errors: errors);

      final tier = ab['tier'] as int;
      final baseCost = ab['baseCost'] as int;
      if (tier == 1 && (baseCost < 8 || baseCost > 14)) {
        errors.add('Ability $id tier 1 cost out of range 8..14: $baseCost');
      } else if (tier == 2 && (baseCost < 16 || baseCost > 26)) {
        errors.add('Ability $id tier 2 cost out of range 16..26: $baseCost');
      } else if (tier == 3 && (baseCost < 28 || baseCost > 40)) {
        errors.add('Ability $id tier 3 cost out of range 28..40: $baseCost');
      }

      final rates = ab['rates'] as Map<String, dynamic>? ?? {};
      for (final e in rates.entries) {
        rateSums[e.key] = (rateSums[e.key] ?? 0.0) + (e.value as num).toDouble();
      }
    }

    // Category counts must be 5..6, each tier present
    for (final c in validCats) {
      final cnt = catCounts[c] ?? 0;
      if (cnt < 5 || cnt > 6) {
        errors.add('Category $c in $key has $cnt abilities (expected 5..6)');
      }
      for (var t = 1; t <= 3; t++) {
        if (!catTiers[c]!.contains(t)) {
          errors.add('Category $c in $key missing tier $t');
        }
      }
    }

    // Check requires: must exist and have lower tier
    for (final ab in abilities) {
      final id = ab['id'] as String;
      final tier = ab['tier'] as int;
      final requires = (ab['requires'] as List? ?? []).cast<String>();
      for (final reqId in requires) {
        final reqAb = abMap[reqId];
        if (reqAb == null) {
          errors.add('Ability $id requires unknown ability: $reqId');
        } else {
          final reqTier = reqAb['tier'] as int;
          if (reqTier >= tier) {
            errors.add('Ability $id (tier $tier) requires $reqId with equal or higher tier ($reqTier)');
          }
        }
      }
    }

    // Mutual conflicts (D28)
    for (final ab in abilities) {
      final id = ab['id'] as String;
      final conflicts = (ab['conflicts'] as List? ?? []).cast<String>();
      for (final cId in conflicts) {
        final other = abMap[cId];
        if (other == null) {
          errors.add('Ability $id conflicts with unknown ability: $cId');
        } else {
          final otherConflicts = (other['conflicts'] as List? ?? []).cast<String>();
          if (!otherConflicts.contains(id)) {
            errors.add('Asymmetric conflict: $id conflicts with $cId, but $cId does not list $id');
          }
        }
      }
    }

    // rateCaps check against balance.json
    final rateCaps = (data['balance']['constants']['rateCaps'] as Map<String, dynamic>?) ?? {};
    for (final entry in rateSums.entries) {
      final cap = (rateCaps[entry.key] as num?)?.toDouble();
      if (cap != null && entry.value > cap + 0.001) {
        errors.add('RateKey sum exceeded for "${entry.key}": ${entry.value} > cap $cap');
      }
    }
  }

  void _validateLabFeatures(List<String> errors, List<String> warnings) {
    final lab = data['lab_features'] as Map<String, dynamic>?;
    if (lab == null) {
      errors.add('Missing lab_features.json data');
      return;
    }
    final branches = lab['branches'] as List? ?? [];
    if (branches.length != 4) {
      errors.add('lab_features branches count must be 4, got ${branches.length}');
    }

    final features = lab['features'] as List? ?? [];
    if (features.length < 20 || features.length > 24) {
      errors.add('lab_features count must be 20..24, got ${features.length}');
    }

    final featMap = <String, Map<String, dynamic>>{};
    final branchFeatures = <String, List<Map<String, dynamic>>>{};

    var rescuerPower = 0.0;
    var roguePower = 0.0;

    for (final f in features) {
      final id = f['id'] as String;
      featMap[id] = f;
      final b = f['branch'] as String;
      branchFeatures.putIfAbsent(b, () => []).add(f);

      _checkText3(f['name'], maxLen: 24, field: 'lab.$id.name', errors: errors);
      _checkText3(f['description'], maxLen: 80, field: 'lab.$id.description', errors: errors);

      final cost = f['costResearch'] as int;
      if (cost <= 6) {
        errors.add('Lab feature $id costResearch must be > 6, got $cost');
      }

      final power = (f['powerPct'] as num).toDouble();
      final eff = f['effect'] as Map<String, dynamic>;
      final kind = eff['kind'] as String;
      if (!validLabEffectKinds.contains(kind)) {
        errors.add('Lab feature $id has invalid effect kind: $kind');
      }

      final val = (eff['value'] as num).toDouble();
      if (val < 0 && kind != 'ability_cost_pct' && kind != 'opponent_speed_pct') {
        errors.add('Lab feature $id has unexpected negative value: $val for kind $kind');
      }

      final role = eff['role'] as String?;
      if (role == null || role == 'rescuer') rescuerPower += power;
      if (role == null || role == 'rogue_ai') roguePower += power;
    }

    // Check requires within same branch and lower tier
    for (final f in features) {
      final id = f['id'] as String;
      final tier = f['tier'] as int;
      final branch = f['branch'] as String;
      final requires = (f['requires'] as List? ?? []).cast<String>();

      for (final reqId in requires) {
        final reqF = featMap[reqId];
        if (reqF == null) {
          errors.add('Lab feature $id requires unknown feature: $reqId');
        } else {
          if (reqF['branch'] != branch) {
            errors.add('Lab feature $id requires $reqId from different branch (${reqF['branch']} != $branch)');
          }
          if ((reqF['tier'] as int) >= tier) {
            errors.add('Lab feature $id (tier $tier) requires $reqId of equal/higher tier (${reqF['tier']})');
          }
        }
      }
    }

    // Check cost ascending within branch
    for (final entry in branchFeatures.entries) {
      final list = entry.value;
      for (var i = 0; i < list.length - 1; i++) {
        final c1 = list[i]['costResearch'] as int;
        final c2 = list[i + 1]['costResearch'] as int;
        if (c2 < c1) {
          errors.add('Lab branch ${entry.key} costs not ascending: ${list[i]['id']} ($c1) > ${list[i + 1]['id']} ($c2)');
        }
      }
    }

    final cap = (data['balance']['constants']['labPowerCapPct'] as num).toDouble();
    if (rescuerPower > cap + 0.001) {
      errors.add('Lab features total powerPct for rescuer exceeded cap: $rescuerPower > $cap');
    }
    if (roguePower > cap + 0.001) {
      errors.add('Lab features total powerPct for rogue_ai exceeded cap: $roguePower > $cap');
    }
  }

  void _validateEconomy(List<String> errors, List<String> warnings) {
    final eco = data['economy'] as Map<String, dynamic>?;
    if (eco == null) {
      errors.add('Missing economy.json data');
      return;
    }
    num? n(dynamic v) => v is num ? v : null;
    final research = (eco['currencies'] as Map?)?['research'] as Map?;
    if (n(research?['max']) != 9999) errors.add('currencies.research.max must be 9999');
    if ((n(research?['start']) ?? -1) < 0) errors.add('currencies.research.start must be a number >= 0');
    if ((eco['currencies'] as Map?)?.containsKey('files') ?? false) errors.add('economy.json must not carry the old files currency');
    final rewards = eco['matchRewards'] as Map?;
    if (n(rewards?['win']) != 3) errors.add('matchRewards.win must be 3 research (G11 spec 5.1)');
    if (n(rewards?['lose']) != 1) errors.add('matchRewards.lose must be 1 research (G11 spec 5.1)');
    if (n(rewards?['quit']) != 0 || n(rewards?['quitBeforeDay']) == null) errors.add('matchRewards.quit must be 0 and quitBeforeDay a number');
    if (n((eco['dailyGift'] as Map?)?['research']) != 3) errors.add('dailyGift.research must be 3');
    if (n((eco['lab'] as Map?)?['researchHours']) != 2) errors.add('lab.researchHours must be 2');
    if (n((eco['adUnlock'] as Map?)?['required']) != 3) errors.add('adUnlock.required must be 3');
    final order = (eco['unlockRules'] as Map?)?['aiTypeOrder'] as List?;
    if (order?.join(',') != 'chat,finance,swarm,military,research,network') errors.add('unlockRules.aiTypeOrder must list the six types in order');
    for (final gone in ['scenarioUnlock', 'dailyChallenge', 'labUnlock']) {
      if (eco.containsKey(gone)) errors.add('economy.json still carries the removed section $gone');
    }
    final energy = (data['ads_config'] as Map?)?['energy'] as Map?;
    if (energy == null) {
      errors.add('ads_config.json is missing the energy block');
    } else {
      if (n(energy['max']) != 3 || n(energy['regenMinutes']) != 30 || n(energy['refillAdsPerDay']) != 3 || energy['firstDayFree'] != true) {
        errors.add('ads_config.json energy must be max 3, regenMinutes 30, firstDayFree true, refillAdsPerDay 3');
      }
    }
  }

  void _validateAdsConfig(List<String> errors, List<String> warnings) {
    final ads = data['ads_config'] as Map<String, dynamic>?;
    if (ads == null) {
      errors.add('Missing ads_config.json data');
      return;
    }

    final caps = ads['caps'] as Map<String, dynamic>? ?? {};
    final perMatch = caps['rewardedPerMatch'] as int? ?? 0;
    final perDay = caps['rewardedPerDay'] as int? ?? 0;
    final cooldown = caps['globalCooldownSec'] as int? ?? 0;
    final gap = caps['fullscreenGapSec'] as int? ?? 0;

    if (perMatch > 8) errors.add('rewardedPerMatch must be <= 8, got $perMatch');
    if (perDay > 16) errors.add('rewardedPerDay must be <= 16, got $perDay');
    if (cooldown < 45) errors.add('globalCooldownSec must be >= 45, got $cooldown');
    if (gap < 240) errors.add('fullscreenGapSec must be >= 240, got $gap');

    // Forbidden live pattern in any stringified data
    final unitRegex = RegExp(r'ca-app-pub-\d{16}/\d{10}');
    final jsonStr = jsonEncode(data);
    for (final m in unitRegex.allMatches(jsonStr)) {
      if (!m.group(0)!.contains('3940256099942544/')) {
        errors.add('Live ad unit found in data: ${m.group(0)}');
      }
    }

    // Check that every adHook in scenarios has a definition in rewarded
    final rewarded = ads['rewarded'] as Map<String, dynamic>? ?? {};
    for (final h in rewarded.entries) {
      final rv = ((h.value as Map<String, dynamic>)['effect'] as Map<String, dynamic>?)?['rescuerValue'];
      if (rv != null && (rv is! num || rv <= 0)) errors.add('ads_config.rewarded.${h.key}.effect.rescuerValue must be a positive number');
    }
    final scData = data['scenarios'] as Map<String, dynamic>? ?? {};
    final scenarios = scData['scenarios'] as List? ?? [];
    for (final sc in scenarios) {
      final events = sc['events'] as List? ?? [];
      for (final ev in events) {
        final hook = ev['adHook'] as String?;
        if (hook != null && !rewarded.containsKey(hook)) {
          errors.add('Event ${ev['id']} references adHook "$hook" not found in ads_config.rewarded');
        }
      }
    }
  }

  void _validateUiStrings(List<String> errors, List<String> warnings) {
    final ui = data['ui_strings'] as Map<String, dynamic>?;
    if (ui == null) {
      errors.add('Missing ui_strings.json data');
      return;
    }
    final keys = ui['keys'] as Map<String, dynamic>? ?? {};

    for (final entry in keys.entries) {
      final k = entry.key;
      final val = entry.value;

      int maxLen = 120;
      if (k.endsWith('.btn') || k.startsWith('btn.')) {
        maxLen = 20;
      } else if (k.endsWith('.title') || k.endsWith('.name')) {
        maxLen = 32;
      }

      _checkText3(val, maxLen: maxLen, field: 'ui_string.$k', errors: errors);
    }
  }

  void _checkText3(
    dynamic text3, {
    required int maxLen,
    required String field,
    required List<String> errors,
  }) {
    if (text3 is! Map<String, dynamic>) {
      errors.add('$field is not a Text3 map');
      return;
    }
    for (final lang in ['ar', 'tr', 'en']) {
      final str = text3[lang];
      if (str == null || str is! String || str.isEmpty) {
        errors.add('$field missing non-empty "$lang" text');
      } else if (str.length > maxLen) {
        errors.add('$field ($lang) exceeds length limit $maxLen: length=${str.length} ("$str")');
      }
    }
  }
}
