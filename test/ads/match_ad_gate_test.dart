import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zerooversight/ads/match_ad_gate.dart';

/// g9e: the in-match ad pacing comes straight from data/ads_config.json (no constants in code).
void main() {
  final config = jsonDecode(File('data/ads_config.json').readAsStringSync()) as Map<String, dynamic>;
  var clock = DateTime(2026, 1, 1, 12);
  var today = 0;

  MatchAdGate gate({int startDay = 30}) => MatchAdGate(
        adsConfig: config,
        adHooksStartDay: startDay,
        now: () => clock,
        rewardedToday: () => today,
      );

  setUp(() {
    clock = DateTime(2026, 1, 1, 12);
    today = 0;
  });

  test('a fresh gate allows an enabled hook after its minimum day and blocks it before', () {
    // G11e: the balance hooks open from day 30 (points button 120); the check is exercised on a copy where the advisor is switched on (minDay 30).
    final g = gate();
    // G12b: the points button opens on day 120, the other balance hooks on day 30
    expect(g.blockFor('research_boost', day: 119), MatchAdBlock.tooEarly);
    expect(g.blockFor('research_boost', day: 120), isNull);
    expect(g.blockFor('delay_opponent', day: 29), MatchAdBlock.tooEarly);
    expect(g.blockFor('delay_opponent', day: 30), isNull);
    expect(g.blockFor('speed_x2', day: 0), isNull, reason: 'speed is open from the start');
    final on = jsonDecode(jsonEncode(config)) as Map<String, dynamic>;
    ((on['rewarded'] as Map)['advisor'] as Map)['enabled'] = true;
    final g2 = MatchAdGate(adsConfig: on, adHooksStartDay: 30, now: () => clock, rewardedToday: () => today);
    expect(g2.blockFor('advisor', day: 29), MatchAdBlock.tooEarly);
    expect(g2.blockFor('advisor', day: 30), isNull);
  });

  test('a disabled hook (event_reroll) and an unknown hook are blocked', () {
    final g = gate();
    expect(g.blockFor('event_reroll', day: 100), MatchAdBlock.disabled);
    expect(g.blockFor('no_such_hook', day: 100), MatchAdBlock.disabled);
  });

  test('global cooldown (45 s) after any ad, then the hook is free again', () {
    final g = gate();
    g.recordShown();
    expect(g.blockFor('delay_opponent', day: 40), MatchAdBlock.globalCooldown);
    clock = clock.add(const Duration(seconds: 44));
    expect(g.blockFor('delay_opponent', day: 40), MatchAdBlock.globalCooldown);
    clock = clock.add(const Duration(seconds: 2));
    expect(g.blockFor('delay_opponent', day: 40), isNull);
  });

  test('a hook has its own cooldown and maximum per match', () {
    final g = gate();
    g.recordShown();
    g.recordEarned('intel_report'); // cooldownSec 180, maxPerMatch 2
    clock = clock.add(const Duration(seconds: 60));
    expect(g.blockFor('intel_report', day: 40), MatchAdBlock.hookCooldown);
    expect(g.cooldownLeft('intel_report'), const Duration(seconds: 120));
    clock = clock.add(const Duration(seconds: 121));
    expect(g.blockFor('intel_report', day: 40), isNull);
    g.recordEarned('intel_report');
    clock = clock.add(const Duration(seconds: 400));
    expect(g.blockFor('intel_report', day: 40), MatchAdBlock.hookCap);
  });

  test('per-match cap (8) and per-day cap (16)', () {
    final g = gate();
    for (var i = 0; i < 8; i++) {
      g.recordEarned(['research_boost', 'delay_opponent', 'intel_report', 'quick_response'][i % 4]);
    }
    clock = clock.add(const Duration(hours: 1));
    expect(g.usedThisMatch, 8);
    expect(g.blockFor('research_boost', day: 130), MatchAdBlock.matchCap);

    final fresh = gate();
    today = 16;
    expect(fresh.blockFor('research_boost', day: 130), MatchAdBlock.dayCap);
  });

  test('one ad at a time and an unavailable ad service', () {
    final g = gate();
    expect(g.blockFor('research_boost', day: 130, busy: true), MatchAdBlock.busy);
    expect(g.blockFor('research_boost', day: 130, adAvailable: false), MatchAdBlock.adUnavailable);
  });

  test('end-of-match hooks: once per match, second chance from day 30, no per-match cap', () {
    final g = gate();
    expect(g.isEndOfMatch('double_reward'), isTrue);
    expect(g.blockFor('double_reward', day: 5), isNull);
    expect(g.blockFor('second_chance', day: 29), MatchAdBlock.tooEarly);
    expect(g.blockFor('second_chance', day: 30), isNull);
    g.recordEarned('double_reward');
    expect(g.blockFor('double_reward', day: 5), MatchAdBlock.onceOnly);
    expect(g.usedThisMatch, 0); // end-of-match hooks do not use the in-match cap
  });
}
