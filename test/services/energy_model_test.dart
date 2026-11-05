import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/services/energy_model.dart';

/// G11e: match energy - 3 matches, +1 per 30 minutes, the free first day, the refill by ad (3 a day). Pure, clock injected.
void main() {
  final t0 = DateTime(2026, 5, 1, 10);

  EnergyModel model({bool firstDayFree = true, DateTime? firstRun}) => EnergyModel(
        max: 3,
        regenMinutes: 30,
        firstDayFree: firstDayFree,
        refillAdsPerDay: 3,
        firstRun: firstRun,
      );

  test('a new model is full and a match costs one point', () {
    final e = model(firstDayFree: false);
    expect(e.current(t0), 3);
    expect(e.canStart(t0), isTrue);
    expect(e.consume(t0), isTrue);
    expect(e.current(t0), 2);
    expect(e.untilNext(t0), const Duration(minutes: 30));
  });

  test('one point returns every 30 minutes, never above the maximum', () {
    final e = model(firstDayFree: false);
    for (var i = 0; i < 3; i++) {
      expect(e.consume(t0), isTrue);
    }
    expect(e.current(t0), 0);
    expect(e.canStart(t0), isFalse);
    expect(e.consume(t0), isFalse, reason: 'no energy: nothing is paid and nothing changes');
    expect(e.current(t0.add(const Duration(minutes: 29))), 0);
    expect(e.current(t0.add(const Duration(minutes: 30))), 1);
    expect(e.current(t0.add(const Duration(minutes: 95))), 3);
    expect(e.untilNext(t0.add(const Duration(hours: 5))), isNull);
    expect(e.current(t0.add(const Duration(days: 3))), 3);
  });

  test('the countdown to the next point keeps its phase after a partial wait', () {
    final e = model(firstDayFree: false);
    for (var i = 0; i < 3; i++) {
      e.consume(t0);
    }
    final t = t0.add(const Duration(minutes: 40)); // one point back, 10 minutes into the next
    expect(e.current(t), 1);
    expect(e.untilNext(t), const Duration(minutes: 20));
  });

  test('the first 24 hours are free: nothing is consumed', () {
    final e = model(firstRun: t0);
    expect(e.isFirstDay(t0.add(const Duration(hours: 23))), isTrue);
    for (var i = 0; i < 10; i++) {
      expect(e.consume(t0.add(const Duration(hours: 1))), isTrue);
    }
    expect(e.current(t0.add(const Duration(hours: 1))), 3);
    expect(e.isFirstDay(t0.add(const Duration(hours: 24))), isFalse);
    expect(e.consume(t0.add(const Duration(hours: 24))), isTrue);
    expect(e.current(t0.add(const Duration(hours: 24))), 2);
  });

  test('without a first run mark the free day has not started', () {
    final e = model();
    expect(e.isFirstDay(t0), isFalse);
    e.markFirstRun(t0);
    e.markFirstRun(t0.add(const Duration(days: 9))); // set once only
    expect(e.firstRun, t0);
    expect(e.isFirstDay(t0), isTrue);
  });

  test('the refill by ad fills the energy, at most 3 a day, not when full or on the free day', () {
    final e = model(firstDayFree: false);
    expect(e.canRefill(t0), isFalse, reason: 'already full');
    for (var day = 0; day < 1; day++) {
      for (var i = 0; i < 3; i++) {
        e.consume(t0);
        expect(e.canRefill(t0), isTrue);
        expect(e.refillFull(t0), isTrue);
        expect(e.current(t0), 3);
      }
    }
    e.consume(t0);
    expect(e.refillsToday(t0), 3);
    expect(e.canRefill(t0), isFalse, reason: 'the daily limit is reached');
    expect(e.refillFull(t0), isFalse);
    final tomorrow = t0.add(const Duration(days: 1));
    expect(e.refillsToday(tomorrow), 0);
    expect(e.canRefill(tomorrow), isFalse, reason: 'a day later it has regenerated to full');

    final f = model(firstRun: t0);
    expect(f.canRefill(t0), isFalse, reason: 'the free first day needs no refill');
  });

  test('state survives a save and a load', () {
    final e = model(firstDayFree: false, firstRun: t0);
    e.consume(t0);
    e.consume(t0);
    final cfg = {'max': 3, 'regenMinutes': 30, 'firstDayFree': false, 'refillAdsPerDay': 3};
    final again = EnergyModel.fromConfig(cfg, saved: e.toJson());
    expect(again.current(t0), 1);
    expect(again.untilNext(t0), const Duration(minutes: 30));
    expect(again.firstRun, t0);
    expect(again.current(t0.add(const Duration(minutes: 60))), 3);
  });
}
