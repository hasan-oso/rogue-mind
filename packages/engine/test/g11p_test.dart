import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11p: the price of an isolation follows its reason. A known infected country (or a continent that holds one, cut as a whole) costs a
/// third of the panic and never starts a rebellion; a preventive cut of a healthy country keeps the full price; a cut is a total stop.
void main() {
  final data = loadTestData();
  final net = NetworkChannels.fromData(data['network'] as Map<String, dynamic>);
  final rules = (data['free_play'] as Map<String, dynamic>)['rescuerRules'] as Map<String, dynamic>;
  final presenceKnown = (rules['isolationJustifiedPresence'] as num).toDouble();
  final mult = (rules['isolationJustifiedPanicMult'] as num).toDouble();

  Engine rescuer() {
    final e = Engine(data: data, scenarioId: 'free_rescuer', difficulty: 'hard', seed: 5, aiTypeId: 'chat');
    e.apply(const ChooseStartRegion('amavi'));
    for (final r in e.state.regions.values) {
      r.aiPresence = 0;
      r.isRevealed = false;
      r.trust = 20; // below rebellionTrustBelow: a harsh act here would start a rebellion
    }
    e.state.globalVars.points = 900;
    return e;
  }

  test('the data: a known country is one with at least 10% presence; the panic share is a third', () {
    expect(presenceKnown, 10);
    expect(mult, closeTo(1 / 3, 0.001));
  });

  test('a known infected country: no rebellion and a third of the panic', () {
    final e = rescuer();
    final r = e.state.regions['lirren']!;
    r.isRevealed = true;
    r.aiPresence = presenceKnown + 5;
    final out = e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true));
    expect(out.whereType<AuthorityLost>(), isEmpty, reason: 'the people see the danger: no rebellion');
    expect(e.isolationJustified('lirren', 'fibre'), isTrue);
    final full = (rules['isolationPanicPerDay'] as Map)['fibre'] as num;
    expect(e.authorityBreakdown!.isolation, closeTo(full * mult, 1e-9));
  });

  test('G12: a justified cut pays half of the lump sum (whole numbers), a preventive one the full sum, once', () {
    final costMult = (rules['isolationJustifiedCostMult'] as num).toDouble();
    final fibre = (rules['isolationPayment'] as Map)['fibre'] as num;
    expect(costMult, 0.5);
    final e = rescuer();
    e.state.regions['lirren']!
      ..isRevealed = true
      ..aiPresence = presenceKnown + 5;
    final q = e.isolationQuote(regionId: 'lirren', channel: 'fibre');
    expect(q.justified, isTrue);
    expect(q.payment, (fibre * costMult).round());
    final full = e.isolationQuote(regionId: 'amavi', channel: 'fibre');
    expect(full.justified, isFalse);
    expect(full.payment, fibre.round(), reason: 'a healthy country: the full price');
    final pts = e.state.globalVars.points;
    e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true));
    expect(pts - e.state.globalVars.points, q.payment.toDouble());
    // a continent that holds a known infected country is justified as a whole: every not-yet-cut country pays half
    final cont = e.state.regions['lirren']!.continent;
    final inside = e.state.regions.values.where((r) => r.continent == cont).length;
    final qc = e.isolationQuote(continent: cont, channel: 'cable');
    expect(qc.justified, isTrue);
    expect(qc.payment, inside * ((rules['isolationPayment'] as Map)['cable'] as num).toInt() ~/ 2);
  });

  test('a preventive cut of a healthy country keeps the full panic and still starts a rebellion', () {
    final e = rescuer();
    final out = e.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true));
    expect(out.whereType<AuthorityLost>().map((x) => x.kind), contains('rebellion'));
    expect(e.isolationJustified('lirren', 'fibre'), isFalse);
    expect(e.authorityBreakdown!.isolation, closeTo(((rules['isolationPanicPerDay'] as Map)['fibre'] as num).toDouble(), 1e-9));
    // an infected country that is NOT known (not investigated) is not a reason either
    final e2 = rescuer();
    e2.state.regions['lirren']!.aiPresence = 40;
    expect(e2.apply(const SetIsolation(regionId: 'lirren', channel: 'fibre', on: true)).whereType<AuthorityLost>(), isNotEmpty);
    expect(e2.isolationJustified('lirren', 'fibre'), isFalse);
    // a known country below the level is not infected enough
    final e3 = rescuer();
    e3.state.regions['lirren']!
      ..isRevealed = true
      ..aiPresence = presenceKnown - 1;
    expect(e3.isolationJustified('lirren', 'fibre'), isFalse);
  });

  test('a continent that holds a known infected country is justified as a whole; one healthy country of it alone is not', () {
    final e = rescuer();
    final continent = e.state.regions['amavi']!.continent;
    final inside = e.state.regions.values.where((r) => r.continent == continent).toList();
    final sick = inside.firstWhere((r) => r.id != 'amavi');
    sick.isRevealed = true;
    sick.aiPresence = presenceKnown + 10;
    final healthy = inside.firstWhere((r) => r.id != sick.id);
    // one healthy country alone: preventive
    expect(e.apply(SetIsolation(regionId: healthy.id, channel: 'cable', on: true)).whereType<AuthorityLost>(), isNotEmpty);
    expect(e.isolationJustified(healthy.id, 'cable'), isFalse);
    // the whole continent: justified for every country of it
    final e2 = rescuer();
    final s2 = e2.state.regions[sick.id]!;
    s2
      ..isRevealed = true
      ..aiPresence = presenceKnown + 10;
    final out = e2.apply(SetIsolation(continent: continent, channel: 'cable', on: true));
    expect(out.whereType<IsolationChanged>().length, inside.length);
    expect(out.whereType<AuthorityLost>(), isEmpty, reason: 'a continent with a known infected country: no rebellion');
    for (final r in inside) {
      expect(e2.isolationJustified(r.id, 'cable'), isTrue, reason: r.id);
    }
    final full = ((rules['isolationPanicPerDay'] as Map)['cable'] as num).toDouble();
    expect(e2.authorityBreakdown!.isolation, closeTo(full * mult * inside.length, 1e-9));
  });

  test('an isolation is a total stop: a cut fibre, cable or satellite carries nothing across it', () {
    final e = rescuer();
    final (a, b) = net.fibre.first;
    e.state.regions[a]!.aiPresence = 60;
    e.state.sourceAge[a] = 10;
    e.state.day = 30;
    // nothing but the one link can reach b: the other regions are empty, the satellite is cut too
    e.state.isolations[b] = {'sat'};
    final before = net.inflowInto(e.state.regions[b]!, e.state, AiTypeRules.none, const {});
    expect(before, greaterThan(0));
    e.state.isolations[b] = {'fibre', 'cable', 'sat'};
    expect(net.inflowInto(e.state.regions[b]!, e.state, AiTypeRules.none, const {}), 0, reason: 'all three channels cut: zero, not a reduction');
  });
}
