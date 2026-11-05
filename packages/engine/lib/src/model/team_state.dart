/// A response team of the rescuer (docs/G11_SPEC.md 4.2, "operations"): idle, travelling to a country, or investigating it.
/// When the investigation ends the country stops being "???" and shows its information.
class TeamState {
  TeamState({required this.id, this.phase = idle, this.targetId, this.daysLeft = 0});

  static const String idle = 'idle';
  static const String travel = 'travel';
  static const String investigate = 'investigate';

  final int id;
  String phase;
  String? targetId;
  int daysLeft;

  bool get isIdle => phase == idle;

  Map<String, dynamic> toJson() => {'id': id, 'phase': phase, if (targetId != null) 'target': targetId, 'days_left': daysLeft};

  factory TeamState.fromJson(Map<String, dynamic> j) =>
      TeamState(id: (j['id'] as num).toInt(), phase: j['phase'] as String, targetId: j['target'] as String?, daysLeft: (j['days_left'] as num).toInt());
}
