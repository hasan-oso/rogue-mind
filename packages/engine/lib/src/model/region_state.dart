/// Dynamic and static state of a single region.
class RegionState {
  RegionState({
    required this.id,
    this.name = '',
    required this.continent,
    required this.tags,
    required this.compute,
    required this.connectivity,
    required this.pop,
    required this.col,
    required this.row,
    this.aiPresence = 0.0,
    this.oversight = 20.0,
    this.trust = 50.0,
    this.economy = 70.0,
    this.isRevealed = false,
  });

  final String id;
  final String name;
  final String continent;
  final List<String> tags;
  final int compute;
  final int connectivity;
  final int pop;
  final int col;
  final int row;

  double aiPresence;
  double oversight;
  double trust;

  /// 0..100: falls with harsh actions (cutting links, closing data centers), recovers slowly (D75).
  double economy;
  bool isRevealed;

  double getByName(String name) {
    switch (name) {
      case 'ai_presence':
        return aiPresence;
      case 'oversight':
        return oversight;
      case 'trust':
        return trust;
      case 'economy':
        return economy;
      case 'compute':
        return compute.toDouble();
      case 'connectivity':
        return connectivity.toDouble();
      default:
        throw ArgumentError('Unknown region var: $name');
    }
  }

  void setByName(String name, double value) {
    switch (name) {
      case 'ai_presence':
        aiPresence = value;
        break;
      case 'oversight':
        oversight = value;
        break;
      case 'trust':
        trust = value;
        break;
      case 'economy':
        economy = value;
        break;
      default:
        throw ArgumentError('Cannot set static region var: $name');
    }
  }

  void clampAll() {
    aiPresence = aiPresence.clamp(0.0, 100.0);
    oversight = oversight.clamp(0.0, 100.0);
    trust = trust.clamp(0.0, 100.0);
    economy = economy.clamp(0.0, 100.0);
  }

  RegionState copy() => RegionState(
        id: id,
        name: name,
        continent: continent,
        tags: List<String>.from(tags),
        compute: compute,
        connectivity: connectivity,
        pop: pop,
        col: col,
        row: row,
        aiPresence: aiPresence,
        oversight: oversight,
        trust: trust,
        economy: economy,
        isRevealed: isRevealed,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'continent': continent,
        'tags': tags,
        'compute': compute,
        'connectivity': connectivity,
        'pop': pop,
        'col': col,
        'row': row,
        'ai_presence': aiPresence,
        'oversight': oversight,
        'trust': trust,
        'economy': economy,
        'is_revealed': isRevealed,
      };

  factory RegionState.fromJson(Map<String, dynamic> json) {
    String nameStr = '';
    final rawName = json['name'];
    if (rawName is Map) {
      nameStr = (rawName['en'] ?? rawName['ar'] ?? rawName['tr'] ?? '') as String;
    } else if (rawName is String) {
      nameStr = rawName;
    }
    return RegionState(
      id: json['id'] as String,
      name: nameStr,
      continent: json['continent'] as String,
      tags: (json['tags'] as List).map((e) => e as String).toList(),
      compute: json['compute'] as int,
      connectivity: json['connectivity'] as int,
      pop: json['pop'] as int,
      col: json['col'] as int,
      row: json['row'] as int,
      aiPresence: (json['ai_presence'] as num?)?.toDouble() ?? 0.0,
      oversight: (json['oversight'] as num?)?.toDouble() ?? 20.0,
      trust: (json['trust'] as num?)?.toDouble() ?? 50.0,
      economy: (json['economy'] as num?)?.toDouble() ?? 70.0,
      isRevealed: json['is_revealed'] as bool? ?? false,
    );
  }
}

