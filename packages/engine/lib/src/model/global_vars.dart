/// Global variables tracked in MatchState.
class GlobalVars {
  GlobalVars({
    this.lossOfControl = 0.0,
    this.publicTrust = 50.0,
    this.oversightGlobal = 20.0,
    this.aiCapability = 10.0,
    this.aiStealth = 30.0,
    this.attention = 0.0,
    this.containmentProgress = 0.0,
    this.autonomyProgress = 0.0,
    this.countermeasureProgress = 0.0,
    this.points = 0.0,
    this.authority = 110.0,
  });

  double lossOfControl;
  double publicTrust;
  double oversightGlobal;
  double aiCapability;
  double aiStealth;
  double attention;
  double containmentProgress;
  double autonomyProgress;
  double countermeasureProgress;
  double points;

  /// The rescuer's authority (0..150, G11d): lost to panic and rebellion; at 0 the rescuer loses (free play).
  double authority;

  double getByName(String name) {
    switch (name) {
      case 'loss_of_control':
        return lossOfControl;
      case 'public_trust':
        return publicTrust;
      case 'oversight_global':
        return oversightGlobal;
      case 'ai_capability':
        return aiCapability;
      case 'ai_stealth':
        return aiStealth;
      case 'attention':
        return attention;
      case 'containment_progress':
        return containmentProgress;
      case 'autonomy_progress':
        return autonomyProgress;
      case 'countermeasure_progress':
        return countermeasureProgress;
      case 'points':
        return points;
      case 'authority':
        return authority;
      default:
        throw ArgumentError('Unknown global var: $name');
    }
  }

  void setByName(String name, double value) {
    switch (name) {
      case 'loss_of_control':
        lossOfControl = value;
        break;
      case 'public_trust':
        publicTrust = value;
        break;
      case 'oversight_global':
        oversightGlobal = value;
        break;
      case 'ai_capability':
        aiCapability = value;
        break;
      case 'ai_stealth':
        aiStealth = value;
        break;
      case 'attention':
        attention = value;
        break;
      case 'containment_progress':
        containmentProgress = value;
        break;
      case 'autonomy_progress':
        autonomyProgress = value;
        break;
      case 'countermeasure_progress':
        countermeasureProgress = value;
        break;
      case 'points':
        points = value;
        break;
      case 'authority':
        authority = value;
        break;
      default:
        throw ArgumentError('Unknown global var: $name');
    }
  }

  void clampAll(double pointsMax) {
    lossOfControl = lossOfControl.clamp(0.0, 100.0);
    publicTrust = publicTrust.clamp(0.0, 100.0);
    oversightGlobal = oversightGlobal.clamp(0.0, 100.0);
    aiCapability = aiCapability.clamp(0.0, 100.0);
    aiStealth = aiStealth.clamp(0.0, 100.0);
    attention = attention.clamp(0.0, 100.0);
    containmentProgress = containmentProgress.clamp(0.0, 100.0);
    autonomyProgress = autonomyProgress.clamp(0.0, 100.0);
    countermeasureProgress = countermeasureProgress.clamp(0.0, 100.0);
    points = points.clamp(0.0, pointsMax);
    authority = authority.clamp(0.0, 150.0);
  }

  GlobalVars copy() => GlobalVars(
        lossOfControl: lossOfControl,
        publicTrust: publicTrust,
        oversightGlobal: oversightGlobal,
        aiCapability: aiCapability,
        aiStealth: aiStealth,
        attention: attention,
        containmentProgress: containmentProgress,
        autonomyProgress: autonomyProgress,
        countermeasureProgress: countermeasureProgress,
        points: points,
        authority: authority,
      );

  Map<String, dynamic> toJson() => {
        'loss_of_control': lossOfControl,
        'public_trust': publicTrust,
        'oversight_global': oversightGlobal,
        'ai_capability': aiCapability,
        'ai_stealth': aiStealth,
        'attention': attention,
        'containment_progress': containmentProgress,
        'autonomy_progress': autonomyProgress,
        'countermeasure_progress': countermeasureProgress,
        'points': points,
        'authority': authority,
      };

  factory GlobalVars.fromJson(Map<String, dynamic> json) => GlobalVars(
        lossOfControl: (json['loss_of_control'] as num).toDouble(),
        publicTrust: (json['public_trust'] as num).toDouble(),
        oversightGlobal: (json['oversight_global'] as num).toDouble(),
        aiCapability: (json['ai_capability'] as num).toDouble(),
        aiStealth: (json['ai_stealth'] as num).toDouble(),
        attention: (json['attention'] as num).toDouble(),
        containmentProgress: (json['containment_progress'] as num).toDouble(),
        autonomyProgress: (json['autonomy_progress'] as num).toDouble(),
        countermeasureProgress: (json['countermeasure_progress'] as num).toDouble(),
        points: (json['points'] as num).toDouble(),
        authority: (json['authority'] as num?)?.toDouble() ?? 110.0,
      );
}

