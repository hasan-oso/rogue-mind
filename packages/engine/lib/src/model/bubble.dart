/// A collectible bubble spawned on an exposed region.
class Bubble {
  Bubble({
    required this.id,
    required this.regionId,
    required this.isAlert,
    required this.value,
    required this.remainingDays,
  });

  final String id;
  final String regionId;
  final bool isAlert;
  final int value;
  int remainingDays;

  /// First-breach bubble (id `breach_<region>`): the first foothold of the AI in a region (D75).
  bool get isBreach => id.startsWith('breach_');

  Map<String, dynamic> toJson() => {
        'id': id,
        'region_id': regionId,
        'is_alert': isAlert,
        'value': value,
        'remaining_days': remainingDays,
      };

  factory Bubble.fromJson(Map<String, dynamic> json) => Bubble(
        id: json['id'] as String,
        regionId: json['region_id'] as String,
        isAlert: json['is_alert'] as bool,
        value: json['value'] as int,
        remainingDays: json['remaining_days'] as int,
      );

  Bubble copy() => Bubble(
        id: id,
        regionId: regionId,
        isAlert: isAlert,
        value: value,
        remainingDays: remainingDays,
      );
}

