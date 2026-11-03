// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Zero Oversight';

  @override
  String get commonOkBtn => 'OK';

  @override
  String get commonCancelBtn => 'Cancel';

  @override
  String get commonBackBtn => 'Back';

  @override
  String get commonContinueBtn => 'Continue';

  @override
  String get commonConfirmBtn => 'Confirm';

  @override
  String get commonCloseBtn => 'Close';

  @override
  String get commonYesBtn => 'Yes';

  @override
  String get commonNoBtn => 'No';

  @override
  String get commonLocked => 'Locked';

  @override
  String get commonFree => 'Free';

  @override
  String get commonOwned => 'Owned';

  @override
  String get commonDay => 'Day';

  @override
  String get commonPoints => 'Points';

  @override
  String get commonFiles => 'Files';

  @override
  String get commonResearch => 'Researches';

  @override
  String get commonLoading => 'Loading…';

  @override
  String get commonError => 'Something went wrong';

  @override
  String get homePlayBtn => 'Play';

  @override
  String get homeDailyBtn => 'Daily Challenge';

  @override
  String get homeLabBtn => 'The Lab';

  @override
  String get homeSettingsBtn => 'Settings';

  @override
  String get homeResumeBtn => 'Resume Match';

  @override
  String homeStreak(Object n) {
    return '$n-day streak';
  }

  @override
  String get roleRescuer => 'Rescuer';

  @override
  String get roleRogueAi => 'Rogue AI';

  @override
  String get scenarioTitle => 'Choose a Scenario';

  @override
  String scenarioTier(Object n) {
    return 'Tier $n';
  }

  @override
  String scenarioUnlockBtn(Object n) {
    return 'Unlock for $n files';
  }

  @override
  String scenarioUnlockConfirm(Object n) {
    return 'Spend $n files to unlock this scenario?';
  }

  @override
  String get scenarioUnlockNotenough =>
      'Not enough files. Earn them by finishing matches.';

  @override
  String get scenarioDifficultyNormal => 'Normal';

  @override
  String get scenarioDifficultyHard => 'Hard';

  @override
  String get scenarioDifficultyExpert => 'Expert';

  @override
  String get scenarioDifficultyLockedhint => 'Win the previous level to unlock';

  @override
  String get prematchTitle => 'Mission Briefing';

  @override
  String get prematchModifiers => 'Special Conditions';

  @override
  String prematchAdaptive(Object n) {
    return 'Opponent adapts +$n%';
  }

  @override
  String get prematchStartBtn => 'Start';

  @override
  String get matchPauseBtn => 'Pause';

  @override
  String get matchSpeed1Btn => '×1';

  @override
  String get matchSpeed2Btn => '×2';

  @override
  String get matchSpeed4Btn => '×4';

  @override
  String get matchAbilitiesBtn => 'Abilities';

  @override
  String get matchMenuBtn => 'Menu';

  @override
  String get matchQuitConfirm =>
      'Quitting now forfeits the match reward. Quit?';

  @override
  String matchDayof(Object d, Object t) {
    return 'Day $d of $t';
  }

  @override
  String get matchWarningLoss => 'Warning: close to the loss limit';

  @override
  String get statLossOfControl => 'Loss of Control';

  @override
  String get statPublicTrust => 'Public Trust';

  @override
  String get statOversightGlobal => 'Oversight';

  @override
  String get statAiCapability => 'Capability';

  @override
  String get statAiStealth => 'Stealth';

  @override
  String get statAttention => 'Attention';

  @override
  String get statContainmentProgress => 'Containment';

  @override
  String get statAutonomyProgress => 'Autonomy';

  @override
  String get statCountermeasureProgress => 'Countermeasures';

  @override
  String get regionAiPresence => 'AI Presence';

  @override
  String get regionOversight => 'Oversight';

  @override
  String get regionTrust => 'Trust';

  @override
  String get regionCompute => 'Compute';

  @override
  String get regionConnectivity => 'Connectivity';

  @override
  String get regionFogged => 'Estimated data';

  @override
  String get regionRangeLow => 'Low';

  @override
  String get regionRangeMid => 'Medium';

  @override
  String get regionRangeHigh => 'High';

  @override
  String regionActionRespondBtn(Object n) {
    return 'Respond ($n)';
  }

  @override
  String regionActionSpreadBtn(Object n) {
    return 'Spread ($n)';
  }

  @override
  String regionActionCooldown(Object n) {
    return 'Ready in $n days';
  }

  @override
  String get regionActionNotadjacent =>
      'Needs presence in a neighbouring region';

  @override
  String get tagComputeHub => 'Compute Hub';

  @override
  String get tagResearchCluster => 'Research Cluster';

  @override
  String get tagIndustrialBelt => 'Industrial Belt';

  @override
  String get tagEmergingMarket => 'Emerging Market';

  @override
  String get tagIslandNetwork => 'Island Network';

  @override
  String get tagRemoteArea => 'Remote Area';

  @override
  String get tagFinancialCenter => 'Financial Centre';

  @override
  String get tagDenseMegacity => 'Megacity';

  @override
  String get tagEnergyRich => 'Energy Rich';

  @override
  String get tagLowConnectivity => 'Low Connectivity';

  @override
  String get eventKindNews => 'News';

  @override
  String get eventKindCrisis => 'Crisis';

  @override
  String get eventKindOpportunity => 'Opportunity';

  @override
  String get eventKindDecision => 'Decision';

  @override
  String eventCost(Object n) {
    return 'Cost: $n points';
  }

  @override
  String get eventNotenoughpoints => 'Not enough points';

  @override
  String get eventMilestone => 'Milestone';

  @override
  String eventUpcoming(Object n) {
    return 'Crisis in $n days';
  }

  @override
  String get abilityTitle => 'Ability Tree';

  @override
  String abilityBuyBtn(Object n) {
    return 'Buy ($n)';
  }

  @override
  String abilityRequires(Object x) {
    return 'Requires: $x';
  }

  @override
  String abilityConflicts(Object x) {
    return 'Conflicts with: $x';
  }

  @override
  String get abilityConflictlocked => 'Locked by a conflict';

  @override
  String get catResearch => 'Research';

  @override
  String get catGovernance => 'Governance';

  @override
  String get catInfrastructure => 'Infrastructure';

  @override
  String get catSociety => 'Society';

  @override
  String get catResponse => 'Response';

  @override
  String get catReplication => 'Replication';

  @override
  String get catStealth => 'Stealth';

  @override
  String get catCapability => 'Capability';

  @override
  String get catInfluence => 'Influence';

  @override
  String get catResilience => 'Resilience';

  @override
  String bubblePoints(Object n) {
    return '+$n points';
  }

  @override
  String get bubbleAlert => 'Alert';

  @override
  String get resultWin => 'Victory';

  @override
  String get resultNarrowwin => 'Narrow Victory';

  @override
  String get resultLose => 'Defeat';

  @override
  String get resultNarrowlose => 'Narrow Defeat';

  @override
  String resultDays(Object n) {
    return 'Days: $n';
  }

  @override
  String resultPeak(Object n) {
    return 'Peak: $n';
  }

  @override
  String get resultReward => 'Reward';

  @override
  String get resultDoubled => 'Doubled!';

  @override
  String get resultAgainBtn => 'Play Again';

  @override
  String get resultShareBtn => 'Share';

  @override
  String get resultHomeBtn => 'Menu';

  @override
  String get resultHardunlocked => 'Hard level unlocked!';

  @override
  String get resultExpertunlocked => 'Expert level unlocked!';

  @override
  String get adOptional => 'Optional reward';

  @override
  String get adWatchBtn => 'Watch & earn';

  @override
  String get adNothanksBtn => 'No thanks';

  @override
  String get adUnavailable => 'Not available right now';

  @override
  String adCooldown(Object n) {
    return 'Available in ${n}s';
  }

  @override
  String get adLimitreached => 'Limit reached for this match';

  @override
  String get adDailylimit => 'Daily limit reached';

  @override
  String get adFailed => 'The video didn\'t finish. Nothing was spent.';

  @override
  String get adHookResearchBoost => 'Point Boost';

  @override
  String get adHookDelayOpponent => 'Delay Opponent';

  @override
  String get adHookIntelReport => 'Intel Report';

  @override
  String get adHookQuickResponse => 'Quick Response';

  @override
  String get adHookEventReroll => 'Reroll Event';

  @override
  String get adAdvisor => 'Temporary Advisor';

  @override
  String get adAdvisorDesc => '+30% points for 3 minutes';

  @override
  String get adDoubleReward => 'Double Reward';

  @override
  String get adSecondChance => 'Second Chance';

  @override
  String get adSecondChanceDesc => 'Return to the match from the brink (once)';

  @override
  String get adRewardedinterstitialIntro => 'A short video for +1 research?';

  @override
  String get labTitle => 'The Lab';

  @override
  String get labSubtitle => 'Permanent features for every match';

  @override
  String labCost(Object n) {
    return '$n research';
  }

  @override
  String labAdsprogress(Object a, Object b) {
    return 'Ads $a/$b';
  }

  @override
  String get labWatchBtn => 'Watch';

  @override
  String get labUnlockBtn => 'Unlock';

  @override
  String labNeedresearch(Object n) {
    return 'Needs $n research first';
  }

  @override
  String get labDiscounthint =>
      'You doubled your last match: one video is enough';

  @override
  String get labProgressexpired => 'Progress expired';

  @override
  String labPowertotal(Object n) {
    return 'Total ease: $n%';
  }

  @override
  String get dailyTitle => 'Daily Challenge';

  @override
  String get dailyModifier => 'Today\'s twist';

  @override
  String get dailyBest => 'Best result';

  @override
  String get dailyDone => 'Today\'s challenge done';

  @override
  String dailyStreakbonus(Object n) {
    return 'Streak bonus +$n';
  }

  @override
  String get dailyStartBtn => 'Start Challenge';

  @override
  String shareCaption(Object role, Object result, Object d) {
    return '$role — $result on day $d';
  }

  @override
  String get shareCta => 'Can you stop the AI?';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsSound => 'Sound effects';

  @override
  String get settingsMusic => 'Music';

  @override
  String get settingsVibration => 'Vibration';

  @override
  String get settingsPrivacyoptionsBtn => 'Privacy Options';

  @override
  String get settingsPrivacypolicyBtn => 'Privacy Policy';

  @override
  String get settingsCreditsBtn => 'Credits & Licences';

  @override
  String settingsVersion(Object v) {
    return 'Version $v';
  }

  @override
  String get settingsEconomylogBtn => 'Economy Log';

  @override
  String get settingsResetprogressBtn => 'Reset Progress';

  @override
  String get settingsResetconfirm =>
      'All progress will be erased permanently. Are you sure?';

  @override
  String get tutorialSkipBtn => 'Skip Tutorial';

  @override
  String get tutorialNextBtn => 'Got it';

  @override
  String get creditsFonts => 'Fonts';

  @override
  String get creditsSounds => 'Sounds';

  @override
  String get creditsIcons => 'Icons';

  @override
  String get consentTitle => 'Privacy';

  @override
  String get consentIntro =>
      'This game is free and shows optional ads. You can change your choices in Settings.';

  @override
  String get eventDecisionsHeader => 'Decisions';

  @override
  String get eventEffectsNone => 'No immediate effect';

  @override
  String effectRegional(Object label) {
    return '$label (regions)';
  }

  @override
  String effectDays(Object n) {
    return '${n}d';
  }

  @override
  String get settingsInfoEventsTitle => 'News pop-ups';

  @override
  String get settingsInfoEventsSub =>
      'When off, news appears in the ticker only';
}
