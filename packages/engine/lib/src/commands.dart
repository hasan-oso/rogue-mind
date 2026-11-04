import 'model/bubble.dart';

/// Sealed hierarchy of player commands sent to the Engine.
sealed class Command {
  const Command();
}

class BuyAbility extends Command {
  const BuyAbility(this.abilityId);
  final String abilityId;
}

class ChooseEvent extends Command {
  const ChooseEvent(this.eventId, this.choiceIndex);
  final String eventId;
  final int choiceIndex;
}

class CollectBubble extends Command {
  const CollectBubble(this.bubbleId);
  final String bubbleId;
}

class UseAction extends Command {
  const UseAction({required this.abilityId, required this.regionId});
  final String abilityId;
  final String regionId;
}

/// A strategic or local action of data/actions.json (D75). [regionId] is required for local actions.
class PerformAction extends Command {
  const PerformAction(this.actionId, [this.regionId]);
  final String actionId;
  final String? regionId;
}

/// Rescuer only, at day 0: the player's first base (D75/G10 start): the region is revealed and gets a little oversight and
/// trust.
class ChooseStartRegion extends Command {
  const ChooseStartRegion(this.regionId);
  final String regionId;
}

class ApplyAdReward extends Command {
  const ApplyAdReward(this.hookId, [this.payload]);
  final String hookId;
  final Map<String, dynamic>? payload;
}

class AdvanceDay extends Command {
  const AdvanceDay();
}

/// Events emitted by the Engine after applying a command or advancing a step.
sealed class EngineEvent {
  const EngineEvent();
}

class DayAdvanced extends EngineEvent {
  const DayAdvanced(this.day);
  final int day;
}

class EventFired extends EngineEvent {
  const EventFired({required this.eventId, required this.needsPause});
  final String eventId;
  final bool needsPause;
}

class MilestoneReached extends EngineEvent {
  const MilestoneReached(this.id);
  final String id;
}

class TutorialStepFired extends EngineEvent {
  const TutorialStepFired(this.id);
  final String id;
}

class BubbleSpawned extends EngineEvent {
  const BubbleSpawned(this.bubble);
  final Bubble bubble;
}

class BubbleExpired extends EngineEvent {
  const BubbleExpired(this.bubbleId);
  final String bubbleId;
}

class AbilityBought extends EngineEvent {
  const AbilityBought(this.abilityId);
  final String abilityId;
}

class ActionUsedEvent extends EngineEvent {
  const ActionUsedEvent({required this.abilityId, required this.regionId});
  final String abilityId;
  final String regionId;
}

class ActionPerformed extends EngineEvent {
  const ActionPerformed({required this.actionId, this.regionId});
  final String actionId;
  final String? regionId;
}

/// The AI got its first foothold in [regionId] (a first-breach bubble appeared there).
class RegionBreached extends EngineEvent {
  const RegionBreached(this.regionId);
  final String regionId;
}

/// A move of the adversary: kind = campaign (humans cut presence in [regionId]), spread (the AI jumped to [regionId]),
/// stealth, capability.
class OpponentMoved extends EngineEvent {
  const OpponentMoved(this.kind, [this.regionId]);
  final String kind;
  final String? regionId;
}

class StartRegionChosen extends EngineEvent {
  const StartRegionChosen(this.regionId);
  final String regionId;
}

class MatchEnded extends EngineEvent {
  const MatchEnded({required this.result, required this.endingKey});
  final String result;
  final String endingKey;
}

class WarningEmitted extends EngineEvent {
  const WarningEmitted(this.kind);
  final String kind;
}

class CommandRejected extends EngineEvent {
  const CommandRejected(this.reason);
  final String reason;
}

