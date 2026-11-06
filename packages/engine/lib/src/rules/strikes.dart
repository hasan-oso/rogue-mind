import 'dart:math' as math;

import '../commands.dart';
import '../model/match_state.dart';
import '../rng.dart';
import 'effects.dart';

/// One strike of the plan of a match: which (`id`), on which day, and its definition from data/free_strikes.json.
class StrikePlanItem {
  const StrikePlanItem(this.id, this.day, this.def, [this.luck = 1.0]);
  final String id;
  final int day;
  final Map<String, dynamic> def;

  /// G11n: the luck of this strike, drawn from the seed in 1 - `luckSpread` .. 1 + `luckSpread` (some matches take a gentler blow, some a harder one).
  final double luck;
}

/// G11m: the adversary's big strikes in free play. The plan (which strikes, on which days) is drawn at the start of the match from
/// the seed with its own generator, so it never disturbs the random stream of the match and is the same again when a saved match is
/// resumed. Each strike is announced `warnDays` days ahead (a headline) and then lands: its effects are applied (scaled by the
/// difficulty) and a [StrikeHit] says which countries it hit (rings on the map, a window).
class StrikeSimulator {
  /// [planOverride] (G12a, a lesson): this plan instead of the one drawn from the seed.
  StrikeSimulator({required Map<String, dynamic> config, required String role, required String difficulty, required int seed, List<StrikePlanItem>? planOverride})
      : warnDays = ((config['schedule'] as Map<String, dynamic>)['warnDays'] as num).toInt(),
        scale = (((config['scale'] as Map<String, dynamic>)[role] as Map<String, dynamic>)[difficulty] as num).toDouble(),
        plan = planOverride ?? _draw(config, role, difficulty, seed);

  final int warnDays;
  final double scale;
  final List<StrikePlanItem> plan;

  static List<StrikePlanItem> _draw(Map<String, dynamic> config, String role, String difficulty, int seed) {
    final sched = config['schedule'] as Map<String, dynamic>;
    final count = ((sched['count'] as Map<String, dynamic>)[difficulty] as num).toInt();
    final first = (sched['firstDay'] as num).toInt();
    final last = (sched['lastDay'] as num).toInt();
    final jitter = (sched['jitterDays'] as num).toInt();
    final luckSpread = (sched['luckSpread'] as num).toDouble();
    final mine = [
      for (final s in (config['strikes'] as List).cast<Map<String, dynamic>>())
        if (s['role'] == role) s,
    ];
    final rng = Rng(seed ^ 0x57121CE5);
    final used = <String>{};
    final out = <StrikePlanItem>[];
    for (var k = 0; k < count; k++) {
      // tier 1 for the first slots, rising to tier 3 for the last
      final tier = count <= 1 ? 3 : 1 + (k * 3 ~/ count).clamp(0, 2);
      final free = mine.where((s) => !used.contains(s['id'])).toList();
      if (free.isEmpty) break;
      free.sort((a, b) {
        final da = ((a['tier'] as num) - tier).abs();
        final db = ((b['tier'] as num) - tier).abs();
        return da.compareTo(db);
      });
      final best = free.where((s) => ((s['tier'] as num) - tier).abs() == ((free.first['tier'] as num) - tier).abs()).toList();
      final pick = best[rng.nextInt(best.length)];
      used.add(pick['id'] as String);
      final span = count <= 1 ? 0 : (last - first) * k / (count - 1);
      final day = (first + span + rng.nextIntRange(-jitter, jitter)).round().clamp(first - jitter, last + jitter);
      out.add(StrikePlanItem(pick['id'] as String, day, pick, 1.0 + (rng.nextDouble() * 2 - 1) * luckSpread));
    }
    return out;
  }

  /// The warnings and hits of today (state.day already advanced). A strike whose warning day was skipped still warns once.
  List<EngineEvent> step(MatchState state, {required double pointsMax}) {
    final out = <EngineEvent>[];
    for (final item in plan) {
      final warned = 'strike_warn_${item.id}';
      final hit = 'strike_hit_${item.id}';
      if (state.firedEventIds.contains(hit)) continue;
      if (!state.firedEventIds.contains(warned) && state.day >= item.day - warnDays && state.day < item.day) {
        state.firedEventIds.add(warned);
        out.add(StrikeWarned(item.id, item.day));
      }
      if (state.day >= item.day) {
        state.firedEventIds.add(warned);
        state.firedEventIds.add(hit);
        out.add(StrikeHit(item.id, _apply(state, item, pointsMax)));
      }
    }
    return out;
  }

  double _scaled(String op, double v, double luck) => op == 'mul' ? math.max(0.05, 1 - (1 - v) * scale * luck) : v * scale * luck;

  /// Applies the strike; returns the ids of the countries it hit.
  List<String> _apply(MatchState state, StrikePlanItem item, double pointsMax) {
    final id = item.id;
    EffectApplier.applyAll(
      state,
      [
        for (final e in (item.def['global'] as List? ?? const []).cast<Map<String, dynamic>>())
          {'target': 'global', 'var': e['var'], 'op': e['op'], 'value': _scaled(e['op'] as String, (e['value'] as num).toDouble(), item.luck)},
      ],
      source: 'event',
      sourceId: 'strike_$id',
    );
    final reg = item.def['regions'] as Map<String, dynamic>?;
    if (reg == null) return const [];
    final select = reg['select'] as String;
    final count = (reg['count'] as num).toInt();
    var list = state.regions.values.toList();
    if (select == 'top_presence') {
      list = list.where((r) => r.aiPresence > 0).toList()..sort((a, b) => b.aiPresence.compareTo(a.aiPresence));
    } else if (select == 'top_compute') {
      list.sort((a, b) {
        final c = b.compute.compareTo(a.compute);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
    } else if (select.startsWith('tag:')) {
      final tag = select.substring(4);
      list = list.where((r) => r.tags.contains(tag)).toList();
    }
    final hit = list.take(count).toList();
    for (final r in hit) {
      EffectApplier.applyAll(
        state,
        [
          for (final e in (reg['effects'] as List).cast<Map<String, dynamic>>())
            {'target': {'region': r.id}, 'var': e['var'], 'op': e['op'], 'value': _scaled(e['op'] as String, (e['value'] as num).toDouble(), item.luck)},
        ],
        source: 'event',
        sourceId: 'strike_${id}_${r.id}',
      );
      r.clampAll();
    }
    state.globalVars.clampAll(pointsMax);
    return [for (final r in hit) r.id];
  }
}
