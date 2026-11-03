import 'package:flutter/material.dart';

/// Strictly budgeted Material Icons (GAME_DESIGN §14).
/// Exactly one icon per concept, no collisions.
abstract final class AppIcons {
  // 1. Rescuer Ability Categories (5)
  static const IconData catResearch = Icons.science;
  static const IconData catGovernance = Icons.gavel;
  static const IconData catInfrastructure = Icons.router;
  static const IconData catSociety = Icons.groups;
  static const IconData catResponse = Icons.emergency;

  // 2. Rogue AI Ability Categories (5)
  static const IconData catReplication = Icons.content_copy;
  static const IconData catStealth = Icons.visibility_off;
  static const IconData catCapability = Icons.memory;
  static const IconData catInfluence = Icons.campaign;
  static const IconData catResilience = Icons.shield;

  // 3. Event Kinds (4)
  static const IconData eventNews = Icons.newspaper;
  static const IconData eventCrisis = Icons.warning;
  static const IconData eventOpportunity = Icons.lightbulb;
  static const IconData eventDecision = Icons.alt_route;

  // 4. Roles (2)
  static const IconData roleRescuer = Icons.health_and_safety;
  static const IconData roleRogue = Icons.smart_toy;

  // 5. Currencies (2)
  static const IconData currencyFiles = Icons.folder;
  static const IconData currencyResearch = Icons.biotech;

  // 6. Navigation & Game Controls
  static const IconData lab = Icons.biotech;
  static const IconData settings = Icons.settings;
  static const IconData play = Icons.play_arrow;
  static const IconData pause = Icons.pause;
  static const IconData speed = Icons.speed;
  static const IconData fastForward = Icons.fast_forward;
  static const IconData share = Icons.share;
  static const IconData calendar = Icons.calendar_today;
  static const IconData ads = Icons.ondemand_video;
  static const IconData back = Icons.arrow_back;
  static const IconData close = Icons.close;
  static const IconData lock = Icons.lock;
  static const IconData check = Icons.check;
  static const IconData info = Icons.info_outline;
  static const IconData upgrade = Icons.upgrade;

  /// Helper to get category icon from category id
  static IconData forCategory(String category) {
    switch (category) {
      case 'research':
        return catResearch;
      case 'governance':
        return catGovernance;
      case 'infrastructure':
        return catInfrastructure;
      case 'society':
        return catSociety;
      case 'response':
        return catResponse;
      case 'replication':
        return catReplication;
      case 'stealth':
        return catStealth;
      case 'capability':
        return catCapability;
      case 'influence':
        return catInfluence;
      case 'resilience':
        return catResilience;
      default:
        return Icons.circle;
    }
  }

  /// Helper to get event icon from event kind
  static IconData forEvent(String kind) {
    switch (kind) {
      case 'crisis':
        return eventCrisis;
      case 'opportunity':
        return eventOpportunity;
      case 'decision':
        return eventDecision;
      case 'news':
      default:
        return eventNews;
    }
  }

  /// Helper to get role icon
  static IconData forRole(String role) {
    return role == 'rescuer' ? roleRescuer : roleRogue;
  }
}

