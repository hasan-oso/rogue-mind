import '../services/game_repository.dart';

/// G11h: the rescuer's points are shown on a x10 scale (data/balance.json `pointsDisplayScale`) so that "+10 points" means the
/// same to both roles, and so do prices, rewards, the counter and the share card. The engine keeps one internal unit, so
/// the balance (and every simulation ratio) is exactly what was calibrated; only what the player READS is scaled. Every
/// number a player reads that is an amount of points goes through here.
class PointsScale {
  PointsScale._();

  /// The factor of [role] ('rescuer' / 'rogue_ai'); 1 when the data has none.
  static double of(String role) {
    final m = GameRepository.instance.balanceConstants['pointsDisplayScale'];
    final v = m is Map ? m[role] : null;
    return v is num && v > 0 ? v.toDouble() : 1.0;
  }

  /// An amount of internal points as the player reads it.
  static double shown(num internal, String role) => internal * of(role);
}
