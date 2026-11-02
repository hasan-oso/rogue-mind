/// An active timed effect modifying global or regional variables (D03).
class ActiveEffect {
  ActiveEffect({
    required this.id,
    required this.target,
    required this.variable,
    required this.op,
    required this.value,
    required this.remainingDays,
    this.tag,
    this.regionId,
  });

  final String id;
  /// 'global', 'tag', or 'region'
  final String target;
  final String variable;
  /// 'add', 'mul', or 'set'
  final String op;
  final double value;
  int remainingDays;
  final String? tag;
  final String? regionId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'target': target,
        'variable': variable,
        'op': op,
        'value': value,
        'remaining_days': remainingDays,
        if (tag != null) 'tag': tag,
        if (regionId != null) 'region_id': regionId,
      };

  factory ActiveEffect.fromJson(Map<String, dynamic> json) => ActiveEffect(
        id: json['id'] as String,
        target: json['target'] as String,
        variable: json['variable'] as String,
        op: json['op'] as String,
        value: (json['value'] as num).toDouble(),
        remainingDays: json['remaining_days'] as int,
        tag: json['tag'] as String?,
        regionId: json['region_id'] as String?,
      );

  ActiveEffect copy() => ActiveEffect(
        id: id,
        target: target,
        variable: variable,
        op: op,
        value: value,
        remainingDays: remainingDays,
        tag: tag,
        regionId: regionId,
      );
}

