// ignore_for_file: non_constant_identifier_names
import '../model/match_state.dart';
import '../model/region_state.dart';
import 'ai_types.dart';
import 'closures.dart';
import 'network.dart';
import 'effects.dart';

class HexLink {
  HexLink(this.targetId, this.weight, {this.sea = false});
  final String targetId;
  final double weight;

  /// Sea/air link (data/regions.json links[].sea): subject to airport/seaport closures instead of border closures.
  final bool sea;
}

class SpreadSimulator {
  SpreadSimulator({
    required this.links,
    required this.constants,
    required this.closures,
    this.network,
  });

  /// Free play: the three channels of data/network.json replace the hex graph (docs/G11_SPEC.md 3.5).
  final NetworkChannels? network;

  final Closures closures;

  /// Map of regionId -> list of incoming links (neighbor + extra links)
  final Map<String, List<HexLink>> links;
  final Map<String, dynamic> constants;

  /// Builds topology graph from regions list and extra links.
  static Map<String, List<HexLink>> buildGraph(
    List<RegionState> regionList,
    List<dynamic> extraLinksJson,
  ) {
    final graph = <String, List<HexLink>>{};
    for (final r in regionList) {
      graph[r.id] = [];
    }

    final posMap = <String, RegionState>{};
    for (final r in regionList) {
      posMap['${r.col},${r.row}'] = r;
    }

    // Odd-q hex grid neighbors
    for (final r in regionList) {
      final c = r.col;
      final row = r.row;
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

      for (final coord in neighborCoords) {
        final neighbor = posMap['${coord[0]},${coord[1]}'];
        if (neighbor != null) {
          graph[r.id]!.add(HexLink(neighbor.id, 1.0));
        }
      }
    }

    // Extra non-adjacent links
    for (final l in extraLinksJson) {
      final a = l['a'] as String;
      final b = l['b'] as String;
      final w = (l['w'] as num).toDouble();
      final sea = l['sea'] == true;
      if (graph.containsKey(a) && graph.containsKey(b)) {
        graph[a]!.add(HexLink(b, w, sea: sea));
        graph[b]!.add(HexLink(a, w, sea: sea));
      }
    }

    return graph;
  }

  /// Runs the daily spread, detection, and regional pull step.
  void step(
    MatchState state, {
    required double aiSpreadRate,
    required double aiGrowthRate,
    required double detectionSensitivity,
    required double publicAlarmDecay,
    required double regulationSpeed,
    AiTypeRules type = AiTypeRules.none,
  }) {
    final spreadBase = (constants['spreadBase'] as num).toDouble();
    final growthBase = (constants['growthBase'] as num).toDouble();
    final decayBase = (constants['decayBase'] as num).toDouble();
    final detBase = (constants['detBase'] as num).toDouble();
    final alarmDecayBase = (constants['alarmDecayBase'] as num).toDouble();
    final ovBase = (constants['ovBase'] as num).toDouble();
    final ovErosion = (constants['ovErosion'] as num).toDouble();
    final regionalPull = (constants['regionalPull'] as num).toDouble();

    // Rates modifiers
    var effectiveSpreadBase = spreadBase;
    if (state.rates.containsKey('spread_cut_pct')) {
      effectiveSpreadBase *= (1.0 - state.rates['spread_cut_pct']! / 100.0);
    }

    var effectiveGrowthBase = growthBase;
    if (state.rates.containsKey('growth_pct')) {
      effectiveGrowthBase *= (1.0 + state.rates['growth_pct']! / 100.0);
    }

    var effectiveAlarmDecayBase = alarmDecayBase;
    if (state.rates.containsKey('attention_decay_pct')) {
      effectiveAlarmDecayBase *= (1.0 + state.rates['attention_decay_pct']! / 100.0);
    }

    final C = state.globalVars.aiCapability;
    final S = state.globalVars.aiStealth;
    final totalPop = state.regions.values.fold<int>(0, (sum, r) => sum + r.pop);

    final deltaPMap = <String, double>{};

    // D75: link cuts from actions (link_weight multipliers) and real closures, evaluated once per day
    final linkMult = <String, double>{
      for (final r in state.regions.values)
        r.id: EffectApplier.getMulMultiplier(state, 'link_weight', regionId: r.id, tags: r.tags),
    };

    // Calculate spread and growth for each region
    for (final r in state.regions.values) {
      final o_i = r.oversight;
      final t_i = r.trust;
      final k_i = r.compute;
      final c_i = r.connectivity;
      final P_i = r.aiPresence;

      // Inflow from all connected neighbors
      var inflowSum = 0.0;
      final incoming = network != null ? const <HexLink>[] : (links[r.id] ?? const []);
      if (network != null) inflowSum = network!.inflowInto(r, state, type, linkMult);
      for (final link in incoming) {
        final neighbor = state.regions[link.targetId]!;
        final c_j = neighbor.connectivity;
        if (closures.linkClosed(state, r, neighbor, sea: link.sea)) continue;
        final L_ji = link.weight * ((c_i + c_j) / 200.0) * linkMult[r.id]! * linkMult[neighbor.id]! * type.linkMult(sea: link.sea);
        inflowSum += L_ji * (neighbor.aiPresence / 100.0);
      }

      final inflow_i = effectiveSpreadBase *
          aiSpreadRate *
          inflowSum *
          (1.0 - 0.6 * o_i / 100.0) *
          (1.0 - 0.3 * t_i / 100.0);

      final growth_i = effectiveGrowthBase *
          aiGrowthRate *
          (P_i / 100.0) *
          (1.0 - P_i / 100.0) *
          (0.5 + k_i / 200.0) *
          (0.6 + C / 250.0) *
          (1.0 - 0.5 * o_i / 100.0) *
          type.growthMult(r);

      final decay_i = decayBase * (o_i / 100.0) * (1.0 - S / 150.0);

      final M_i = EffectApplier.getMulMultiplier(
        state,
        'ai_presence',
        regionId: r.id,
        tags: r.tags,
      );

      final deltaP = (inflow_i + growth_i) * M_i - decay_i;
      deltaPMap[r.id] = deltaP;
    }

    // Apply deltaP
    var detectionSum = 0.0;
    for (final r in state.regions.values) {
      final deltaP = deltaPMap[r.id] ?? 0.0;
      r.aiPresence += deltaP;
      final cap = type.presenceCap;
      if (cap != null && r.aiPresence > cap) r.aiPresence = cap;

      final w_i = r.pop / totalPop;
      if (deltaP > 0) {
        detectionSum += deltaP * w_i * type.detectionRegionMult(r);
      }
    }

    // Attention update (GAME_DESIGN §4)
    final deltaA = detBase *
            detectionSensitivity *
            detectionSum *
            (1.0 - S / 120.0) *
            type.detectionMult -
        effectiveAlarmDecayBase * publicAlarmDecay * (state.globalVars.attention / 100.0);

    state.globalVars.attention += deltaA;

    // Global Oversight update (GAME_DESIGN §4)
    final deltaOg = ovBase *
            (state.globalVars.attention / 100.0) *
            (state.globalVars.publicTrust / 100.0) *
            regulationSpeed -
        ovErosion * (state.globalVars.lossOfControl / 100.0);

    state.globalVars.oversightGlobal += deltaOg;

    // Regional pull
    for (final r in state.regions.values) {
      r.oversight += regionalPull * (state.globalVars.oversightGlobal - r.oversight);
      r.trust += regionalPull * (state.globalVars.publicTrust - r.trust);
    }
  }
}

