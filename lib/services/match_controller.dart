import '../ads/first_ad_notice.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:engine/engine.dart';
import '../ads/ad_service.dart';
import '../ads/ads_hub.dart';
import '../ads/match_ad_gate.dart';
import '../core/points_scale.dart';
import 'ability_preview.dart';
import 'audio_service.dart';
import 'game_repository.dart';
import 'match_save.dart';
import 'new_game_config.dart';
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

/// G17: one floating number after a decision: the variable ([key]: capability, stealth, attention, autonomy, countermeasures,
/// containment, loss, trust, oversight, points, authority), its whole-number change, and whether it is good news for the player.
class EffectPop {
  const EffectPop(this.key, this.delta, this.good);
  final String key;
  final int delta;
  final bool good;
}

/// G14: the reason an ad button is refused ([MatchController.adBlockInfo]).
class AdBlockInfo {
  const AdBlockInfo(this.block, {this.seconds = 0, this.minDay = 0, this.adLoading = false});
  final MatchAdBlock block;

  /// Seconds left of the cooldown that holds the button back (the own or the global one, the longer); 0 when none runs.
  final int seconds;

  /// The first day of the hook (for [MatchAdBlock.tooEarly]).
  final int minDay;

  /// [MatchAdBlock.busy] only because the next ad is still loading (no ad is on screen).
  final bool adLoading;
}

/// A window of free play that is not a decision (docs/G11_SPEC.md 3.4): [InfoWindow.firstBreach] and [InfoWindow.discovery].
class InfoWindow {
  const InfoWindow(this.id, this.body, {this.title});
  static const String strikePrefix = 'strike_'; // l10n-ok: window id prefix (G11m: a big strike of the adversary)

  /// The title in the three languages (the strikes); the other windows have their own titles.
  final Map<String, dynamic>? title;
  static const String firstBreach = 'first_breach'; // l10n-ok: window id
  static const String discovery = 'discovery'; // l10n-ok: window id

  final String id;

  /// The sentence of the window in the three languages when the data has it (the first breach uses the headline of the breach).
  final Map<String, dynamic>? body;
}

/// One day of the two sides' progress (0..100), for the world chart (A13 item 6).
class ProgressPoint {
  const ProgressPoint({required this.day, required this.own, required this.opponent});

  final int day;
  final double own; // the player's goal progress
  final double opponent; // the adversary's progress
}

/// G11m: one day of the AI's presence in the world, for the "Data" tab of the World screens. [presence] is the share of the whole
/// world taken by the AI (population-weighted, 0..100); [visible] is the part of it that stands in countries already investigated
/// (the rescuer only sees this); [breached] and [knownBreached] count the countries at or over the breach threshold.
class PresencePoint {
  const PresencePoint({required this.day, required this.presence, required this.visible, required this.breached, required this.knownBreached});

  final int day;
  final double presence;
  final double visible;
  final int breached;
  final int knownBreached;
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

/// One action the player can take (D75): a local action of a region, a strategic (global) action, or the targeted action
/// of an owned ability. [block] is why it cannot be used right now (points / cooldown / trust / requires / once), or null.
class ActionOption {
  const ActionOption({
    required this.id,
    required this.name,
    required this.description,
    required this.cost,
    required this.harsh,
    required this.cooldownDays,
    required this.cooldownLeft,
    required this.block,
    required this.isAbility,
    required this.global,
  });

  final String id;
  final Map<String, dynamic> name; // {ar, tr, en}
  final Map<String, dynamic> description;
  final int cost;
  final bool harsh;
  final int cooldownDays;
  final int cooldownLeft;
  final String? block;

  /// The targeted action of an owned ability (engine UseAction) rather than a data/actions.json action.
  final bool isAbility;
  final bool global;

  bool get enabled => block == null;
}

/// A short-lived ring on the map: the adversary moved or the AI broke into a region (D75).
class MapFlash {
  const MapFlash(this.regionId, this.kind, this.day);
  final String regionId;

  /// campaign / spread / breach / action
  final String kind;
  final int day;
}

/// A request to zoom briefly on [regionId]; a new [token] means a new request.
class MapFocus {
  const MapFocus(this.regionId, this.token, {this.regionIds = const []});
  final String regionId;
  final int token;

  /// Several countries to bring into view together (an intelligence report, G11j); empty = just [regionId].
  final List<String> regionIds;
}

/// What a paid reward shows the player in a window (G11j): the intelligence report lists the countries it uncovered.
class RewardReport {
  const RewardReport(this.kind, this.regionIds);
  static const String intel = 'intel'; // l10n-ok: report kind
  final String kind;
  final List<String> regionIds;
}

class MatchController extends ChangeNotifier {
  MatchController({
    required this.scenarioId,
    required this.difficulty,
    this.seed,
    this.ownedLabFeatures = const {},
    this.config,
    this.resumeFrom,
    this.adClock,
    this.learn = false,
    this.tutorial,
  });

  /// A "Learn" match: nothing is saved (it never shows up as a match to continue).
  final bool learn;

  /// G12a: the script of an interactive lesson (the engine forces its facts and eases the match to a win); null in a real match.
  final TutorialScript? tutorial;

  /// How many days the match lasts: the scenario's (240 in free play), or the lesson's own short match.
  int get durationDays => tutorial?.finalDay ?? (GameRepository.instance.getScenario(scenarioId)?['durationDays'] as num? ?? 240).toInt();

  /// G12a: applies a fact of the lesson at once (points for the node it asks the player to buy, an infected country, ...).
  void inject(TutorialFact fact) {
    _engine.inject(fact);
    notifyListeners();
  }

  /// G12a: the day clock of the lesson's closing run is twice as fast (the lesson has been explained; the match is just played out).
  double _paceMult = 1.0;
  void tutorialFinish() {
    _paceMult = 2.0;
    if (_speed > 0 && !isFinished && !_eventOpen && !_hold) _startTicker();
  }

  /// G12a: a strike was announced (its headline is on the news bar).
  bool get strikeWarned => state.firedEventIds.any((e) => e.startsWith('strike_warn_'));

  /// Tests: the clock of the ad pacing (the 45 s global cooldown and the hook cooldowns); null = the real clock.
  final DateTime Function()? adClock;

  /// A saved match to continue instead of starting a new one (docs/G11_SPEC.md 3.2).
  final MatchSave? resumeFrom;

  /// The start sequence's choices of a free-play match (null: a scenario match).
  final NewGameConfig? config;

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

  /// G11m: the AI's presence day by day (one point per simulated day, at most data/free_play.json worldTabs.historyMaxPoints).
  /// Not saved: a resumed match starts a new list at the day it resumes (the progress history behaves the same way).
  final List<PresencePoint> _presenceHistory = [];
  List<PresencePoint> get presenceHistory => List.unmodifiable(_presenceHistory);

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

  DateTime? _lastAdEnd;

  /// G18: an ad is running or ended a moment ago (the app's "resumed" after a full-screen ad is not an absence of the player).
  bool get adRecently => _adBusy || (_lastAdEnd != null && DateTime.now().difference(_lastAdEnd!).inSeconds < 6);

  /// Why the ad button of [hookId] cannot be used now, or null when it can (drives the disabled state of the buttons).
  /// G13: the AI type refuses the second chance (chat: "people do not forgive being deceived twice").
  bool get noSecondChance => !isRescuer && _engine.type.noSecondChance;

  MatchAdBlock? adBlock(String hookId) {
    if (learn) return MatchAdBlock.disabled; // a lesson shows no ads
    if (hookId == 'second_chance' && noSecondChance) return MatchAdBlock.disabled;
    final status = AdsHub.service.rewardedStatusFor(RewardedKind.matchHook);
    return _gate.blockFor(
      hookId,
      day: state.day,
      busy: _adBusy || status == RewardedStatus.loading,
      adAvailable: status != RewardedStatus.unavailable && status != RewardedStatus.grace,
    );
  }

  /// G14: why an ad button is refused, in numbers the screen can turn into a short text at once (never silence): the reason,
  /// the seconds left of a cooldown, the day an early hook opens, and whether the cause is only "the next ad is still loading".
  AdBlockInfo? adBlockInfo(String hookId) {
    final block = adBlock(hookId);
    if (block == null) return null;
    final waitS = (_gate.waitLeft(hookId).inMilliseconds / 1000).ceil();
    final loadingOnly = block == MatchAdBlock.busy && !_adBusy;
    return AdBlockInfo(block, seconds: waitS, minDay: _gate.minDayFor(hookId), adLoading: loadingOnly);
  }

  bool get isRescuer => _engine.state.role == 'rescuer';

  /// G17: how many abilities the player can buy right now (not owned, prerequisites held, no conflict, enough points): the number the
  /// bottom button shows instead of repeating the points.
  int get affordableAbilityCount {
    var n = 0;
    final owned = state.ownedAbilityIds;
    for (final a in GameRepository.instance.abilitiesForRole(state.role)) {
      final id = a['id'] as String;
      if (owned.contains(id)) continue;
      if (((a['requires'] as List?) ?? const []).any((r) => !owned.contains(r as String))) continue;
      if (((a['conflicts'] as List?) ?? const []).any((r) => owned.contains(r as String))) continue;
      if (state.globalVars.points >= abilityCost(id)) n++;
    }
    return n;
  }

  /// A free-play match (docs/G11_SPEC.md): not one of the six scenarios.
  bool get isFree => _engine.isFree;

  /// The AI player of a free-play match (the rogue AI role).
  bool get isFreeRogue => isFree && !isRescuer;

  /// The rescuer of a free-play match (G11d): authority, isolation, teams.
  bool get isFreeRescuer => isFree && isRescuer;

  Map<String, dynamic> get _rescuerRules => (GameRepository.instance.freePlayRaw['rescuerRules'] as Map).cast<String, dynamic>();

  /// Authority 0..150 and the share of the way it has fallen.
  double get authority => state.globalVars.authority;
  double get authorityMax => (_rescuerRules['authorityMax'] as num).toDouble();

  /// Countries a team has finished investigating, and whether that is enough to reveal the enemy type and its rule.
  int get investigatedCount => state.investigations;
  int get typeRevealAt => (_rescuerRules['typeRevealInvestigations'] as num).toInt();
  bool get typeRevealed => state.investigations >= typeRevealAt;

  /// Channels cut in a country ('fibre', 'cable', 'sat').
  Set<String> isolationsOf(String regionId) => state.isolations[regionId] ?? const {};

  /// Number of (country, channel) cuts that are on.
  int get activeIsolationCount => state.isolations.values.fold(0, (n, s) => n + s.length);
  /// G12: what switching on [channel] costs now (shown points, once) for one country or the not yet cut countries of a continent,
  /// and whether it is justified.
  ({int payment, bool justified}) isolationQuote({String? regionId, String? continent, required String channel}) {
    final q = _engine.isolationQuote(regionId: regionId, continent: continent, channel: channel);
    return (payment: (q.payment * pointsScale).round(), justified: q.justified);
  }

  /// G12: the authority that [countries] cut countries lose in 10 days (whole number, at least 1).
  int isolationAuthorityPer10Days(String channel, {required int countries, required bool justified}) {
    final v = _engine.isolationPanicPerDay(channel, justified: justified) * countries * 10;
    return v <= 1 ? 1 : v.ceil();
  }

  /// G11o: the days a continent's isolation of [channel] is still committed (the longest of its countries).
  int isolationLockedDays(String continent, String channel) {
    var most = 0;
    for (final r in state.regions.values.where((r) => r.continent == continent)) {
      final d = _engine.isolationLockedDaysLeft(r.id, channel);
      if (d > most) most = d;
    }
    return most;
  }

  /// G11p: is the isolation of [channel] in [regionId] justified (a known infected country, or a whole continent that holds one)?
  bool isolationJustified(String regionId, String channel) => _engine.isolationJustified(regionId, channel);

  /// G11p: a country the player knows to be infected: cutting it is justified.
  bool countryJustified(String regionId) => isolationJustified(regionId, 'fibre') || isolationJustified(regionId, 'cable') || isolationJustified(regionId, 'sat');

  bool setIsolation({String? regionId, String? continent, required String channel, required bool on}) {
    final ev = _engine.apply(SetIsolation(regionId: regionId, continent: continent, channel: channel, on: on));
    final ok = ev.every((e) => e is! CommandRejected);
    if (ok) AudioService.instance.playBuy();
    notifyListeners();
    return ok;
  }

  List<TeamState> get teams => state.teams;

  /// The "extra team" ad (placement 8) makes sense: every team is busy and the maximum is not reached.
  bool get canBuyExtraTeam => isFreeRescuer && state.teams.length < _engine.teamsMax && state.teams.every((t) => !t.isIdle);

  /// How this role reads points (G11h, data/balance.json pointsDisplayScale): everything a player reads about points is shown times this.
  double get pointsScale => PointsScale.of(state.role);

  /// What the "+points" button shows: the internal value read on the role's scale, so it is +10 for both roles.
  int get shownPointsBoost => (pointsBoostValue * pointsScale).round();

  /// What the "+points" button gives in this match (data/ads_config.json; the rescuer's points are on a smaller scale).
  int get pointsBoostValue {
    final eff = (((GameRepository.instance.adsConfig['rewarded'] as Map)['research_boost'] as Map)['effect'] as Map);
    return (((isRescuer ? eff['rescuerValue'] : null) ?? eff['value']) as num).round();
  }

  /// The "delay the opponent" ad (placement 5) is offered once the opponent is at 50% of its progress.
  bool get opponentDelayOffered => opponentProgress >= 50;

  /// What authority loses per day right now, by cause (null outside the free-play rescuer).
  ({double attention, double spread, double isolation, double total})? get authorityBreakdown => _engine.authorityBreakdown;

  int? teamDays(String regionId) => _engine.teamTravelDays(regionId);

  bool sendTeam(int teamId, String regionId) {
    final ev = _engine.apply(SendTeam(teamId, regionId));
    final ok = ev.every((e) => e is! CommandRejected);
    if (ok) AudioService.instance.playBuy();
    notifyListeners();
    return ok;
  }

  /// The rescuer's lesson: runs days until no team is on a mission, so the "result of an investigation" step finds one (a decision
  /// that comes up is answered with its first choice, the windows of free play are dropped). Never more than twice the longest
  /// mission, which comes from data/free_play.json. Returns the days that passed.
  int runUntilTeamsIdle() {
    final longest = (_rescuerRules['teamTravelDaysMax'] as num).toInt() + (_rescuerRules['investigateDays'] as num).toInt();
    var days = 0;
    while (teams.any((t) => !t.isIdle) && !isFinished && days < longest * 2) {
      final ev = _pendingEvent;
      if (ev != null) chooseEventChoice(ev['id'] as String, 0);
      if (_pendingEvent != null) break; // a decision that cannot be answered: stop here rather than loop
      stepDay();
      days++;
    }
    while (pendingInfo != null) {
      dismissInfo();
    }
    while (pendingReport != null) {
      dismissReport();
    }
    return days;
  }

  /// Why authority last fell: the reason code and the country (for a rebellion); null before the first loss.
  ({String kind, String? regionId})? get authorityLoss =>
      state.authorityLossKind == null ? null : (kind: state.authorityLossKind!, regionId: state.authorityLossRegion);

  /// Share (0..100) of the countries we know whose trust is under the rebellion line: a harsh action or a cut there
  /// would cost authority at once.
  double get rebellionRisk {
    final line = (_rescuerRules['rebellionTrustBelow'] as num).toDouble();
    final known = state.regions.values.where((r) => r.isRevealed).toList();
    if (known.isEmpty) return 0;
    return 100.0 * known.where((r) => r.trust < line).length / known.length;
  }

  /// How fast the AI spreads, as points of mean presence gained over the last simulated day (the bar scales it by 10).
  double get spreadRate => _spreadRate;
  double _spreadRate = 0;
  double _lastSpreadPct = 0;

  /// The AI's name as the player chose it ('' without a start sequence).
  String get aiName => config?.aiName ?? '';

  /// The AI type of the match (data/ai_types.json id) and its data; null in scenarios.
  String? get aiTypeId => _engine.state.aiTypeId;
  Map<String, dynamic>? get aiTypeData => GameRepository.instance.aiTypes.where((t) => t['id'] == aiTypeId).firstOrNull;

  /// Regions where the AI stands (presence at or above the breach threshold) and regions where it broke in once and has
  /// been pushed back under the threshold ("contained", docs/G11_SPEC.md 4.1).
  int get breachedCount {
    final t = (_engine.rules['breachPresence'] as num).toDouble();
    return state.regions.values.where((r) => r.aiPresence >= t).length;
  }

  int get containedCount {
    final t = (_engine.rules['breachPresence'] as num).toDouble();
    return state.regions.values.where((r) => state.breachedRegionIds.contains(r.id) && r.aiPresence < t).length;
  }

  /// The AI-screen preview of a node: how much it would move the three bars (spread, visibility, capability).
  Map<String, double> abilityPreview(Map<String, dynamic> ability) => AbilityPreview.of(
        ability,
        state,
        GameRepository.instance.freePlayRaw['aiScreen']['previewFactors'] as Map<String, dynamic>,
      );

  /// The player's goal progress: containment (rescuer) or autonomy (rogue AI), 0..100.
  double get ownProgress => (isRescuer ? state.globalVars.containmentProgress : state.globalVars.autonomyProgress).clamp(0.0, 100.0);

  /// The adversary's progress, 0..100: the AI's grip on the world, i.e. loss of control, for the rescuer (autonomy progress
  /// only exists in the rogue AI's simulation, so the bar used to stay at 0% all match) or the human countermeasures for
  /// the rogue AI.
  double get opponentProgress =>
      (isRescuer ? state.globalVars.lossOfControl : state.globalVars.countermeasureProgress).clamp(0.0, 100.0);

  /// The adversary has not started to move yet (its bar is under `undetectedBelowPct`): the bar then shows the attention
  /// of the world, which keeps moving, instead of a silent 0%.
  bool get adversaryUndetected => _engine.adversaryUndetected;

  /// World attention 0..100.
  double get attention => state.globalVars.attention.clamp(0.0, 100.0);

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

  // The closures are the engine's: the same predicates decide what the simulation blocks and what the player reads.
  bool isAirportClosed(RegionState r) => _engine.isAirportClosed(r);

  bool isSeaportClosed(RegionState r) => _engine.isSeaportClosed(r);

  bool isBorderClosed(RegionState r) => _engine.isBorderClosed(r);

  /// calm / alert / closed (D75): drawn on the map in colour and written on the region sheet.
  String regionStatus(RegionState r) => _engine.regionStatus(r);

  /// Status per region as the index the map painter uses: 0 calm, 1 alert, 2 closed - and, for a country with a channel cut
  /// (G11j), the ARGB colour of its continent (a value above 2), so that an isolated continent is tinted on the map.
  Map<String, int> get regionStatusIndex {
    final colors = <String, int>{
      for (final k in GameRepository.instance.continentsData) k['id'] as String: 0xFF000000 | int.parse((k['color'] as String).substring(1), radix: 16),
    };
    return {
      for (final r in state.regions.values)
        r.id: (state.isolations[r.id]?.isNotEmpty ?? false) ? (colors[r.continent] ?? 0xFFFFFFFF) : const {'calm': 0, 'alert': 1, 'closed': 2}[_engine.regionStatus(r)]!,
    };
  }

  final List<MapFlash> _flashes = [];

  /// Where the AI began (its first start region): marked, zoomed on and named when the match opens.
  String? get startRegionId => state.startRegionIds.isEmpty ? null : state.startRegionIds.first;

  /// The rescuer's first base (null until the player chose it).
  String? get baseRegionId => state.baseRegionId;

  /// The rescuer still has to choose a base: only on day 0.
  bool get canChooseBase => (isRescuer || isFree) && state.day == 0 && state.baseRegionId == null;

  MapFocus? _focus;

  /// A request for the map to zoom briefly on a region (changes token each time).
  MapFocus? get focus => _focus;

  void _requestFocus(String regionId) {
    _focus = MapFocus(regionId, (_focus?.token ?? 0) + 1);
  }

  /// The rescuer's choice of the first base (D75/G10): engine command, a headline and a ring on the region.
  bool chooseStartRegion(String regionId) {
    final events = _engine.apply(ChooseStartRegion(regionId));
    final ok = events.every((e) => e is! CommandRejected);
    if (ok && isFreeRogue) {
      final templates = (GameRepository.instance.actionsRaw['templates'] as Map?)?.cast<String, dynamic>() ?? const {};
      final t = templates['start_free_rogue'];
      if (t is Map) _addNews('start', _localizedNews(t.cast<String, dynamic>(), regionId), id: 'start_$regionId');
      _flashes.add(MapFlash(regionId, 'start', state.day));
      for (final e in events.whereType<StartRegionsExtended>()) {
        final x = templates['start_free_extra'];
        for (final id in e.regionIds) {
          if (x is Map) _addNews('start', _localizedNews(x.cast<String, dynamic>(), id), id: 'start_$id');
          _flashes.add(MapFlash(id, 'start', state.day));
        }
      }
      _requestFocus(regionId);
      AudioService.instance.playBuy();
      notifyListeners();
      return true;
    }
    if (ok) {
      final templates = (GameRepository.instance.actionsRaw['templates'] as Map?)?.cast<String, dynamic>() ?? const {};
      final t = templates['base'];
      if (t is Map) _addNews('start', _localizedNews(t.cast<String, dynamic>(), regionId), id: 'base_$regionId');
      _flashes.add(MapFlash(regionId, 'start', state.day));
      _requestFocus(regionId);
      AudioService.instance.playBuy();
    }
    notifyListeners();
    return ok;
  }

  // ---- info windows of free play (G11i): the first breach and the discovery, each once per match --------------------------
  final List<InfoWindow> _infoQueue = [];
  bool _firstBreachDone = false;
  bool _discoveryDone = false;

  /// The window the screen should show now (it holds the clock while it is open), or null.
  InfoWindow? get pendingInfo => _infoQueue.isEmpty ? null : _infoQueue.first;

  void dismissInfo() {
    if (_infoQueue.isEmpty) return;
    _infoQueue.removeAt(0);
    notifyListeners();
  }

  /// A resumed match has already had the windows its state shows.
  void _syncInfoFlags() {
    _firstBreachDone = state.breachedRegionIds.length > (isRescuer ? 0 : 1);
    _discoveryDone = !adversaryUndetected;
  }

  /// After each day of a free match: the discovery window (the adversary stops being undetected: the hunt begins).
  void _checkDiscovery() {
    if (!isFree || _discoveryDone || adversaryUndetected) return;
    _discoveryDone = true;
    _infoQueue.add(const InfoWindow(InfoWindow.discovery, null));
  }

  /// Rings still shown on the map (adversary moves and first breaches of the last two days).
  List<MapFlash> get activeFlashes => [for (final f in _flashes) if (state.day - f.day <= 2) f];

  /// Localized region name for a news line; follows data/regions.json.
  static String regionNameFor(String id, String lang) {
    for (final d in GameRepository.instance.regionsData) {
      if (d['id'] == id) {
        final name = d['name'];
        if (name is Map) return (name[lang] ?? name['en'] ?? id).toString();
      }
    }
    return id;
  }

  /// News text for every language from a {ar,tr,en} template with an optional {region} and {n}.
  Map<String, dynamic> _localizedNews(Map<String, dynamic> template, String? regionId, {String? n}) => {
        for (final lang in const ['ar', 'tr', 'en'])
          lang: ((template[lang] ?? template['en']) as String)
              .replaceAll('{region}', regionId == null ? '' : regionNameFor(regionId, lang))
              .replaceAll('{name}', aiName)
              .replaceAll('{n}', n ?? ''),
      };

  // ---- what a paid reward tells the player (G11j) ---------------------------------------------------------------------
  final List<RewardReport> _reports = [];

  /// The report window to show now (an intelligence report), or null.
  RewardReport? get pendingReport => _reports.isEmpty ? null : _reports.first;

  void dismissReport() {
    if (_reports.isEmpty) return;
    _reports.removeAt(0);
    notifyListeners();
  }

  /// Brings several countries into view (the map zooms on them and goes back).
  void focusOn(List<String> regionIds) {
    if (regionIds.isEmpty) return;
    _focus = MapFocus(regionIds.first, (_focus?.token ?? 0) + 1, regionIds: regionIds);
    notifyListeners();
  }

  /// A headline in the news bar for every reward, so the player always sees what the ad gave (and the report window for
  /// intelligence).
  void _noteReward(AdRewardApplied r) {
    final templates = (GameRepository.instance.actionsRaw['templates'] as Map?)?.cast<String, dynamic>() ?? const {};
    String? key;
    String? n;
    String? region;
    switch (r.kind) {
      case 'points_add':
        key = 'reward_points';
        n = (r.value * pointsScale).round().toString();
      case 'opponent_pause_days':
        key = 'reward_delay';
        n = r.value.round().toString();
      case 'speed_unlock':
        key = 'reward_speed';
        n = r.value.round().toString();
      case 'extra_team':
        key = 'reward_team';
      case 'undo_half':
        key = 'reward_undo';
        n = (r.value * pointsScale).round().toString();
      case 'reveal_region':
        key = 'reward_reveal';
        region = r.regionIds.isEmpty ? null : r.regionIds.first;
      case 'reveal_regions_and_next_event':
        key = 'reward_intel';
        n = r.regionIds.length.toString();
        if (r.regionIds.isNotEmpty) _reports.add(RewardReport(RewardReport.intel, r.regionIds));
    }
    final t = key == null ? null : templates[key];
    if (t is Map) _addNews('reward', _localizedNews(t.cast<String, dynamic>(), region, n: n), id: 'reward_${r.hookId}_${state.day}');
  }

  void _addNews(String kind, Map<String, dynamic> text, {String id = ''}) {
    _newsHistory.add(NewsItem(day: state.day, eventId: id, kind: kind, text: text, isDecision: false));
  }

  /// Turns the engine's events of a command or a day into headlines and map rings (D75): the player's own actions, the
  /// adversary's moves and the first breaches.
  void _handleEngineEvents(List<EngineEvent> events) {
    final actions = (GameRepository.instance.actionsRaw['actions'] as List? ?? const []).cast<Map<String, dynamic>>();
    final templates = (GameRepository.instance.actionsRaw['templates'] as Map?)?.cast<String, dynamic>() ?? const {};
    for (final e in events) {
      switch (e) {
        case ActionPerformed(:final actionId, :final regionId):
          final def = actions.where((a) => a['id'] == actionId).firstOrNull;
          if (def != null) {
            _addNews('action', _localizedNews((def['news'] as Map).cast<String, dynamic>(), regionId), id: 'action_$actionId');
          }
          if (regionId != null) _flashes.add(MapFlash(regionId, 'action', state.day));
        case OpponentMoved(:final kind, :final regionId):
          final t = templates[kind];
          if (t is Map) _addNews('opponent', _localizedNews(t.cast<String, dynamic>(), regionId), id: 'opp_$kind');
          if (regionId != null) _flashes.add(MapFlash(regionId, kind, state.day));
        case RegionBreached(:final regionId):
          final t = templates[isRescuer ? 'breach_rescuer' : 'breach_rogue']; // l10n-ok: data key
          if (t is Map) _addNews('breach', _localizedNews(t.cast<String, dynamic>(), regionId), id: 'breach_$regionId');
          _flashes.add(MapFlash(regionId, 'breach', state.day));
          if (isFree && !_firstBreachDone) {
            _firstBreachDone = true;
            _infoQueue.add(InfoWindow(InfoWindow.firstBreach, t is Map ? _localizedNews(t.cast<String, dynamic>(), regionId) : null));
          }
        case SpreadWarning(:final regionId):
          // G11o: a country the rescuer knows nears the presence at which the AI starts to cross its links
          final t = templates['spread_warn']; // l10n-ok: data key
          if (t is Map) _addNews('spread_warn', _localizedNews(t.cast<String, dynamic>(), regionId), id: 'spread_warn_$regionId'); // l10n-ok: news kind
          _flashes.add(MapFlash(regionId, 'spread', state.day)); // l10n-ok: kind code
        case StrikeWarned(:final strikeId):
          // G11m: five days ahead, a headline in the news bar
          final def = GameRepository.instance.strikeDef(strikeId);
          if (def != null) _addNews('strike_warn', (def['warn'] as Map).cast<String, dynamic>(), id: 'strike_warn_$strikeId'); // l10n-ok: news kind
        case StrikeHit(:final strikeId, :final regionIds):
          // G11m: it landed: a window (important), the headline, rings on every country it hit
          final def = GameRepository.instance.strikeDef(strikeId);
          if (def != null) {
            _addNews('strike', (def['text'] as Map).cast<String, dynamic>(), id: 'strike_$strikeId'); // l10n-ok: news kind
            _infoQueue.add(InfoWindow('${InfoWindow.strikePrefix}$strikeId', (def['text'] as Map).cast<String, dynamic>(), title: (def['title'] as Map).cast<String, dynamic>()));
          }
          for (final id in regionIds) {
            _flashes.add(MapFlash(id, 'strike', state.day)); // l10n-ok: kind code
          }
        default:
          break;
      }
    }
    _flashes.removeWhere((f) => state.day - f.day > 3);
  }

  int get _maxLocalActions => ((_engine.rules['maxLocalActions']) as num).toInt();

  /// The local actions offered on a region sheet: the targeted actions of owned abilities first, then the actions of
  /// data/actions.json that fit the region's tags (those that name a tag the region has come before the universal
  /// ones), at most `maxLocalActions` in all (D75).
  List<ActionOption> localActionsFor(RegionState region) {
    final out = <ActionOption>[];
    final repo = GameRepository.instance;

    for (final ab in repo.abilitiesForRole(state.role)) {
      final act = ab['action'] as Map<String, dynamic>?;
      if (act == null || !state.ownedAbilityIds.contains(ab['id'])) continue;
      final cd = state.cooldowns['action_${ab['id']}'] ?? 0;
      final cost = (act['costPoints'] as num).toInt();
      String? block;
      if (cd > 0) {
        block = 'cooldown';
      } else if (state.globalVars.points < cost) {
        block = 'points';
      } else if (act['adjacencyRequired'] == true &&
          !neighborsOf(region.id).any((n) => (state.regions[n]?.aiPresence ?? 0) > 10)) {
        block = 'requires';
      }
      out.add(ActionOption(
        id: ab['id'] as String,
        name: (ab['name'] as Map).cast<String, dynamic>(),
        description: (ab['description'] as Map).cast<String, dynamic>(),
        cost: cost,
        harsh: false,
        cooldownDays: (act['cooldownDays'] as num).toInt(),
        cooldownLeft: cd,
        block: block,
        isAbility: true,
        global: false,
      ));
    }

    final defs = _engine.actionDefs.where((a) => a['role'] == state.role && a['scope'] == 'local').toList();
    bool fits(Map<String, dynamic> a) => (a['fitTags'] as List).any((t) => region.tags.contains(t));
    final specific = defs.where((a) => (a['fitTags'] as List).isNotEmpty && fits(a));
    final universal = defs.where((a) => (a['fitTags'] as List).isEmpty);
    for (final a in [...specific, ...universal]) {
      if (out.length >= _maxLocalActions) break;
      out.add(_optionFor(a, region.id));
    }
    return out;
  }

  /// The strategic (global) actions of this role: shown on the adversary screen (D75).
  List<ActionOption> get strategicActions => [
        for (final a in _engine.actionDefs.where((a) => a['role'] == state.role && a['scope'] == 'global')) _optionFor(a, null),
      ];

  ActionOption _optionFor(Map<String, dynamic> a, String? regionId) {
    final id = a['id'] as String;
    final global = a['scope'] == 'global';
    final cdKey = global ? 'action_a_$id' : 'action_a_$id@$regionId'; // l10n-ok: cooldown key
    final left = state.cooldowns[cdKey] ?? 0;
    var block = _engine.actionBlock(id, regionId);
    if (block == 'cooldown' && a['once'] == true) block = 'once';
    return ActionOption(
      id: id,
      name: (a['name'] as Map).cast<String, dynamic>(),
      description: (a['description'] as Map).cast<String, dynamic>(),
      cost: (a['costPoints'] as num).toInt(),
      harsh: a['harsh'] == true,
      cooldownDays: (a['cooldownDays'] as num).toInt(),
      cooldownLeft: a['once'] == true ? 0 : left,
      block: block,
      isAbility: false,
      global: global,
    );
  }

  /// Performs an option: an ability action goes through UseAction, anything else through PerformAction. Returns whether
  /// the engine accepted it.
  bool performOption(ActionOption o, {String? regionId}) {
    final events = o.isAbility
        ? _engine.apply(UseAction(abilityId: o.id, regionId: regionId!))
        : _engine.apply(PerformAction(o.id, o.global ? null : regionId));
    final ok = events.every((e) => e is! CommandRejected);
    if (ok) {
      _handleEngineEvents(o.isAbility ? [ActionPerformed(actionId: o.id, regionId: regionId)] : events);
      AudioService.instance.playBuy();
    }
    notifyListeners();
    return ok;
  }

  void init() {
    final repo = GameRepository.instance;
    final scJson = repo.getScenario(scenarioId);
    if (scJson == null) {
      throw ArgumentError('Scenario $scenarioId not found in repository');
    }

    final resume = resumeFrom;
    if (resume != null) {
      _engine = Engine.fromState(data: repo.fullData, state: resume.state);
      _gate = MatchAdGate(
        adsConfig: repo.adsConfig,
        adHooksStartDay: (scJson['adHooksStartDay'] as num?)?.toInt() ?? 30,
        rewardedToday: () => ProgressService.instance.rewardedToday,
        now: adClock,
      );
      _progressHistory.clear();
      _presenceHistory.clear();
      _newsHistory
        ..clear()
        ..addAll([
          for (final n in resume.news)
            NewsItem(day: (n['day'] as num).toInt(), eventId: n['id'] as String, kind: n['kind'] as String, text: (n['text'] as Map).cast<String, dynamic>(), isDecision: false),
        ]);
      _flashes.clear();
      _focus = null;
      _pendingEvent = _engine.state.pendingEvent;
      _recordProgress();
      _syncInfoFlags();
      _speed = 0; // a resumed match waits for the player
      return;
    }

    _engine = Engine(
      data: repo.fullData,
      scenarioId: scenarioId,
      difficulty: difficulty,
      seed: seed ?? DateTime.now().millisecondsSinceEpoch,
      ownedLabFeaturesCount: ownedLabFeatures.length,
      aiTypeId: config == null || config!.isRescuer ? null : config!.aiTypeId,
      labEffects: config?.labEffects(repo),
      tutorial: tutorial,
    );

    _gate = MatchAdGate(
      adsConfig: repo.adsConfig,
      adHooksStartDay: (scJson['adHooksStartDay'] as num?)?.toInt() ?? 30,
      rewardedToday: () => ProgressService.instance.rewardedToday,
      now: adClock,
    );
    _progressHistory.clear();
    _presenceHistory.clear();
    _newsHistory.clear();
    _flashes.clear();
    _focus = null;
    _recordProgress();

    // the player always knows where the AI began: a headline, a ring and a short zoom on its first region
    final start = startRegionId;
    if (start != null) {
      final templates = (repo.actionsRaw['templates'] as Map?)?.cast<String, dynamic>() ?? const {};
      final t = templates[isRescuer ? 'start_rescuer' : 'start_rogue']; // l10n-ok: data key
      if (t is Map) _addNews('start', _localizedNews(t.cast<String, dynamic>(), start), id: 'start_$start');
      _flashes.add(MapFlash(start, 'start', 0));
      _requestFocus(start);
    }

    _startTicker();
  }

  void _recordProgress() {
    final now = spreadPct;
    _spreadRate = now - _lastSpreadPct;
    _lastSpreadPct = now;
    _progressHistory.add(ProgressPoint(day: state.day, own: ownProgress, opponent: opponentProgress));
    _recordPresence();
  }

  /// One [PresencePoint] per day (a second call on the same day replaces it), kept to worldTabs.historyMaxPoints.
  void _recordPresence() {
    final regions = state.regions.values;
    final pop = regions.fold<double>(0, (a, r) => a + r.pop);
    double share(Iterable<RegionState> rs) => pop == 0 ? 0 : 100.0 * rs.fold<double>(0, (a, r) => a + r.pop * (r.aiPresence / 100.0).clamp(0.0, 1.0)) / pop;
    final t = (_engine.rules['breachPresence'] as num).toDouble();
    final point = PresencePoint(
      day: state.day,
      presence: share(regions),
      visible: share(regions.where((r) => r.isRevealed)),
      breached: regions.where((r) => r.aiPresence >= t).length,
      knownBreached: regions.where((r) => r.isRevealed && r.aiPresence >= t).length,
    );
    if (_presenceHistory.isNotEmpty && _presenceHistory.last.day == point.day) _presenceHistory.removeLast();
    _presenceHistory.add(point);
    final max = ((GameRepository.instance.freePlayRaw['worldTabs'] as Map)['historyMaxPoints'] as num).toInt();
    while (_presenceHistory.length > max) {
      _presenceHistory.removeAt(0);
    }
  }

  /// x1 and the pause are free; x2 and x4 are unlocked by an ad each for this match only (x4 only after x2).
  bool isSpeedUnlocked(int s) => s == 0 || state.unlockedSpeeds.contains(s);

  void setSpeed(int newSpeed) {
    if (_speed == newSpeed || !isSpeedUnlocked(newSpeed)) return;
    _speed = newSpeed;
    _ticker?.cancel();
    if (_speed > 0) _stalled = false;
    if (_speed > 0 && !isFinished && !_eventOpen && !_hold) {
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

  /// What an ability costs now (the engine's price: category, difficulty and lab discounts included).
  int abilityCost(String abilityId) => _engine.abilityCostOf(abilityId) ?? 0;

  /// Finance type, "liquidity": days until the half-price purchase is ready (0 = ready); null for other types.
  int? get liquidityDaysLeft => _engine.liquidityDaysLeft;

  bool useLiquidity(String abilityId) {
    final res = _engine.apply(UseLiquidity(abilityId));
    final ok = res.every((e) => e is! CommandRejected);
    if (ok) AudioService.instance.playBuy();
    notifyListeners();
    return ok;
  }

  /// The three AI-screen bars (0..100): spread (mean presence), visibility (world attention), capability.
  double get spreadPct => state.regions.isEmpty ? 0 : state.regions.values.fold(0.0, (a, r) => a + r.aiPresence) / state.regions.length;

  void buyAbility(String abilityId) {
    final res = _engine.apply(BuyAbility(abilityId));
    if (res.every((e) => e is! CommandRejected)) {
      AudioService.instance.playBuy();
    }
    notifyListeners();
  }

  /// G17: what a decision just changed, as floating numbers ("+4 Capability"): the largest changes (at most four) of the variables the
  /// player follows. Each decision replaces the list and bumps [popSeq] (the match screen starts the animation on a new number).
  List<EffectPop> pops = const [];
  int popSeq = 0;

  Map<String, double> _snapshot() {
    final g = state.globalVars;
    return {
      'capability': g.aiCapability,
      'stealth': g.aiStealth,
      'attention': g.attention,
      'autonomy': g.autonomyProgress,
      'countermeasures': g.countermeasureProgress,
      'containment': g.containmentProgress,
      'loss': g.lossOfControl,
      'trust': g.publicTrust,
      'oversight': g.oversightGlobal,
      'points': g.points * pointsScale,
      'authority': g.authority,
    };
  }

  /// Whether a rise of [key] is good for the player's role.
  bool _goodWhenUp(String key) {
    if (isRescuer) return const {'containment', 'trust', 'oversight', 'points', 'authority'}.contains(key);
    return const {'capability', 'stealth', 'autonomy', 'trust', 'points', 'loss'}.contains(key);
  }

  void _recordPops(Map<String, double> before) {
    final after = _snapshot();
    final shown = <EffectPop>[];
    for (final k in after.keys) {
      if (isRescuer && (k == 'countermeasures')) continue;
      if (!isRescuer && (k == 'containment' || k == 'authority')) continue;
      final d = after[k]! - before[k]!;
      if (d.abs() < 0.5) continue;
      shown.add(EffectPop(k, d.round(), d > 0 == _goodWhenUp(k)));
    }
    shown.sort((a, b) => b.delta.abs().compareTo(a.delta.abs()));
    pops = shown.take(4).toList();
    if (pops.isNotEmpty) popSeq++;
  }

  void chooseEventChoice(String eventId, int choiceIndex) {
    final before = _snapshot();
    _engine.apply(ChooseEvent(eventId, choiceIndex));
    _recordPops(before);
    AudioService.instance.playTap();
    // The engine owns the pending decision: once answered it is consumed and cannot come back (A15).
    _pendingEvent = _engine.state.pendingEvent;
    if (_pendingEvent == null && _speed > 0 && !isFinished && !_hold) {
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
  Future<AdWatchOutcome> watchAdFor(String hookId, {Map<String, dynamic>? payload}) async {
    if (_adBusy || adBlock(hookId) != null) return AdWatchOutcome.blocked;
    _adBusy = true;
    notifyListeners();

    var earned = false;
    try {
      await FirstAdNotice.ensure(); // G17: once in the player's life, before the first rewarded ad (the day clock waits: an ad is busy)
      earned = await AdsHub.service.showRewarded(RewardedKind.matchHook);
    } catch (_) {
      earned = false;
    } finally {
      _adBusy = false;
      _lastAdEnd = DateTime.now();
      _gate.recordShown();
    }

    if (!earned) {
      notifyListeners();
      return AdWatchOutcome.notEarned;
    }

    if (!_gate.isEndOfMatch(hookId) || hookId == 'second_chance') {
      final res = _engine.apply(ApplyAdReward(hookId, payload));
      if (res.any((e) => e is CommandRejected)) {
        notifyListeners();
        return AdWatchOutcome.rejected;
      }
      for (final applied in res.whereType<AdRewardApplied>()) {
        _noteReward(applied);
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
    if (_speed > 0 && !isFinished && !_eventOpen && !_hold) _startTicker();
  }

  void _startTicker() {
    _ticker?.cancel();
    final repo = GameRepository.instance;
    final baseDurationSec = tutorial?.dayDurationSec ?? (repo.balanceConstants['dayDurationSec'] as num?)?.toDouble() ?? 3.0;
    final intervalMs = ((baseDurationSec / _speed / _paceMult) * 1000).round();

    _lastTick = DateTime.now();
    _ticker = Timer.periodic(Duration(milliseconds: intervalMs), (_) {
      // G18: a timer that wakes up long after it was due (the phone slept, the app was frozen in the background) never plays the days it
      // missed: the clock stops and the screen asks the player to continue
      final now = DateTime.now();
      final late = now.difference(_lastTick).inMilliseconds > intervalMs * 3 + 2000;
      _lastTick = now;
      if (late) {
        _ticker?.cancel();
        _speed = 0;
        _stalled = true;
        notifyListeners();
        return;
      }
      stepDay();
    });
  }

  DateTime _lastTick = DateTime.now();
  bool _stalled = false;

  /// G18: the clock stopped by itself because the app was away (see the late-timer guard): the screen shows "Continue".
  bool get stalledByAbsence => _stalled;
  void clearStall() => _stalled = false;

  final Set<String> _holds = <String>{};
  bool get _hold => _holds.isNotEmpty;

  /// G18: a window is pending or open (decision, discovery, strike, report, the gap between two windows, a glossary line): the day clock
  /// stands still whatever the speed is, and goes on by itself when the last holder lets go. [who] names the holder.
  void holdClock(bool hold, {String who = 'screen'}) {
    final before = _hold;
    if (hold) {
      _holds.add(who);
    } else {
      _holds.remove(who);
    }
    if (before == _hold) return;
    if (_hold) {
      _ticker?.cancel();
    } else if (_speed > 0 && !isFinished && !_eventOpen && !_adBusy) {
      _startTicker();
    }
  }

  bool get clockHeld => _hold;

  /// Advances one simulated day and surfaces at most one event for it (A15).
  @visibleForTesting
  void stepDay() {
    if (_adBusy) return;
    if (_hold) {
      _ticker?.cancel();
      return;
    }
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
    _handleEngineEvents(emitted);
    _checkDiscovery();
    _surfaceTodaysEvent(emitted);
    notifyListeners();
    if (isFinished || state.day % autosaveEveryDays == 0) unawaited(saveNow()); // D24: every 10 days; the end removes the save
  }

  /// Autosave period in simulated days (docs/G11_SPEC.md 3.2, D24).
  static const int autosaveEveryDays = 10;

  /// The match as a save: the engine's state, the start sequence's choices and the last headlines.
  MatchSave snapshot() => MatchSave(
        scenarioId: scenarioId,
        difficulty: difficulty,
        seed: state.seed,
        config: config,
        engineState: jsonDecode(jsonEncode(state.toJson())) as Map<String, dynamic>,
        news: [
          for (final n in _newsHistory.skip(_newsHistory.length > 30 ? _newsHistory.length - 30 : 0))
            {'day': n.day, 'id': n.eventId, 'kind': n.kind, 'text': n.text},
        ],
      );

  /// Writes the save (or removes it when the match is over). Safe to call at any time and from anywhere.
  Future<void> saveNow() async {
    if (learn) return;
    if (isFinished) {
      await MatchSaveStore.clear();
    } else {
      await MatchSaveStore.save(snapshot());
    }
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
