import 'dart:math' as math;

import '../commands.dart';
import '../model/match_state.dart';
import '../model/region_state.dart';
import '../model/team_state.dart';

/// The rescuer's own mechanics in free play (docs/G11_SPEC.md 4.2, data/free_play.json `rescuerRules`): authority
/// (lost to panic and rebellion), isolation (cut fibre / cut cables / jam satellites per country or continent, all
/// cancellable, paid every day), and teams that travel to a country and investigate it.
class RescuerRules {
  RescuerRules(this._r, this._centroids, [this.difficulty = 'normal']);

  /// The difficulty of the match: G11n eases the first stretch of the NORMAL difficulty only (rescuerRules.normalEase).
  final String difficulty;

  final Map<String, dynamic> _r;
  final Map<String, List<double>> _centroids;

  factory RescuerRules.fromData(Map<String, dynamic> freePlay, Map<String, List<double>> centroids, [String difficulty = 'normal']) =>
      RescuerRules((freePlay['rescuerRules'] as Map).cast<String, dynamic>(), centroids, difficulty);

  double _ease(String k) {
    final m = _r['normalEase'];
    final v = m is Map ? m[k] : null;
    if (v == null) throw StateError('free_play.json rescuerRules.normalEase.$k is missing');
    return (v as num).toDouble();
  }

  double _d(String k) {
    final v = _r[k];
    if (v == null) throw StateError('free_play.json rescuerRules.$k is missing');
    return (v as num).toDouble();
  }

  double _ch(String group, String channel) => ((_r[group] as Map)[channel] as num).toDouble();

  double get authorityStart => _d('authorityStart');
  double get authorityMax => _d('authorityMax');
  /// Authority a second chance gives back after a loss by lost authority.
  double get secondChanceAuthority => _d('secondChanceAuthority');
  /// Investigations after which the enemy AI's type and special rule are known.
  int get typeRevealAt => _d('typeRevealInvestigations').round();
  int get teamsStart => _d('teamsStart').round();
  int get teamsMax => _d('teamsMax').round();

  /// G12: the one-time payment, in points, of switching on the isolation of [channel] in one country (data `isolationPayment`).
  /// An isolation no longer costs points every day: its real price is the panic, the authority and the world economy.
  double isolationPayment(String channel) => _ch('isolationPayment', channel);

  /// Start of a match: authority and the idle teams.
  void init(MatchState s, {int authorityBonus = 0}) {
    s.globalVars.authority = authorityStart + authorityBonus;
    s.teams
      ..clear()
      ..addAll([for (var i = 0; i < teamsStart; i++) TeamState(id: i)]);
  }

  // ---------- authority ----------

  void _lose(MatchState s, double amount, String kind, [String? regionId]) {
    if (amount <= 0) return;
    s.globalVars.authority -= amount;
    s.authorityLossKind = kind;
    s.authorityLossRegion = regionId;
    s.authorityLossDay = s.day;
  }

  void _applyFloor(MatchState s) {
    final floor = s.labEffects.authorityFloor.toDouble();
    if (s.globalVars.authority < floor) s.globalVars.authority = floor;
    if (s.globalVars.authority > authorityMax) s.globalVars.authority = authorityMax;
  }

  /// A harsh action (or an isolation) in a country whose trust is low: the people rise up and authority drops once.
  List<EngineEvent> onHarsh(MatchState s, RegionState region) {
    if (region.trust >= _d('rebellionTrustBelow')) return const [];
    final loss = _d('rebellionLoss');
    _lose(s, loss, 'rebellion', region.id); // l10n-ok: reason code
    _applyFloor(s);
    return [AuthorityLost('rebellion', region.id, loss)];
  }

  // ---------- isolation ----------

  Iterable<RegionState> _targets(MatchState s, String? regionId, String? continent) {
    if (regionId != null) {
      final r = s.regions[regionId];
      return r == null ? const [] : [r];
    }
    return s.regions.values.where((r) => r.continent == continent);
  }

  /// Turns [channel] isolation on or off for a country or a whole continent. Turning off returns the link at once and only
  /// the day in progress has been paid (docs/G11_SPEC.md 4.2). Returns the changes made (empty when nothing changed).
  /// G11o: an isolation is a decision, not a click: it carries nothing from the second day after it is switched on (`isolationDelayDays`)
  /// and cannot be cancelled before `isolationMinDays` days have passed (the payment was made once, when it was switched on).
  int get isolationDelayDays => _d('isolationDelayDays').round();
  int get isolationMinDays => _d('isolationMinDays').round();

  /// Days left before the isolation of [channel] in [regionId] may be cancelled (0 when it can, or when it is off).
  int lockedDaysLeft(MatchState s, String regionId, String channel) {
    final since = s.isolationSince[regionId]?[channel];
    if (since == null || !(s.isolations[regionId]?.contains(channel) ?? false)) return 0;
    final left = since + isolationMinDays - s.day;
    return left < 0 ? 0 : left;
  }

  /// G11p: the price of an isolation follows its reason. A country known to be infected (investigated, its presence at or above
  /// `isolationJustifiedPresence`) - or every country of a continent that holds such a country, cut as a whole - is a justified
  /// isolation: the people see the danger, so it carries `isolationJustifiedPanicMult` of the panic and never starts a rebellion.
  /// A preventive isolation of a healthy country keeps the full price.
  double get justifiedPresence => _d('isolationJustifiedPresence');
  double get justifiedPanicMult => _d('isolationJustifiedPanicMult');

  /// G12: the payment of a justified isolation is this share of the full one (`isolationJustifiedCostMult`, 0.5).
  double get justifiedCostMult => _d('isolationJustifiedCostMult');

  /// The payment of one country's [channel] as it would be if it were justified / not.
  int _pay(String channel, bool justified) => (isolationPayment(channel) * (justified ? justifiedCostMult : 1.0)).round();

  /// G12: what switching on [channel] would cost now, for one country ([regionId]) or the countries of a continent that are
  /// not cut yet, and whether it would be justified. A continent holding a known infected country is justified as a whole.
  ({int payment, bool justified}) isolationQuote(MatchState s, {String? regionId, String? continent, required String channel}) {
    final targets = _targets(s, regionId, continent).where((r) => !(s.isolations[r.id]?.contains(channel) ?? false)).toList();
    final contJustified = continent != null && s.regions.values.any((x) => x.continent == continent && _knownInfected(x));
    var total = 0;
    var all = targets.isNotEmpty;
    for (final r in targets) {
      final j = contJustified || _knownInfected(r);
      if (!j) all = false;
      total += _pay(channel, j);
    }
    return (payment: total, justified: all);
  }

  /// The payment of one country's [channel] switch right now (its own state: a known infected country is justified).
  int isolationPaymentFor(MatchState s, String regionId, String channel) => isolationQuote(s, regionId: regionId, channel: channel).payment;

  /// G12: the panic (authority lost) per day of one switched-on [channel] in one country; a justified one carries a third of it.
  double isolationPanic(String channel, {required bool justified}) => _ch('isolationPanicPerDay', channel) * (justified ? justifiedPanicMult : 1.0);

  bool _knownInfected(RegionState r) => r.isRevealed && r.aiPresence >= justifiedPresence;

  /// Is the isolation of [channel] in [regionId] justified right now?
  bool isJustified(MatchState s, String regionId, String channel) {
    final r = s.regions[regionId];
    if (r == null) return false;
    if (_knownInfected(r)) return true;
    var anyKnown = false;
    for (final x in s.regions.values) {
      if (x.continent != r.continent) continue;
      if (!(s.isolations[x.id]?.contains(channel) ?? false)) return false; // not the whole continent: a single healthy country is preventive
      if (_knownInfected(x)) anyKnown = true;
    }
    return anyKnown;
  }

  List<EngineEvent> setIsolation(MatchState s, {String? regionId, String? continent, required String channel, required bool on}) {
    final out = <EngineEvent>[];
    final switchedOn = <RegionState>[];
    var locked = 0;
    if (on) {
      // G12: the payment is made once, now, for every country that is switched on (all or nothing)
      final q = isolationQuote(s, regionId: regionId, continent: continent, channel: channel);
      if (q.payment > s.globalVars.points) return [const CommandRejected('Not enough points for the isolation')]; // l10n-ok: engine message
      s.globalVars.points -= q.payment;
    }
    for (final r in _targets(s, regionId, continent)) {
      if (!on && lockedDaysLeft(s, r.id, channel) > 0) {
        locked++;
        continue;
      }
      final set = s.isolations.putIfAbsent(r.id, () => <String>{});
      final changed = on ? set.add(channel) : set.remove(channel);
      if (set.isEmpty) s.isolations.remove(r.id);
      if (changed) {
        if (on) {
          (s.isolationSince.putIfAbsent(r.id, () => <String, int>{}))[channel] = s.day;
        } else {
          s.isolationSince[r.id]?.remove(channel);
          if (s.isolationSince[r.id]?.isEmpty ?? false) s.isolationSince.remove(r.id);
        }
      }
      if (!changed) continue;
      out.add(IsolationChanged(r.id, channel, on));
      if (on) switchedOn.add(r);
    }
    // G11p: a rebellion only follows a preventive isolation (judged once the whole command is applied)
    for (final r in switchedOn) {
      if (!isJustified(s, r.id, channel)) out.addAll(onHarsh(s, r));
    }
    if (locked > 0 && out.isEmpty) return [const CommandRejected('Isolation is committed for the minimum days')]; // l10n-ok: engine message
    return out;
  }

  /// Daily upkeep of the active isolations: since G12 no points, only the world economy (a justified cut drains `isolationJustifiedCostMult` of it; the panic is counted with the authority).
  List<EngineEvent> _isolationDay(MatchState s) {
    for (final e in s.isolations.entries) {
      final region = s.regions[e.key]!;
      for (final ch in e.value) {
        region.economy -= _ch('isolationEconomyDrainPerDay', ch) * (isJustified(s, e.key, ch) ? justifiedCostMult : 1.0);
      }
    }
    return const [];
  }

  // ---------- teams ----------

  /// Days a team needs to reach [regionId] from the rescuer's base.
  int travelDays(MatchState s, String regionId) {
    final base = s.baseRegionId;
    final minD = _d('teamTravelDaysMin'), maxD = _d('teamTravelDaysMax'), full = _d('teamTravelFullDistanceDeg');
    if (base == null || _centroids[base] == null || _centroids[regionId] == null) return minD.round();
    final a = _centroids[base]!, b = _centroids[regionId]!;
    var dx = (a[0] - b[0]).abs();
    if (dx > 180) dx = 360 - dx;
    final dist = math.sqrt(dx * dx + math.pow(a[1] - b[1], 2));
    return (minD + (maxD - minD) * math.min(1.0, dist / full)).round();
  }

  List<EngineEvent> sendTeam(MatchState s, int teamId, String regionId) {
    final team = s.teams.where((t) => t.id == teamId).firstOrNull;
    if (team == null) return [const CommandRejected('No such team')];
    if (!team.isIdle) return [const CommandRejected('The team is busy')];
    final r = s.regions[regionId];
    if (r == null) return [const CommandRejected('Region not found')];
    if (r.isRevealed) return [const CommandRejected('This country is already investigated')];
    if (s.teams.any((t) => !t.isIdle && t.targetId == regionId)) return [const CommandRejected('A team is already going there')];
    var days = travelDays(s, regionId);
    // G11n: on Normal the very first team of the match arrives within `firstTeamDays` days
    if (difficulty == 'normal' && s.investigations == 0 && !s.teams.any((x) => !x.isIdle)) {
      days = math.min(days, _ease('firstTeamDays').round());
    }
    team
      ..phase = TeamState.travel
      ..targetId = regionId
      ..daysLeft = days;
    return [TeamSent(teamId, regionId, days)];
  }

  List<EngineEvent> _teamsDay(MatchState s) {
    final out = <EngineEvent>[];
    for (final t in s.teams) {
      if (t.isIdle) continue;
      t.daysLeft--;
      if (t.daysLeft > 0) continue;
      if (t.phase == TeamState.travel) {
        t.phase = TeamState.investigate;
        t.daysLeft = _d('investigateDays').round();
        out.add(TeamArrived(t.id, t.targetId!));
      } else {
        final r = s.regions[t.targetId!];
        if (r != null) r.isRevealed = true;
        s.investigations++;
        out.add(RegionInvestigated(t.targetId!, t.id));
        t
          ..phase = TeamState.idle
          ..targetId = null
          ..daysLeft = 0;
      }
    }
    return out;
  }

  // ---------- one day ----------

  /// What authority loses per day right now, by cause: panic over the world's attention, panic over the visible spread
  /// of the AI, and panic over the active isolations (the Authority tab shows these three).
  ({double attention, double spread, double isolation, double total}) authorityBreakdown(MatchState s) {
    final fromAttention = _d('panicPerDay') * math.max(0.0, s.globalVars.attention - _d('panicAttentionAbove'));
    final seen = s.regions.values.where((r) => r.isRevealed).toList();
    final visibleMean = seen.isEmpty ? 0.0 : seen.fold(0.0, (a, r) => a + r.aiPresence) / seen.length;
    final fromSpread = _d('visibleSpreadPerDay') * visibleMean;
    var fromIsolation = 0.0;
    for (final e in s.isolations.entries) {
      for (final ch in e.value) {
        fromIsolation += _ch('isolationPanicPerDay', ch) * (isJustified(s, e.key, ch) ? justifiedPanicMult : 1.0);
      }
    }
    return (attention: fromAttention, spread: fromSpread, isolation: fromIsolation, total: fromAttention + fromSpread + fromIsolation);
  }

  /// Teams move, isolations are paid, authority falls by panic (attention, visible spread, isolations).
  List<EngineEvent> dailyStep(MatchState s) {
    final out = <EngineEvent>[];
    out.addAll(_teamsDay(s));
    out.addAll(_isolationDay(s));

    final b = authorityBreakdown(s);
    final fromAttention = b.attention, fromSpread = b.spread, fromIsolation = b.isolation;
    var total = b.total;
    // G11n: on Normal the panic eats authority `panicMult` as fast during the first `days` days
    if (difficulty == 'normal' && s.day <= _ease('days')) total *= _ease('panicMult');
    if (total > 0) {
      final kind = fromAttention >= fromSpread && fromAttention >= fromIsolation
          ? 'panic_attention' // l10n-ok: reason code
          : (fromSpread >= fromIsolation ? 'panic_spread' : 'panic_isolation'); // l10n-ok: reason code
      _lose(s, total, kind);
    }
    // G11n: on Normal an agency in trouble (authority below `regenBelow`) wins back `regenPerDay` a day: a safety net for a first match
    if (difficulty == 'normal' && s.globalVars.authority < _ease('regenBelow')) {
      s.globalVars.authority = math.min(authorityMax, s.globalVars.authority + _ease('regenPerDay'));
    }
    _applyFloor(s);
    return out;
  }
}
