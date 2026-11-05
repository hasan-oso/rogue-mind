import 'package:engine/engine.dart';
import 'package:test/test.dart';

import 'test_helper.dart';

/// G11c: the mandatory lab step (data/lab_slots.json): 15 options, read by role.
void main() {
  final data = loadTestData();
  final slots = (data['lab_slots']['slots'] as List).cast<Map<String, dynamic>>();
  final all = [for (final s in slots) ...(s['options'] as List).cast<Map<String, dynamic>>()];
  Map<String, dynamic> opt(String id) => all.firstWhere((o) => o['id'] == id);

  test('5 slots x 3 options, every option does something for both roles', () {
    expect(slots.length, 5);
    expect(all.length, 15);
    for (final o in all) {
      for (final role in ['rogue_ai', 'rescuer']) {
        final effects = (o['effects'] as List).cast<Map<String, dynamic>>();
        expect(effects.any((e) => e['role'] == null || e['role'] == role), isTrue, reason: '${o['id']} for $role');
      }
    }
  });

  test('options are read by role', () {
    final shield = LabEffects.fromOptions([opt('lab_s1'), opt('lab_s2')], 'rogue_ai');
    expect(shield.startVarAdd['ai_stealth'], 8);
    expect(shield.stealthFloor, 20);
    expect(shield.authorityStartAdd, 0);
    final resc = LabEffects.fromOptions([opt('lab_s1'), opt('lab_s2'), opt('lab_l2')], 'rescuer');
    expect(resc.authorityStartAdd, 10);
    expect(resc.authorityFloor, 15);
    expect(resc.revealOnStart, 3);
    expect(resc.startPresenceAdd, 0);
    expect(resc.startVarAdd, isEmpty);
    final all15 = LabEffects.fromOptions([opt('lab_l1'), opt('lab_e1'), opt('lab_e2'), opt('lab_e3'), opt('lab_t1'), opt('lab_t2'), opt('lab_t3'), opt('lab_i1'), opt('lab_i2'), opt('lab_i3'), opt('lab_s3')], 'rogue_ai');
    expect(all15.startPointsAdd, 8);
    expect(all15.bubbleChancePct, 20);
    expect(all15.abilityCostPct, -5);
    expect(all15.pointsPct, 6);
    expect(all15.opponentSpeedPct, -3);
    expect(all15.progressRatePct, 4);
    expect(all15.actionCooldownPct, -10);
    expect(all15.eventWarningDays, 3);
    expect(all15.visibilityPctAdd, 10);
    expect(all15.freeIntelReports, 1);
    expect(all15.secondChanceStrength, 10);
    final back = LabEffects.fromJson(all15.toJson());
    expect(back.toJson(), all15.toJson());
  });

  Engine rogueWith(List<String> ids, {int seed = 3}) {
    final lab = LabEffects.fromOptions([for (final i in ids) opt(i)], 'rogue_ai');
    return Engine(data: data, scenarioId: 'free_rogue', seed: seed, aiTypeId: 'chat', labEffects: lab);
  }

  test('starting points, free first ability and extra start presence take effect', () {
    final plain = rogueWith([]);
    final lab = rogueWith(['lab_l1']);
    expect(lab.state.globalVars.points - plain.state.globalVars.points, 8);
    expect(plain.state.ownedAbilityIds, isEmpty);

    final free = rogueWith(['lab_l3']);
    expect(free.state.ownedAbilityIds.length, 1);
    expect(free.state.globalVars.points, plain.state.globalVars.points, reason: 'free means no points spent');

    final base = (data['actions']['rules'] as Map)['freeStartPresence'] as num;
    final wide = rogueWith(['lab_l2'])..apply(const ChooseStartRegion('amavi'));
    expect(wide.state.regions['amavi']!.aiPresence, base + 4);
  });

  test('shorter cooldowns shorten an ability action', () {
    int cooldownAfterUse(List<String> ids) {
      final e = rogueWith(ids);
      e.apply(const ChooseStartRegion('amavi'));
      e.state.globalVars.points = 500;
      e.apply(const BuyAbility('g_rep_1'));
      final target = e.state.regions.values.firstWhere((r) => r.id != 'amavi' && r.aiPresence == 0 && r.isRevealed).id;
      e.state.regions['amavi']!.aiPresence = 30;
      // the ability's targeted action needs an active neighbour: use the one next to amavi in the link graph
      for (final r in e.state.regions.values) {
        final res = e.apply(UseAction(abilityId: 'g_rep_1', regionId: r.id));
        if (res.whereType<ActionUsedEvent>().isNotEmpty) return e.state.cooldowns['action_g_rep_1']!;
      }
      expect(target, isNotEmpty);
      return -1;
    }
    final plain = cooldownAfterUse([]);
    final shorter = cooldownAfterUse(['lab_t3']);
    expect(plain, 15);
    expect(shorter, lessThan(plain));
    expect(shorter, 14);
  });
}
