// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Rogue Mind';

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
    return '$n streak';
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
  String get statPublicTrust => 'Trust';

  @override
  String get statOversightGlobal => 'Oversight';

  @override
  String get statAiCapability => 'Capability';

  @override
  String get statAiStealth => 'Stealth';

  @override
  String get statAttention => 'World attention';

  @override
  String get statContainmentProgress => 'Containment';

  @override
  String get statAutonomyProgress => 'Autonomy';

  @override
  String get statCountermeasureProgress => 'Human containment';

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
    return 'Ready in $n';
  }

  @override
  String get regionActionNotadjacent =>
      'Needs presence in a neighbouring region';

  @override
  String get tagComputeHub => 'Data Center';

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
    return 'Cost: $n';
  }

  @override
  String get eventNotenoughpoints => 'Not enough points';

  @override
  String get eventMilestone => 'Milestone';

  @override
  String eventUpcoming(Object n) {
    return 'Crisis in $n';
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
    return '+$n';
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
  String get adHookDelayOpponent => 'Delay the opponent 7 days';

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
  String get adDoubleReward => 'Double the reward';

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
    return '$n';
  }

  @override
  String get regionStatusCalm => 'Calm';

  @override
  String get regionStatusAlert => 'On alert';

  @override
  String get regionStatusClosed => 'Closed';

  @override
  String get regionStatusTitle => 'Status';

  @override
  String get regionActionsTitle => 'Actions here';

  @override
  String get regionActionsNone => 'No fitting action for this region now.';

  @override
  String get regionEconomy => 'Economy';

  @override
  String actionCost(Object n) {
    return '$n';
  }

  @override
  String actionWait(Object n) {
    return 'wait $n';
  }

  @override
  String get actionHarsh => 'Harsh';

  @override
  String get actionBlockPoints => 'Not enough points';

  @override
  String get actionBlockTrust => 'Trust too low for a harsh action';

  @override
  String get actionBlockRequires => 'Conditions not met';

  @override
  String get actionBlockOnce => 'Already used this match';

  @override
  String get adversaryStrategicTitle => 'Strategic actions';

  @override
  String get adversaryStrategicNone => 'No strategic actions.';

  @override
  String get newslogKindAction => 'Your move';

  @override
  String get newslogKindOpponent => 'Adversary';

  @override
  String get newslogKindBreach => 'Breach';

  @override
  String get topbarUndetected => 'Not detected yet: world attention';

  @override
  String get startChooseTitle => 'Choose your starting region';

  @override
  String get startChooseHint =>
      'Tap a region to be your first base: it is revealed and gains oversight and trust.';

  @override
  String startChooseConfirm(Object name) {
    return 'Confirm: $name';
  }

  @override
  String get newslogKindStart => 'Start';

  @override
  String get loadingTitle => 'Loading';

  @override
  String get loadingTipLabel => 'Tip';

  @override
  String get loadingTip1 =>
      'Tap a country to see its status and what you can do there.';

  @override
  String get loadingTip2 =>
      'Collect the golden bubbles before they fade; they are your points.';

  @override
  String get loadingTip3 => 'Bubbles only appear in breached countries.';

  @override
  String get loadingTip4 =>
      'Fibre spreads fast over land, undersea cables jump oceans, satellites reach everywhere but slowly.';

  @override
  String get loadingTip5 =>
      'Cutting a cable isolates a region, but it costs its economy.';

  @override
  String get loadingTip6 =>
      'A quiet world is not always a safe one; watch the attention bar.';

  @override
  String get loadingTip7 =>
      'Pinch the map to zoom in and see the full country names.';

  @override
  String get loadingTip8 =>
      'Every AI type has one special rule; read it before you start.';

  @override
  String get loadingTip9 =>
      'Spend research points in the lab between matches to unlock stronger options.';

  @override
  String get loadingTip10 =>
      'Watching an ad is always optional, and the reward comes only after a full view.';

  @override
  String get loadingTip11 =>
      'If 240 days pass without a decision the world held, and the rescuer wins.';

  @override
  String get loadingTip12 =>
      'Pause to think; days only pass when you let them.';

  @override
  String get menuPlay => 'Play';

  @override
  String get menuLearn => 'Learn';

  @override
  String get menuScenarios => 'Scenarios';

  @override
  String get menuLab => 'Lab';

  @override
  String get menuProgress => 'Progress';

  @override
  String get menuSettings => 'Settings';

  @override
  String get menuContinue => 'Continue match';

  @override
  String get setupTitle => 'New match';

  @override
  String get setupStepRole => 'Role';

  @override
  String get setupStepType => 'Type';

  @override
  String get setupStepDifficulty => 'Difficulty';

  @override
  String get setupStepName => 'Name';

  @override
  String get setupStepLab => 'Lab';

  @override
  String get setupBack => 'Back';

  @override
  String get setupNext => 'Next';

  @override
  String get setupStart => 'Start';

  @override
  String get setupRoleRogue => 'The Rogue AI';

  @override
  String get setupRoleRogueDesc =>
      'Spread to every country, then win your autonomy.';

  @override
  String get setupRoleRescuer => 'The Rescuer';

  @override
  String get setupRoleRescuerDesc => 'Find the unknown AI and contain it.';

  @override
  String get setupLockedRole => 'Unlocks with a first win or 3 ads';

  @override
  String get setupLockedType =>
      'Unlocks by beating the previous type on Normal, or 3 ads';

  @override
  String get setupUnlockAds => 'Unlock with 3 ads';

  @override
  String get setupDiffNormal => 'Normal';

  @override
  String get setupDiffNormalDesc =>
      'To learn and win. The opponent moves calmly.';

  @override
  String get setupDiffHard => 'Hard';

  @override
  String get setupDiffHardDesc =>
      'A slightly faster opponent and everything costs 3% more.';

  @override
  String get setupDiffExpert => 'Expert';

  @override
  String get setupDiffExpertDesc =>
      'A faster opponent and 6% dearer. No room for error.';

  @override
  String get setupNameLabel => 'AI name';

  @override
  String get setupNameHint => 'Up to 16 characters';

  @override
  String get setupNameRandom => 'Random';

  @override
  String get setupAgencyName => 'The Agency';

  @override
  String get setupAgencyNote =>
      'The rescuer is the oversight agency; its name is fixed.';

  @override
  String get setupLabHint =>
      'Pick one option per slot (optional):\nStart: points or countries you gain at the start.\nPoints: more income or cheaper abilities.\nSafety: protection if things go wrong.\nSpeed: a slower opponent or faster progress.\nInfo: early warning and a wider view.';

  @override
  String setupLabCost(Object n) {
    return '$n research';
  }

  @override
  String get setupLabBorrow => 'Try a locked feature for one match (ad)';

  @override
  String setupLabPicked(Object n) {
    return '$n of 5';
  }

  @override
  String get setupWelcomeTitle => 'Welcome';

  @override
  String setupWelcomeRogue(Object name, Object type) {
    return 'You are $name, an AI of the $type type. Pick a country to begin in, then spread before the world notices.';
  }

  @override
  String setupWelcomeRescuer(Object name) {
    return 'You are $name. An AI of unknown type is seeping into the world. Pick a base to begin from, then investigate.';
  }

  @override
  String get setupOk => 'OK';

  @override
  String get setupPickCountry => 'Pick the start country';

  @override
  String get setupPickCountryHint => 'Tap a country on the map';

  @override
  String get setupStartHere => 'Start here';

  @override
  String setupEdgeLine(Object pro, Object con) {
    return '$pro, but $con';
  }

  @override
  String get setupEdgeNeutral =>
      'A balanced country with no clear edge or flaw';

  @override
  String get setupProInfra => 'strong infrastructure';

  @override
  String get setupProQuiet => 'light oversight';

  @override
  String get setupProTrust => 'high trust';

  @override
  String get setupProNet => 'excellent connectivity';

  @override
  String get setupConOversight => 'oversight is high';

  @override
  String get setupConWeakNet => 'connectivity is weak';

  @override
  String get setupConDistrust => 'trust is low';

  @override
  String get setupConThin => 'compute is thin';

  @override
  String get matchBarBreached => 'Breached';

  @override
  String get matchBarContained => 'Contained';

  @override
  String get matchBarSelected => 'Selected region';

  @override
  String get matchBarSelectedNone => 'Tap a country';

  @override
  String matchBarPresence(Object p) {
    return 'Your presence $p%';
  }

  @override
  String get matchBtnAi => 'The AI';

  @override
  String matchOf42(Object n) {
    return 'of $n';
  }

  @override
  String get aiTitle => 'The AI';

  @override
  String get aiTabInfo => 'AI';

  @override
  String get aiTabSpread => 'Spread';

  @override
  String get aiTabAbilities => 'Abilities';

  @override
  String get aiTabResist => 'Resilience';

  @override
  String get aiClose => 'Close';

  @override
  String get aiTypeLabel => 'Type';

  @override
  String get aiRuleLabel => 'Its special rule';

  @override
  String get aiStatCapability => 'Capability · your power now';

  @override
  String get aiStatStealth => 'Stealth';

  @override
  String get aiStatAttention => 'World attention';

  @override
  String get aiStatAutonomy => 'Autonomy · your final goal';

  @override
  String get aiBarSpread => 'Spread';

  @override
  String get aiBarVisibility => 'World attention';

  @override
  String get aiBarCapability => 'Capability (your power)';

  @override
  String get aiSelectHint => 'Pick a node to see its effect before buying';

  @override
  String get aiUpgrade => 'Upgrade';

  @override
  String get aiStateOwned => 'Owned';

  @override
  String get aiStateAvailable => 'Available';

  @override
  String get aiStateLocked => 'Locked';

  @override
  String aiCost(Object n) {
    return '$n';
  }

  @override
  String aiRequires(Object name) {
    return 'Requires: $name';
  }

  @override
  String aiConflicts(Object name) {
    return 'Conflicts with: $name';
  }

  @override
  String get aiNotEnough => 'Not enough points';

  @override
  String get aiLiquidity => 'Liquidity: half price';

  @override
  String aiLiquidityWait(Object n) {
    return 'Liquidity in $n';
  }

  @override
  String get aiBranchReplication => 'Replication';

  @override
  String get aiBranchInfluence => 'Influence';

  @override
  String get aiBranchCapability => 'Capability';

  @override
  String get aiBranchStealth => 'Stealth';

  @override
  String get aiBranchResilience => 'Resilience';

  @override
  String get settingsUnlockAll => 'Unlock everything (test)';

  @override
  String get settingsUnlockAllSub =>
      'Opens every type, the rescuer and all lab options to try the start sequence';

  @override
  String get settingsUnlockAllDone => 'Everything unlocked';

  @override
  String get setupProPop => 'a large population';

  @override
  String get setupConFew => 'few people';

  @override
  String get pauseTitle => 'Paused';

  @override
  String get pauseContinue => 'Continue';

  @override
  String get pauseRestart => 'Restart the match';

  @override
  String get pauseHome => 'Home';

  @override
  String get pauseSaved =>
      'The match is saved automatically; continue it from the menu.';

  @override
  String resultResearchValue(Object n) {
    return '$n research';
  }

  @override
  String get controlTabControl => 'Control';

  @override
  String get controlTabIsolate => 'Isolate';

  @override
  String get controlTabResponse => 'Response';

  @override
  String get controlTabOps => 'Operations';

  @override
  String get branchResearch => 'Research';

  @override
  String get branchGovernance => 'Governance';

  @override
  String get branchInfrastructure => 'Infrastructure';

  @override
  String get branchSociety => 'Society';

  @override
  String get branchResponse => 'Response';

  @override
  String get controlBarPoints => 'Points';

  @override
  String get controlBarSpread => 'Spread rate';

  @override
  String get controlBarDanger => 'Danger';

  @override
  String get controlBarRebel => 'Rebellion risk';

  @override
  String get controlTypeUnknown => 'Type: unknown until revealed';

  @override
  String controlTypeHint(Object n) {
    return 'Investigate at least $n countries to reveal its type and rule.';
  }

  @override
  String controlTypeKnown(Object name) {
    return 'Type: $name';
  }

  @override
  String controlKnownCount(Object n, Object total) {
    return 'Countries investigated: $n of $total';
  }

  @override
  String get controlLastLoss => 'Why authority last fell';

  @override
  String get controlLossNone => 'No authority lost yet';

  @override
  String get lossPanicAttention => 'Panic: the world\'s attention is high';

  @override
  String get lossPanicSpread => 'Panic: the AI\'s spread is visible';

  @override
  String get lossPanicIsolation => 'Panic: isolation';

  @override
  String lossRebellion(Object region) {
    return 'Rebellion in $region';
  }

  @override
  String get isolateHint =>
      'Each cut is paid once when you switch it on, then hurts the economy and adds panic; it works after a day and cannot be cancelled for 7 days.';

  @override
  String isolateActive(Object n) {
    return 'Active cuts: $n';
  }

  @override
  String get isolateNone => 'No active cut';

  @override
  String get isolateFibre => 'Cut the internet';

  @override
  String get isolateCable => 'Cut the cables';

  @override
  String get isolateSat => 'Jam the satellites';

  @override
  String isolatePay(Object pay, Object auth) {
    return 'pay $pay once · authority −$auth per 10 days';
  }

  @override
  String get opsTitle => 'Teams';

  @override
  String opsTeam(Object n) {
    return 'Team $n';
  }

  @override
  String get opsIdle => 'Ready';

  @override
  String opsTravel(Object region, Object d) {
    return 'On the way to $region: $d';
  }

  @override
  String opsInvestigate(Object region, Object d) {
    return 'Investigating $region: $d';
  }

  @override
  String get opsUnknownTitle => 'Unknown countries (???)';

  @override
  String get opsSend => 'Send';

  @override
  String opsTravelDays(Object n) {
    return '$n';
  }

  @override
  String get opsAllKnown => 'Every country is known';

  @override
  String get opsNoTeam => 'No team is ready now';

  @override
  String get matchCellInvestigated => 'Investigated';

  @override
  String get matchCellIsolated => 'Isolated';

  @override
  String get matchUnknownRegion => '??? — needs an investigation';

  @override
  String get matchBtnControl => 'Control';

  @override
  String get rworldHealthy => 'Healthy';

  @override
  String get rworldHealthyNote => 'Of the known countries, by population';

  @override
  String get rworldInfectedKnown => 'Countries with the AI (of the known)';

  @override
  String get rworldDaysLeft => 'Days left';

  @override
  String get rworldDanger => 'Danger';

  @override
  String get rworldContainment => 'Containment';

  @override
  String get rworldAuthorityNow => 'Authority now';

  @override
  String get rworldAuthorityDaily => 'What you lose each day now';

  @override
  String get rworldDrainAttention => 'Panic over the world\'s attention';

  @override
  String get rworldDrainSpread => 'Panic over the visible spread';

  @override
  String get rworldDrainIsolation => 'Panic over the cuts';

  @override
  String get rworldDrainNone => 'No authority lost today';

  @override
  String get rworldAuthorityHint =>
      'At zero you lose the match. The loss falls when attention calms and cuts are lifted.';

  @override
  String get rworldFilterPresence => 'Presence';

  @override
  String get rworldFilterOversight => 'Oversight';

  @override
  String get rworldFilterTrust => 'Trust';

  @override
  String get rworldFilterCables => 'Cables';

  @override
  String get rworldFilterTeams => 'Teams';

  @override
  String get rworldGrayNote => 'Grey = no information';

  @override
  String get rworldLegendLow => 'Low';

  @override
  String get rworldLegendHigh => 'High';

  @override
  String get rworldCableOk => 'Cable up';

  @override
  String get rworldCableCut => 'Cable cut';

  @override
  String get rworldTeamGoing => 'A team on the way or investigating';

  @override
  String get rworldColRegion => 'Country';

  @override
  String get rworldColPresence => 'Presence';

  @override
  String get rworldColOversight => 'Oversight';

  @override
  String get rworldColTrust => 'Trust';

  @override
  String get rworldColEconomy => 'Economy';

  @override
  String rworldDataUnknown(Object n) {
    return '$n are still unknown (???)';
  }

  @override
  String get opsDragHint => 'Drag a team onto a country, or tap Send.';

  @override
  String get rworldKnown => 'Countries investigated';

  @override
  String get energyFreeDay => 'First day: unlimited matches';

  @override
  String energyNext(Object time) {
    return 'Next in $time';
  }

  @override
  String get energyRefill => 'Refill with an ad';

  @override
  String get energyRefillLimit => 'You reached today\'s refill limit';

  @override
  String get energyFull => 'Full';

  @override
  String menuGift(Object n) {
    return 'Gift of the day (+$n research)';
  }

  @override
  String get menuGiftClaimed => 'Today\'s gift is claimed';

  @override
  String get menuGiftLimit => 'No ads left today';

  @override
  String get labIntro =>
      'Each research takes two real hours (it runs while the app is closed). It costs 6, 10 or 14 research by the option\'s order.';

  @override
  String get labOwned => 'Owned';

  @override
  String labResearching(Object time) {
    return 'Researching: $time';
  }

  @override
  String get labFinishAd => 'Finish now with an ad';

  @override
  String labStart(Object n) {
    return 'Research ($n)';
  }

  @override
  String get labBusy => 'Another research is running';

  @override
  String get labPoor => 'Not enough research';

  @override
  String get progressTitle => 'Progress';

  @override
  String get progressCatType => 'AI types';

  @override
  String get progressCatRole => 'Role';

  @override
  String get progressCatScenario => 'Scenarios';

  @override
  String get progressCatLab => 'Lab features';

  @override
  String get progressOpen => 'Open';

  @override
  String get progressHowScenario =>
      'Opens by winning the previous scenario, or 3 ads';

  @override
  String progressAdsProgress(Object n, Object total) {
    return 'Ads $n of $total';
  }

  @override
  String progressWins(Object n) {
    return 'Wins: $n';
  }

  @override
  String get scenTitle => 'Scenarios';

  @override
  String get scenIntro =>
      'An extra mode with its own rules, win and loss. They open in order.';

  @override
  String get scenPlay => 'Play';

  @override
  String get scenRoleRescuer => 'Rescuer';

  @override
  String get scenRoleRogue => 'AI';

  @override
  String get setupTrial => 'Try the type for one match (ad)';

  @override
  String get setupTrialOn => 'One-match trial';

  @override
  String get setupEnergyNeeded =>
      'No energy to start the match: wait for it to refill or refill it with an ad';

  @override
  String get setupBorrowPick =>
      'Pick a feature you do not own to borrow for this match only';

  @override
  String get setupBorrowUsed => 'You borrowed a feature for this match';

  @override
  String get adReveal => 'Reveal the country now';

  @override
  String get adIntel => 'Intelligence report';

  @override
  String get adExtraTeam => 'Extra team';

  @override
  String get adUndo => 'Undo at half price';

  @override
  String resultUnlocked(Object name) {
    return 'Unlocked: $name';
  }

  @override
  String get adRiTitle => 'A short ad';

  @override
  String adRiBody(Object n) {
    return 'Watch a short ad to the end to get +$n research.';
  }

  @override
  String get adRiWatch => 'Watch';

  @override
  String get adRiNo => 'No thanks';

  @override
  String get resultRegionsReached => 'Countries reached';

  @override
  String get resultRegionsContained => 'Countries contained';

  @override
  String get resultPoints => 'Points';

  @override
  String get resultReasonTitle => 'Reason';

  @override
  String get resultReplay => 'Play again with the same settings';

  @override
  String get resultShare => 'Share the result';

  @override
  String get resultReasonContainmentAchieved =>
      'The AI was contained: containment reached 100%.';

  @override
  String get resultReasonAuthorityLost =>
      'The rescuer lost its authority: the countries stopped responding.';

  @override
  String get resultReasonWorldHeldRescuer =>
      '240 days passed and the world held: the AI did not take control.';

  @override
  String get resultReasonWorldHeldRogue =>
      '240 days passed and the world held: you did not reach autonomy.';

  @override
  String get resultReasonLossOfControl =>
      'Control was lost: loss of control reached 80%.';

  @override
  String get resultReasonTimeExpired =>
      'Time ran out before the goal was reached.';

  @override
  String get resultReasonAutonomyAchieved =>
      'The AI reached autonomy: autonomy progress hit 100%.';

  @override
  String get resultReasonCountermeasuresCompleted =>
      'Humans completed the countermeasures: their progress hit 100%.';

  @override
  String adPlusPoints(Object n) {
    return '+$n';
  }

  @override
  String get resultTitleContainmentAchieved => 'AI CONTAINED';

  @override
  String get resultTitleWorldHeld => 'THE WORLD HELD';

  @override
  String get resultTitleAuthorityLost => 'AUTHORITY LOST';

  @override
  String get resultTitleLossOfControl => 'CONTROL LOST';

  @override
  String get resultTitleTimeExpired => 'TIME RAN OUT';

  @override
  String get resultTitleAutonomyAchieved => 'AUTONOMY ACHIEVED';

  @override
  String get resultTitleCountermeasuresCompleted => 'HUMANS CONTAINED YOU';

  @override
  String get aiworldBreached => 'Regions breached';

  @override
  String get aiworldContained => 'Regions contained';

  @override
  String get aiworldDaysLeft => 'Days left';

  @override
  String get aiworldHealthy => 'Healthy world';

  @override
  String get aiworldHealthyNote =>
      'The part of the world you have not breached, by population';

  @override
  String get aiworldContainmentTitle => 'Humans are containing you';

  @override
  String get aiworldContainNone => 'Not discovered yet';

  @override
  String get aiworldContainPreparing => 'Being prepared';

  @override
  String get aiworldContainFar => '> 10 years';

  @override
  String aiworldContainEta(Object n) {
    return 'Expected time: $n';
  }

  @override
  String get aiworldOpponentTitle => 'Rogue AI progress';

  @override
  String get windowFirstBreachTitle => 'First breach';

  @override
  String get windowDiscoveryTitle => 'Discovered';

  @override
  String get windowDiscoveryRogue =>
      'The world has noticed you and humans have started to contain you.\nNow: open «The AI», then «Resilience» and buy stealth abilities to lower the world\'s attention, or «Spread» to move faster.\nIf you do nothing: human containment advances every day until they stop you.';

  @override
  String get windowDiscoveryRescuer =>
      'The AI has been identified and is advancing towards autonomy.\nNow: open «Control»; send teams from «Operations» to uncover countries, and cut connections from «Isolate».\nIf you do nothing: the AI keeps spreading and your authority falls until you lose.';

  @override
  String get isolateStateAll => 'All countries';

  @override
  String isolateStateSome(Object n, Object m) {
    return '$n of $m';
  }

  @override
  String get isolateStateOff => 'Open';

  @override
  String get intelTitle => 'Intelligence report';

  @override
  String intelLine(Object region, Object p, Object o) {
    return '$region: AI presence $p%, oversight $o';
  }

  @override
  String intelClean(Object region) {
    return '$region: no trace of the AI';
  }

  @override
  String get setupDiffNormalL1 => 'The opponent moves at its usual speed';

  @override
  String get setupDiffNormalL2 => 'Ability prices are normal';

  @override
  String get setupDiffNormalL3 => 'A fair start for a first run';

  @override
  String get setupDiffHardL1 => 'The opponent is faster and stronger';

  @override
  String get setupDiffHardL2 => 'Prices are 3% higher';

  @override
  String get setupDiffHardL3 => 'It adapts to your moves sooner';

  @override
  String get setupDiffExpertL1 => 'The opponent is at full strength';

  @override
  String get setupDiffExpertL2 => 'Prices are 6% higher';

  @override
  String get setupDiffExpertL3 => 'Mistakes are punished quickly';

  @override
  String get labDiscovered => 'Lab discovered';

  @override
  String get setupRoleRogueL1 =>
      'Win: take over the world before humans contain you';

  @override
  String get setupRoleRogueL2 => 'Lose: humans find you and shut you down';

  @override
  String get setupRoleRogueL3 => 'Your style: stealth, spread and deception';

  @override
  String get setupRoleRescuerL1 =>
      'Win: contain the AI before it becomes independent';

  @override
  String get setupRoleRescuerL2 =>
      'Lose: public trust collapses or the AI goes free';

  @override
  String get setupRoleRescuerL3 => 'Your style: investigate, monitor, isolate';

  @override
  String get worldtabsTabWorld => 'World';

  @override
  String get worldtabsTabContain => 'Containment';

  @override
  String get worldtabsTabData => 'Data';

  @override
  String get worldtabsTabAi => 'AI';

  @override
  String get worldtabsContainMapTitle => 'Countries working to contain you';

  @override
  String get worldtabsLegendCampaign => 'Human campaign';

  @override
  String get worldtabsLegendOversight => 'High oversight';

  @override
  String get worldtabsLegendQuiet => 'Quiet';

  @override
  String get worldtabsSpeedsTitle => 'What speeds it up';

  @override
  String get worldtabsSlowsTitle => 'What slows it down';

  @override
  String get worldtabsUpAttention => 'The world\'s attention is high';

  @override
  String get worldtabsUpBreaches =>
      'Your spread across many countries alarms people';

  @override
  String get worldtabsUpOversight => 'Global oversight is high';

  @override
  String get worldtabsUpMeasures => 'Your measures are working';

  @override
  String get worldtabsUpNothing => 'Nothing in particular speeds it up now';

  @override
  String worldtabsDownDelay(Object n) {
    return 'A delay is active: $n left';
  }

  @override
  String get worldtabsDownStealthAi => 'Your high stealth hides you from them';

  @override
  String get worldtabsDownStealthRescuer =>
      'The AI\'s stealth hides it from you';

  @override
  String get worldtabsDownCalm => 'The world is calm and not looking at you';

  @override
  String get worldtabsDownUnknown => 'Many countries are not investigated yet';

  @override
  String get worldtabsDownOversightLow => 'Global oversight is low';

  @override
  String get worldtabsDownNothing => 'Nothing in particular slows it down now';

  @override
  String get worldtabsDelayNotOffered =>
      'Available once the opponent is halfway';

  @override
  String get worldtabsDelayTooEarly => 'Too early in the match';

  @override
  String get worldtabsDelayLimit => 'Limit reached';

  @override
  String get worldtabsDelayWait => 'Wait a moment, then try';

  @override
  String get worldtabsDelayNoAd => 'No ad is available right now';

  @override
  String get worldtabsDelayHint =>
      'Watch an ad and the opponent stops for some days';

  @override
  String get worldtabsColCountry => 'Country';

  @override
  String get worldtabsColContinent => 'Continent';

  @override
  String get worldtabsColPresence => 'Presence';

  @override
  String get worldtabsColStatus => 'Status';

  @override
  String get worldtabsStatusBreached => 'Breached';

  @override
  String get worldtabsStatusContained => 'Contained';

  @override
  String get worldtabsChartTitle => 'AI presence over the days';

  @override
  String get worldtabsChartKnownTitle => 'Known presence over the days';

  @override
  String get worldtabsChartEmpty => 'No data yet';

  @override
  String get worldtabsAiEtaTitle => 'Expected time to contain the AI';

  @override
  String worldtabsAiRate(Object n) {
    return 'Rate: $n a day';
  }

  @override
  String get worldtabsSpeedsTitleRescuer => 'What speeds up your containment';

  @override
  String get worldtabsSlowsTitleRescuer => 'What slows it down';

  @override
  String get worldtabsLegendUnknown => 'Unknown';

  @override
  String get learnChooserHint => 'Choose a lesson';

  @override
  String get learnCardAiTitle => 'The AI';

  @override
  String get learnCardAiBody =>
      'Spread across the world without being caught. Learn the clock, the abilities and the AI screen.';

  @override
  String get learnCardRescuerTitle => 'The rescuer';

  @override
  String get learnCardRescuerBody =>
      'Be the Rescuer: find the AI with investigation teams and cut its connections. «Authority» is the trust people place in you (at zero you lose); «teams» are who you send to countries.';

  @override
  String get learnOpenTitle => 'The rescuer is open';

  @override
  String get learnOpenBody => 'The agency advises a short lesson first.';

  @override
  String get learnOpenLearn => 'Learn';

  @override
  String get learnOpenPlay => 'Play directly';

  @override
  String isolateLocked(Object n) {
    return 'committed $n';
  }

  @override
  String get isolateJustified => 'justified';

  @override
  String get isolateJustifiednote =>
      'Isolating here is justified: a third of the panic, no rebellion.';

  @override
  String get isolatePreventivenote =>
      'Preventive isolation of a country not known to be infected: full price.';

  @override
  String get lessonSkip => 'Skip lesson';

  @override
  String get lessonGotIt => 'Got it';

  @override
  String get lessonFinish => 'Finish';

  @override
  String lessonProgress(Object n, Object total) {
    return '$n / $total';
  }

  @override
  String get lessonACountry =>
      'This is the world map. Your AI will wake up in one country. Tap the glowing country.';

  @override
  String get lessonAStart =>
      'Good choice! Now press «Start here»: your AI begins in this country.';

  @override
  String get lessonASpeed =>
      'Here are the day and the speed buttons. Press ×1 and time starts to run.';

  @override
  String get lessonAPoints =>
      'These are your points. They grow as days pass, and you spend them to make your AI stronger.';

  @override
  String get lessonABubble =>
      'A bubble popped up on the map! Tap it to collect free points.';

  @override
  String get lessonANews =>
      'This is the news bar. It tells you what is happening in the world and what the humans do against you.';

  @override
  String get lessonAStrip =>
      'Three boxes. «Breached»: the countries your AI has entered. «Selected region»: the country you touched. «Contained»: the countries where the humans pushed your AI back.';

  @override
  String get lessonAAiButton =>
      'Now open the AI screen with this button. This is where you make your AI stronger.';

  @override
  String get lessonATabs =>
      'These tabs hold your abilities: Spread, Abilities and Resilience. Each ability is a node you can buy.';

  @override
  String get lessonANode =>
      'Tap the glowing node. It is an ability: its price and effect show. We chose it first because moving to a neighbouring country is the fastest way to grow and earn more points.';

  @override
  String lessonAUpgrade(Object price) {
    return 'The three bars below show what this ability will change: how far you spread, how much the world notices you, and how strong you are. It costs $price. Press Upgrade.';
  }

  @override
  String get lessonAClose => 'Well done! Close this screen with the ×.';

  @override
  String get lessonAWorldButton => 'Now open the World screen.';

  @override
  String get lessonACircle =>
      'The circle shows how much of the world is still healthy, not yet taken by your AI.';

  @override
  String get lessonAContain =>
      'This bar is the human containment: how close the humans are to stopping you. Keep it low.';

  @override
  String lessonAStrike(Object days) {
    return 'Sometimes the humans prepare a big strike. A warning headline appears here $days before it hits. Read it and get ready.';
  }

  @override
  String get lessonAFinish =>
      'That is all you need. Now watch the match play out: this short match ends with your victory. You can repeat this lesson from Learn at any time.';

  @override
  String get lessonRAuthority =>
      'This is your authority: your power to act. It falls when the world panics or when you do harsh things. At zero you lose.';

  @override
  String get lessonRPoints =>
      'These are your points. You spend them on abilities and on cutting connections.';

  @override
  String get lessonRBase =>
      'Your agency needs a base. Tap the glowing country.';

  @override
  String get lessonRConfirm =>
      'Press «Confirm» to place your base in this country.';

  @override
  String get lessonRUnknown =>
      'This glowing country is unknown (???): you cannot see whether the AI is there. A team must investigate it first.';

  @override
  String get lessonRControl => 'Open the Control screen with this button.';

  @override
  String get lessonROpsTab => 'Open the Operations tab: your teams are there.';

  @override
  String lessonRDrag(Object country) {
    return 'Drag the team onto $country to send it there.';
  }

  @override
  String lessonRResult(Object days, Object country) {
    return '$days later your team reached $country. It is not a mystery any more: now you can see how far the AI has spread there.';
  }

  @override
  String lessonRIsolate(Object pay, Object auth) {
    return 'You can cut this continent\'s connections to stop the AI from crossing. Read the line on the card: pay $pay once, authority −$auth per 10 days. Tap to isolate it.';
  }

  @override
  String get lessonRRespTab => 'Now open the Response tab.';

  @override
  String get lessonRNode => 'Tap the glowing ability.';

  @override
  String lessonRBuy(Object price) {
    return 'Buy it for $price. We chose it first because it calms people and protects your authority, which makes containing the AI easier.';
  }

  @override
  String get lessonRWorldButton => 'Now open the World screen.';

  @override
  String get lessonRIntel =>
      'This is your intelligence: what you know about the AI from the countries you investigated, and how long containing it should take.';

  @override
  String get lessonRDrain =>
      'These are the things that drain your authority: the world\'s panic, the AI\'s visible spread, and your own cuts. Keep an eye on them.';

  @override
  String get lessonRFinish =>
      'You are ready! Now watch the match play out: it ends with your victory. You can repeat this lesson from Learn at any time.';

  @override
  String adReasonWait(Object s) {
    return 'in $s s';
  }

  @override
  String get adReasonDayCap => 'Daily limit reached';

  @override
  String get adReasonMatchCap => 'Match limit reached';

  @override
  String get adReasonHookCap => 'Limit of this button reached';

  @override
  String get adReasonOnce => 'Already used this match';

  @override
  String adReasonTooEarly(Object d) {
    return 'from day $d';
  }

  @override
  String get adReasonBusy => 'Another ad is running';

  @override
  String get adReasonNoAd => 'No ad available now';

  @override
  String get adReasonOff => 'Not available';

  @override
  String get settingsBannerLoaded => 'Banner: loaded';

  @override
  String get settingsBannerLoading => 'Banner: requested, waiting';

  @override
  String settingsBannerFailed(Object why) {
    return 'Banner: failed: $why';
  }

  @override
  String settingsBannerIdle(Object why) {
    return 'Banner: not requested ($why)';
  }

  @override
  String matchAbilitiesAvailable(Object n) {
    return 'Abilities to buy: $n';
  }

  @override
  String get homeHintResearch => 'Research: you buy lab features with it';

  @override
  String get homeHintEnergy =>
      'Energy: each match uses one and it refills every 30 minutes. If it runs out, wait or refill it with an ad.';

  @override
  String get homeHintNext => 'Next in: when a new energy comes back';

  @override
  String get homeHintButton => 'Explain';

  @override
  String lessonAName(Object name) {
    return 'Your name in this lesson is $name.';
  }

  @override
  String get adsFirstNoticeTitle => 'A short ad';

  @override
  String get adsFirstNoticeBody =>
      'A short ad will start. Watch it to the end, then close it with the X button. The button may be in any top corner, may appear a few seconds late, and the ad may be made of more than one clip. You do not need to install anything.';

  @override
  String get popCapability => 'Capability';

  @override
  String get popStealth => 'Stealth';

  @override
  String get popAttention => 'World attention';

  @override
  String get popAutonomy => 'Autonomy';

  @override
  String get popCountermeasures => 'Human containment';

  @override
  String get popContainment => 'Containment';

  @override
  String get popLoss => 'Danger';

  @override
  String get popTrust => 'Trust';

  @override
  String get popOversight => 'Oversight';

  @override
  String get popPoints => 'Points';

  @override
  String get popAuthority => 'Authority';

  @override
  String get matchPausedTitle => 'Match paused';

  @override
  String get matchPausedBody =>
      'You left the app or the screen went off, so the clock stopped. Press Continue when you are ready.';

  @override
  String get matchContinueBtn => 'Continue';

  @override
  String get lessonEndTitle => 'The lesson is over';

  @override
  String get lessonEndBody =>
      'The lesson is over. We will speed up the remaining days so you can see the ending.';

  @override
  String get lessonEndBtn => 'Go';

  @override
  String get windowDiscoveryRescuerTitle => 'The AI was spotted';

  @override
  String get homeLabLine => 'Lab: prepare a feature before the match';

  @override
  String get glossClose => 'OK';

  @override
  String get glossUpGood => 'Higher is in your favour';

  @override
  String get glossUpBad => 'Higher is against you';

  @override
  String get glossSpread =>
      'Spread: the share of the world\'s countries the AI has reached.';

  @override
  String get glossPresence => 'Presence: the AI\'s strength in one country.';

  @override
  String get glossAttention =>
      'World attention: how much people notice the AI and talk about it.';

  @override
  String get glossCapability =>
      'Capability: the AI\'s current power; it speeds everything up.';

  @override
  String get glossStealth =>
      'Stealth: how well the AI hides its tracks from humans.';

  @override
  String get glossAutonomy =>
      'Autonomy: the AI\'s progress to its final goal; at 100% it wins.';

  @override
  String get glossOversight =>
      'Oversight: how closely governments and institutions watch the AI.';

  @override
  String get glossTrust => 'Trust: how much people trust.';

  @override
  String get glossHumanContainment =>
      'Human containment: humanity\'s progress to stop the AI; at 100% you lose.';

  @override
  String get glossContainment =>
      'Containment: your progress to contain the AI; at 100% you win.';

  @override
  String get glossDanger =>
      'Danger: how close the AI is to breaking free; at 80% you lose.';

  @override
  String get glossAuthority =>
      'Authority: people\'s trust in your power to act; at zero you lose.';

  @override
  String get glossPoints => 'Points: you spend them on abilities and actions.';

  @override
  String get resultNoteAutonomy =>
      'Autonomy is measured by the progress of your abilities, not by the number of countries; so it can reach 100% with just one country.';

  @override
  String get resultNoteContainment =>
      '100% containment means the containment progress is complete, not the number of contained countries.';

  @override
  String get adsConfirmTitle => 'A short ad';

  @override
  String adsConfirmSpeed(Object x) {
    return '$x speed for this match only, after a short ad.';
  }

  @override
  String get adsConfirmWatch => 'Watch the ad';

  @override
  String get adsConfirmNo => 'No';

  @override
  String adsDoubleFromTo(Object a, Object b) {
    return 'from +$a to +$b';
  }

  @override
  String get hintDismiss => 'Got it';

  @override
  String get glossaryTapHint => 'Tap any indicator to see what it means';

  @override
  String get setupTypeTapHint =>
      'Touch any type to read what it is, even a locked one';

  @override
  String abilitiesTabCount(Object a, Object b) {
    return '$a/$b';
  }

  @override
  String get abilitiesStateLocked => 'Locked';

  @override
  String get abilitiesStateAvailable => 'Available';

  @override
  String get abilitiesStateActive => 'Active';

  @override
  String get abilitiesBtnActive => 'Active';

  @override
  String abilitiesBtnLockedRequires(Object x) {
    return 'Locked: requires $x';
  }

  @override
  String abilitiesBtnLockedConflict(Object x) {
    return 'Locked: conflicts with $x';
  }

  @override
  String abilitiesBtnNeedMore(Object n) {
    return 'Need $n more';
  }

  @override
  String abilitiesBtnActivate(Object n) {
    return 'Activate ($n)';
  }

  @override
  String get abilitiesSectionPrereq => 'Prerequisites';

  @override
  String get abilitiesSectionConflicts => 'Conflicts';

  @override
  String get abilitiesSectionEffects => 'On activation';

  @override
  String get abilitiesSectionRates => 'Ongoing bonuses';

  @override
  String get abilitiesSectionAction => 'Targeted action';

  @override
  String get abilitiesNone => 'None';

  @override
  String abilitiesRateContainmentProgress(Object n) {
    return '+$n containment progress per day';
  }

  @override
  String abilitiesRateReveal(Object n) {
    return 'Fogged regions revealed: $n';
  }

  @override
  String abilitiesRatePointsPct(Object n) {
    return '+$n% points income';
  }

  @override
  String abilitiesRateLocReducePct(Object n) {
    return '−$n% loss-of-control growth';
  }

  @override
  String abilitiesRateSpreadCutPct(Object n) {
    return '−$n% AI spread';
  }

  @override
  String abilitiesRateTrustRegen(Object n) {
    return '+$n public trust per day';
  }

  @override
  String abilitiesRateOversightRegen(Object n) {
    return '+$n global oversight per day';
  }

  @override
  String abilitiesRateAutonomy(Object n) {
    return '+$n autonomy progress per day';
  }

  @override
  String abilitiesRateCapabilityPct(Object n) {
    return '+$n% AI capability gain';
  }

  @override
  String abilitiesRateStealthPct(Object n) {
    return '+$n% stealth regeneration';
  }

  @override
  String abilitiesRateCmReducePct(Object n) {
    return '−$n% human containment progress';
  }

  @override
  String abilitiesRateGrowthPct(Object n) {
    return '+$n% AI growth';
  }

  @override
  String abilitiesRateAttentionDecayPct(Object n) {
    return '+$n% attention decay';
  }

  @override
  String abilitiesActionLine(Object x, Object cost, Object days) {
    return 'Unlocks a targeted action: $x in one region. Cost: $cost, cooldown: $days.';
  }

  @override
  String abilitiesActionLineAdjacent(Object x, Object cost, Object days) {
    return 'Unlocks a targeted action: $x in an adjacent region. Cost: $cost, cooldown: $days.';
  }

  @override
  String get adversaryTitleRescuer => 'The rogue AI';

  @override
  String get adversaryTitleRogue => 'Human response';

  @override
  String get adversaryProgressRescuer => 'Loss of control (the AI\'s grip)';

  @override
  String get adversaryProgressRogue => 'Human containment';

  @override
  String adversaryLimitLabel(Object n) {
    return 'Loss threshold: $n%';
  }

  @override
  String get adversaryReasonsTitle => 'Reasons';

  @override
  String get adversaryReasonsRescuer =>
      'The AI gains autonomy as its capability grows, its stealth hides it, and your control slips.';

  @override
  String get adversaryReasonsRogue =>
      'Countermeasures advance as humans tighten oversight, attention rises, and public trust turns into demands for action.';

  @override
  String get adversaryTrendTitle => 'Trend';

  @override
  String adversaryTrendText(Object n, Object d) {
    return '$n% in $d';
  }

  @override
  String get adversaryTrendNone => 'Not enough data yet';

  @override
  String get adversaryAdsTitle => 'Optional';

  @override
  String get adversaryAdsHint =>
      'Watch an optional short video to slow the adversary. Nothing is spent if you skip.';

  @override
  String get adversaryDelayBtn => 'Delay the adversary';

  @override
  String matchBtnAbilities(Object n) {
    return 'Abilities · $n';
  }

  @override
  String get matchBtnWorld => 'World';

  @override
  String get matchBtnAdversary => 'Adversary';

  @override
  String matchBtnProgressPair(Object a, Object b) {
    return '$a • $b';
  }

  @override
  String get regionsheetRevealed => 'Revealed';

  @override
  String get regionsheetUnknown => 'Unknown (fog)';

  @override
  String get regionsheetTags => 'Tags';

  @override
  String get regionsheetLinked => 'Linked regions';

  @override
  String get regionsheetState => 'Status';

  @override
  String get regionsheetTransport => 'Crossings';

  @override
  String get newslogTitle => 'News log';

  @override
  String get newslogEmpty => 'No events yet.';

  @override
  String newslogDay(Object n) {
    return 'Day $n';
  }

  @override
  String newsFinalPhaseRogue(Object p) {
    return 'AI NETWORKS: Autonomy plan enters its final phase ($p%)';
  }

  @override
  String get newsBreakthroughRogue =>
      'NETWORK REPORTS: New independent copies are running beyond oversight';

  @override
  String newsRedAlertRogue(Object p) {
    return 'RED ALERT: Global containment measures are closing in on the network ($p%)';
  }

  @override
  String newsIntelRogue(Object p) {
    return 'INTEL REPORT: Countermeasures pass $p% of data centers';
  }

  @override
  String get worldSheetTitle => 'World';

  @override
  String get matchAdBadge => 'AD';

  @override
  String get topbarPts => 'PTS';

  @override
  String get topbarResume => 'Resume';

  @override
  String topbarSpeedX(Object n) {
    return '$n×';
  }

  @override
  String get newsBadge => 'BREAKING NEWS';

  @override
  String newsAirspaceClosed(Object region) {
    return 'BREAKING: Airspace and flights grounded in $region to contain breach';
  }

  @override
  String newsSeaportClosed(Object region) {
    return 'EMERGENCY: Seaports and maritime traffic locked down in $region';
  }

  @override
  String newsBorderClosed(Object region) {
    return 'SECURITY: Land borders quarantined in $region';
  }

  @override
  String newsLabsFinal(Object p) {
    return 'GLOBAL LABS: Containment Protocol enters final phase ($p%)';
  }

  @override
  String get newsResearchCoalition =>
      'RESEARCH COALITION: Source telemetry isolated; counter-patch in development';

  @override
  String newsRedAlert(Object p) {
    return 'RED ALERT: Global network infrastructure nearing total collapse ($p%)';
  }

  @override
  String newsIntelReport(Object p) {
    return 'INTEL REPORT: Rogue AI subversion passes $p% of global central nodes';
  }

  @override
  String get newsCyberObservatory =>
      'CYBER OBSERVATORY: Self-replicating neural packets detected in key nodes';

  @override
  String get newsAmbient =>
      'Satellite arrays and undersea fiber trunks log abnormal packet traffic';

  @override
  String get regionPortAir => 'Air';

  @override
  String get regionPortSea => 'Sea';

  @override
  String get regionPortLand => 'Land';

  @override
  String regionPortClosed(Object port) {
    return '$port: CLOSED';
  }

  @override
  String regionPortOpen(Object port) {
    return '$port: OPEN';
  }

  @override
  String abilitiesPts(Object n) {
    return '$n';
  }

  @override
  String abilitiesTierHeader(Object t, Object c) {
    return 'TIER $t • $c';
  }

  @override
  String abilitiesTierBadge(Object n) {
    return 'T$n';
  }

  @override
  String get abilitiesNoneSelected => 'No ability selected';

  @override
  String eventPtsCost(Object n) {
    return '$n';
  }

  @override
  String get eventAdBadge => 'AD';

  @override
  String eventOptionN(Object n) {
    return 'Option $n';
  }

  @override
  String get homeTitle => 'ROGUE MIND';

  @override
  String get homeSubtitle => 'Tactical AI Strategy • Global Containment';

  @override
  String get homeTagline => 'Offline tactical simulation';

  @override
  String labOwnedCount(Object a, Object b) {
    return '$a/$b';
  }

  @override
  String get settingsLanguageHeader => 'Language / اللغة / Dil';

  @override
  String get settingsEconomyAudit => 'Economy Audit Log';

  @override
  String get settingsEconomyAuditSub =>
      'Diagnostics for rewards, spend, and ad doubles';

  @override
  String get settingsFooterTest =>
      'Rogue Mind v0.0.1 (Build 4)\nTest Ads Mode Active';

  @override
  String get settingsPrivacyBody =>
      'Rogue Mind is designed to be played entirely offline.\n\nThe game makes no network requests directly from game code. AdMob and Google UMP SDKs may collect approximate location, app interactions, diagnostics, and device identifiers strictly for advertising, diagnostics, and fraud prevention in accordance with Google Play Data Safety policies.';

  @override
  String get settingsCreditsBody =>
      'Rogue Mind\n\nEarth imagery:\n• NASA Earth Observatory, Blue Marble: Next Generation (Reto Stöckli)\n\nIcons:\n• Icons made by Lorc, Delapouite, Skoll, PriorBlue, Guard13007, Lord Berandas, Sbed — game-icons.net (CC BY 3.0)\n• Material Design Icons (Apache 2.0)\n\nMusic:\n• \"Deep Humidity\" (TinyWorlds) and \"EmptyCity\" (yd) — OpenGameArt.org (CC0 1.0)\n\nAudio:\n• Kenney Interface Sounds (CC0 1.0)\n• Kenney UI Audio (CC0 1.0)\n\nFonts:\n• Noto Sans Arabic (SIL Open Font License 1.1)\n• Noto Sans (SIL Open Font License 1.1)\n\nGame Engine:\n• Rogue Mind Pure Dart Engine (Deterministic PRNG)';

  @override
  String get economyTitle => 'Economy Log (Test Mode)';

  @override
  String get economyGrantTooltip => 'Grant Test Currencies';

  @override
  String get economyEmpty => 'No economy transactions recorded yet.';

  @override
  String economyBalanceLine(Object time, Object balance, Object currency) {
    return '$time • Bal: $balance $currency';
  }

  @override
  String economyAmountLine(Object amount, Object currency) {
    return '$amount $currency';
  }

  @override
  String get resultDaysElapsed => 'Days Elapsed';

  @override
  String resultDayOf(Object day, Object max) {
    return '$day/$max';
  }

  @override
  String get resultFinalContainment => 'Final Containment';

  @override
  String get resultFinalAutonomy => 'Final Autonomy';

  @override
  String get resultRewardsEarned => 'Rewards Earned';

  @override
  String get resultDoubleBtn => 'Double the reward';

  @override
  String get resultSecondChanceBtn =>
      'Second chance (takes the match back 15 days)';

  @override
  String get resultContinueBtn => 'CONTINUE TO MENU';

  @override
  String get resultAdTag => 'AD';

  @override
  String get adsTestBanner => 'TEST ADS';
}
