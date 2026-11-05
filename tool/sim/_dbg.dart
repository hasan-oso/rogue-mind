// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'package:engine/engine.dart';

void main() {
  final names = ['scenarios','balance','regions','abilities_rescuer','abilities_rogue','ads_config','lab_features','economy','actions','ai_types','free_play','free_events','free_strikes','lab_slots','network'];
  final data = {for (final n in names) n: jsonDecode(File('data/$n.json').readAsStringSync()) as Map<String, dynamic>};
  final e = Engine(data: data, scenarioId: 'free_rescuer', difficulty: 'normal', seed: 7001, aiTypeId: 'chat');
  e.apply(const ChooseStartRegion('amavi'));
  for (var d = 0; d < 200 && !e.state.ended; d++) {
    if (e.state.pendingEvent != null) e.apply(ChooseEvent(e.state.pendingEvent!['id'] as String, 0));
    final out = e.step();
    if (d % 10 == 0 || out.any((x) => x is StrikeHit)) {
      final b = e.authorityBreakdown;
      print('day ${e.state.day} auth ${e.state.globalVars.authority.toStringAsFixed(1)} att ${e.state.globalVars.attention.toStringAsFixed(0)} loc ${e.state.globalVars.lossOfControl.toStringAsFixed(0)} drain ${b?.total.toStringAsFixed(2)} (att ${b?.attention.toStringAsFixed(2)} spread ${b?.spread.toStringAsFixed(2)}) ${out.whereType<StrikeHit>().map((x) => x.strikeId).join(',')}');
    }
  }
  print('end ${e.state.endReason}');
}
