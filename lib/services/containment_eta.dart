import 'match_controller.dart' show ProgressPoint;

/// G11i: what the "Human containment" strip of the AI's World screen says. Four states, in this order:
/// not discovered yet (the world's attention is under the threshold) / being prepared (discovered, but the humans advance at a
/// tiny rate) / more than 10 years (at this rate it would take longer than the horizon) / the expected time in days.
enum ContainmentState { notDiscovered, preparing, far, eta }

class ContainmentView {
  const ContainmentView(this.state, {this.days = 0, this.ratePerDay = 0});
  final ContainmentState state;

  /// The expected days to 100% (state [ContainmentState.eta]).
  final int days;
  final double ratePerDay;
}

/// The three numbers come from data/balance.json `worldScreen` (rateWindowDays, preparingBelowRate, farHorizonDays).
/// [own] reads the player's own progress (the rescuer's containment, G11m) instead of the adversary's (the humans' countermeasures).
ContainmentView containmentView({
  required bool discovered,
  required double progress,
  required List<ProgressPoint> history,
  required int rateWindowDays,
  required double preparingBelowRate,
  required int farHorizonDays,
  bool own = false,
}) {
  if (!discovered) return const ContainmentView(ContainmentState.notDiscovered);
  // the humans' average advance per day over the last [rateWindowDays] days
  var rate = 0.0;
  if (history.length >= 2) {
    final last = history.last;
    ProgressPoint first = history.first;
    for (final p in history.reversed) {
      first = p;
      if (last.day - p.day >= rateWindowDays) break;
    }
    final span = last.day - first.day;
    if (span > 0) rate = (own ? last.own - first.own : last.opponent - first.opponent) / span;
  }
  if (rate < preparingBelowRate) return ContainmentView(ContainmentState.preparing, ratePerDay: rate);
  final days = ((100.0 - progress) / rate).ceil();
  if (days > farHorizonDays) return ContainmentView(ContainmentState.far, ratePerDay: rate);
  return ContainmentView(ContainmentState.eta, days: days, ratePerDay: rate);
}
