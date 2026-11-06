import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G12a: the tutorial hook. A lesson forces the facts it talks about (a bubble on day 2, a strike warning, an infected country, a short
/// team mission) and eases the match to a real win on its last day, whatever the balance numbers are; without a script nothing changes.
void main() {
  final data = loadTestData();

  Engine rogue(TutorialScript? script, {int seed = 7}) {
    final e = Engine(data: data, scenarioId: 'free_rogue', difficulty: 'normal', seed: seed, aiTypeId: 'chat', tutorial: script);
    e.apply(const ChooseStartRegion('amavi'));
    return e;
  }

  Engine rescuer(TutorialScript? script, {int seed = 11}) {
    final e = Engine(data: data, scenarioId: 'free_rescuer', difficulty: 'normal', seed: seed, aiTypeId: 'chat', tutorial: script);
    e.apply(const ChooseStartRegion('amavi'));
    return e;
  }

  const script = TutorialScript(
    finalDay: 60,
    startFacts: [TutorialPoints(40)],
    beats: [TutorialBeat(2, [TutorialBubble(id: 'lesson_first')])],
    strikeHitDay: 17,
    maxTeamTravelDays: 2,
    maxInvestigateDays: 1,
  );

  test('a match without a script is untouched: no injection, the strikes are the seed\'s, events fire', () {
    final e = rogue(null);
    expect(e.tutorial, isNull);
    expect(e.inject(const TutorialPoints(500)).single, isA<CommandRejected>(), reason: 'only a lesson injects facts');
    expect(e.state.globalVars.points, lessThan(500));
    expect(e.strikePlan.length, greaterThan(1), reason: 'the seed draws its own plan');
  });

  test('the start facts apply at once; the bubble of the beat spawns on its day over the AI\'s base, and nowhere else', () {
    final e = rogue(script);
    expect(e.state.globalVars.points, greaterThanOrEqualTo(40));
    expect(e.state.bubbles.where((b) => b.id == 'lesson_first'), isEmpty);
    e.step();
    expect(e.state.bubbles.where((b) => b.id == 'lesson_first'), isEmpty, reason: 'day 1');
    e.step();
    final b = e.state.bubbles.singleWhere((b) => b.id == 'lesson_first');
    expect(b.regionId, 'amavi');
    expect(b.value, (e.rules['breachBubbleValue'] as num).toInt(), reason: 'the value comes from the data');
  });

  test('the lesson has exactly one strike: warned warnDays ahead of its day, hitting on it', () {
    final e = rogue(script);
    expect(e.strikePlan.length, 1);
    expect(e.strikePlan.single.day, 17);
    final warnedOn = <int>[];
    final hitOn = <int>[];
    while (e.state.day < 30 && !e.state.ended) {
      for (final ev in e.step()) {
        if (ev is StrikeWarned) warnedOn.add(e.state.day);
        if (ev is StrikeHit) hitOn.add(e.state.day);
      }
    }
    expect(warnedOn, [17 - 5], reason: 'five days ahead');
    expect(hitOn, [17]);
  });

  test('no strike at all when the script names no day; no decision event ever fires', () {
    final e = rescuer(const TutorialScript(finalDay: 60));
    expect(e.strikePlan, isEmpty);
    var fired = 0;
    while (!e.state.ended) {
      fired += e.step().whereType<EventFired>().length;
      expect(e.state.pendingEvent, isNull);
    }
    expect(fired, 0);
  });

  test('the AI lesson ends in a real win ("autonomy achieved") on its last day, with the opponent under its cap', () {
    final e = rogue(script);
    var maxCm = 0.0;
    while (!e.state.ended) {
      e.step();
      if (e.state.globalVars.countermeasureProgress > maxCm) maxCm = e.state.globalVars.countermeasureProgress;
    }
    expect(e.state.day, lessThanOrEqualTo(60));
    expect(e.state.endResult, 'win');
    expect(e.state.endReason, 'autonomy_achieved');
    expect(maxCm, lessThanOrEqualTo(script.opponentCap));
  });

  test('the rescuer lesson ends in a real win ("containment achieved"), authority never under the floor', () {
    const s = TutorialScript(finalDay: 60, maxTeamTravelDays: 2, maxInvestigateDays: 1);
    final e = rescuer(s);
    e.state.globalVars.attention = 95; // a lot of panic, whatever the balance
    var minAuth = 999.0;
    while (!e.state.ended) {
      e.step();
      if (e.state.globalVars.authority < minAuth) minAuth = e.state.globalVars.authority;
    }
    expect(e.state.endResult, 'win');
    expect(e.state.endReason, 'containment_achieved');
    expect(e.state.day, 60);
    expect(minAuth, greaterThanOrEqualTo(s.authorityFloor));
  });

  test('a team of a lesson is back within three days, wherever it goes', () {
    final e = rescuer(const TutorialScript(finalDay: 60, maxTeamTravelDays: 2, maxInvestigateDays: 1));
    final far = [for (final r in e.state.regions.values) if (!r.isRevealed) r.id]..sort((a, b) => e.teamTravelDays(b)!.compareTo(e.teamTravelDays(a)!));
    final out = e.apply(SendTeam(e.state.teams.first.id, far.first));
    expect(out.whereType<TeamSent>(), hasLength(1));
    var days = 0;
    while (e.state.teams.first.isIdle == false && days < 20) {
      e.step();
      days++;
    }
    expect(days, lessThanOrEqualTo(3));
    expect(e.state.regions[far.first]!.isRevealed, isTrue);
  });

  test('injected facts: an infected country (silently breached), points for an ability and for an isolation, a revealed country', () {
    final e = rescuer(const TutorialScript(finalDay: 60));
    final unknown = e.state.regions.values.firstWhere((r) => !r.isRevealed);
    final before = e.state.breachedRegionIds.length;
    e.inject(TutorialPresence(regionId: unknown.id));
    final justified = ((data['free_play'] as Map)['rescuerRules'] as Map)['isolationJustifiedPresence'] as num;
    expect(unknown.aiPresence, greaterThan(justified), reason: 'a clearly infected country');
    expect(e.state.breachedRegionIds.length, before + 1);
    expect(e.step().whereType<RegionBreached>().where((x) => x.regionId == unknown.id), isEmpty, reason: 'no first-breach news for it');

    e.state.globalVars.points = 0;
    final ability = (data['abilities_rescuer']['abilities'] as List).cast<Map<String, dynamic>>().first['id'] as String;
    e.inject(TutorialAffordAbility(ability));
    expect(e.state.globalVars.points, greaterThanOrEqualTo(e.abilityCostOf(ability)!));

    e.state.globalVars.points = 0;
    e.inject(const TutorialAffordIsolation('europe', 'fibre'));
    expect(e.state.globalVars.points, greaterThanOrEqualTo(e.isolationQuote(continent: 'europe', channel: 'fibre').payment));
    expect(e.apply(const SetIsolation(continent: 'europe', channel: 'fibre', on: true)).whereType<CommandRejected>(), isEmpty, reason: 'it can be paid');

    final other = e.state.regions.values.firstWhere((r) => !r.isRevealed);
    e.inject(TutorialReveal(other.id));
    expect(other.isRevealed, isTrue);
  });

  test('the same seed and script give the same lesson twice (deterministic)', () {
    List<double> run() {
      final e = rogue(script);
      final out = <double>[];
      while (!e.state.ended) {
        e.step();
        out.add(e.state.globalVars.points + e.state.globalVars.attention);
      }
      return out;
    }

    expect(run(), run());
  });
}
