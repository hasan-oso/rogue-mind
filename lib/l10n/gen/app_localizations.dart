import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('tr'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Zero Oversight'**
  String get appName;

  /// No description provided for @commonOkBtn.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get commonOkBtn;

  /// No description provided for @commonCancelBtn.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancelBtn;

  /// No description provided for @commonBackBtn.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get commonBackBtn;

  /// No description provided for @commonContinueBtn.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinueBtn;

  /// No description provided for @commonConfirmBtn.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get commonConfirmBtn;

  /// No description provided for @commonCloseBtn.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonCloseBtn;

  /// No description provided for @commonYesBtn.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get commonYesBtn;

  /// No description provided for @commonNoBtn.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get commonNoBtn;

  /// No description provided for @commonLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get commonLocked;

  /// No description provided for @commonFree.
  ///
  /// In en, this message translates to:
  /// **'Free'**
  String get commonFree;

  /// No description provided for @commonOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get commonOwned;

  /// No description provided for @commonDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get commonDay;

  /// No description provided for @commonPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get commonPoints;

  /// No description provided for @commonFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get commonFiles;

  /// No description provided for @commonResearch.
  ///
  /// In en, this message translates to:
  /// **'Researches'**
  String get commonResearch;

  /// No description provided for @commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading…'**
  String get commonLoading;

  /// No description provided for @commonError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get commonError;

  /// No description provided for @homePlayBtn.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get homePlayBtn;

  /// No description provided for @homeDailyBtn.
  ///
  /// In en, this message translates to:
  /// **'Daily Challenge'**
  String get homeDailyBtn;

  /// No description provided for @homeLabBtn.
  ///
  /// In en, this message translates to:
  /// **'The Lab'**
  String get homeLabBtn;

  /// No description provided for @homeSettingsBtn.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettingsBtn;

  /// No description provided for @homeResumeBtn.
  ///
  /// In en, this message translates to:
  /// **'Resume Match'**
  String get homeResumeBtn;

  /// home.streak
  ///
  /// In en, this message translates to:
  /// **'{n}-day streak'**
  String homeStreak(Object n);

  /// No description provided for @roleRescuer.
  ///
  /// In en, this message translates to:
  /// **'Rescuer'**
  String get roleRescuer;

  /// No description provided for @roleRogueAi.
  ///
  /// In en, this message translates to:
  /// **'Rogue AI'**
  String get roleRogueAi;

  /// No description provided for @scenarioTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a Scenario'**
  String get scenarioTitle;

  /// scenario.tier
  ///
  /// In en, this message translates to:
  /// **'Tier {n}'**
  String scenarioTier(Object n);

  /// scenario.unlock.btn
  ///
  /// In en, this message translates to:
  /// **'Unlock for {n} files'**
  String scenarioUnlockBtn(Object n);

  /// scenario.unlock.confirm
  ///
  /// In en, this message translates to:
  /// **'Spend {n} files to unlock this scenario?'**
  String scenarioUnlockConfirm(Object n);

  /// No description provided for @scenarioUnlockNotenough.
  ///
  /// In en, this message translates to:
  /// **'Not enough files. Earn them by finishing matches.'**
  String get scenarioUnlockNotenough;

  /// No description provided for @scenarioDifficultyNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get scenarioDifficultyNormal;

  /// No description provided for @scenarioDifficultyHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get scenarioDifficultyHard;

  /// No description provided for @scenarioDifficultyExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get scenarioDifficultyExpert;

  /// No description provided for @scenarioDifficultyLockedhint.
  ///
  /// In en, this message translates to:
  /// **'Win the previous level to unlock'**
  String get scenarioDifficultyLockedhint;

  /// No description provided for @prematchTitle.
  ///
  /// In en, this message translates to:
  /// **'Mission Briefing'**
  String get prematchTitle;

  /// No description provided for @prematchModifiers.
  ///
  /// In en, this message translates to:
  /// **'Special Conditions'**
  String get prematchModifiers;

  /// prematch.adaptive
  ///
  /// In en, this message translates to:
  /// **'Opponent adapts +{n}%'**
  String prematchAdaptive(Object n);

  /// No description provided for @prematchStartBtn.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get prematchStartBtn;

  /// No description provided for @matchPauseBtn.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get matchPauseBtn;

  /// No description provided for @matchSpeed1Btn.
  ///
  /// In en, this message translates to:
  /// **'×1'**
  String get matchSpeed1Btn;

  /// No description provided for @matchSpeed2Btn.
  ///
  /// In en, this message translates to:
  /// **'×2'**
  String get matchSpeed2Btn;

  /// No description provided for @matchSpeed4Btn.
  ///
  /// In en, this message translates to:
  /// **'×4'**
  String get matchSpeed4Btn;

  /// No description provided for @matchAbilitiesBtn.
  ///
  /// In en, this message translates to:
  /// **'Abilities'**
  String get matchAbilitiesBtn;

  /// No description provided for @matchMenuBtn.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get matchMenuBtn;

  /// No description provided for @matchQuitConfirm.
  ///
  /// In en, this message translates to:
  /// **'Quitting now forfeits the match reward. Quit?'**
  String get matchQuitConfirm;

  /// match.dayOf
  ///
  /// In en, this message translates to:
  /// **'Day {d} of {t}'**
  String matchDayof(Object d, Object t);

  /// No description provided for @matchWarningLoss.
  ///
  /// In en, this message translates to:
  /// **'Warning: close to the loss limit'**
  String get matchWarningLoss;

  /// No description provided for @statLossOfControl.
  ///
  /// In en, this message translates to:
  /// **'Loss of Control'**
  String get statLossOfControl;

  /// No description provided for @statPublicTrust.
  ///
  /// In en, this message translates to:
  /// **'Public Trust'**
  String get statPublicTrust;

  /// No description provided for @statOversightGlobal.
  ///
  /// In en, this message translates to:
  /// **'Oversight'**
  String get statOversightGlobal;

  /// No description provided for @statAiCapability.
  ///
  /// In en, this message translates to:
  /// **'Capability'**
  String get statAiCapability;

  /// No description provided for @statAiStealth.
  ///
  /// In en, this message translates to:
  /// **'Stealth'**
  String get statAiStealth;

  /// No description provided for @statAttention.
  ///
  /// In en, this message translates to:
  /// **'Attention'**
  String get statAttention;

  /// No description provided for @statContainmentProgress.
  ///
  /// In en, this message translates to:
  /// **'Containment'**
  String get statContainmentProgress;

  /// No description provided for @statAutonomyProgress.
  ///
  /// In en, this message translates to:
  /// **'Autonomy'**
  String get statAutonomyProgress;

  /// No description provided for @statCountermeasureProgress.
  ///
  /// In en, this message translates to:
  /// **'Countermeasures'**
  String get statCountermeasureProgress;

  /// No description provided for @regionAiPresence.
  ///
  /// In en, this message translates to:
  /// **'AI Presence'**
  String get regionAiPresence;

  /// No description provided for @regionOversight.
  ///
  /// In en, this message translates to:
  /// **'Oversight'**
  String get regionOversight;

  /// No description provided for @regionTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get regionTrust;

  /// No description provided for @regionCompute.
  ///
  /// In en, this message translates to:
  /// **'Compute'**
  String get regionCompute;

  /// No description provided for @regionConnectivity.
  ///
  /// In en, this message translates to:
  /// **'Connectivity'**
  String get regionConnectivity;

  /// No description provided for @regionFogged.
  ///
  /// In en, this message translates to:
  /// **'Estimated data'**
  String get regionFogged;

  /// No description provided for @regionRangeLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get regionRangeLow;

  /// No description provided for @regionRangeMid.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get regionRangeMid;

  /// No description provided for @regionRangeHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get regionRangeHigh;

  /// region.action.respond.btn
  ///
  /// In en, this message translates to:
  /// **'Respond ({n})'**
  String regionActionRespondBtn(Object n);

  /// region.action.spread.btn
  ///
  /// In en, this message translates to:
  /// **'Spread ({n})'**
  String regionActionSpreadBtn(Object n);

  /// region.action.cooldown
  ///
  /// In en, this message translates to:
  /// **'Ready in {n} days'**
  String regionActionCooldown(Object n);

  /// No description provided for @regionActionNotadjacent.
  ///
  /// In en, this message translates to:
  /// **'Needs presence in a neighbouring region'**
  String get regionActionNotadjacent;

  /// No description provided for @tagComputeHub.
  ///
  /// In en, this message translates to:
  /// **'Compute Hub'**
  String get tagComputeHub;

  /// No description provided for @tagResearchCluster.
  ///
  /// In en, this message translates to:
  /// **'Research Cluster'**
  String get tagResearchCluster;

  /// No description provided for @tagIndustrialBelt.
  ///
  /// In en, this message translates to:
  /// **'Industrial Belt'**
  String get tagIndustrialBelt;

  /// No description provided for @tagEmergingMarket.
  ///
  /// In en, this message translates to:
  /// **'Emerging Market'**
  String get tagEmergingMarket;

  /// No description provided for @tagIslandNetwork.
  ///
  /// In en, this message translates to:
  /// **'Island Network'**
  String get tagIslandNetwork;

  /// No description provided for @tagRemoteArea.
  ///
  /// In en, this message translates to:
  /// **'Remote Area'**
  String get tagRemoteArea;

  /// No description provided for @tagFinancialCenter.
  ///
  /// In en, this message translates to:
  /// **'Financial Centre'**
  String get tagFinancialCenter;

  /// No description provided for @tagDenseMegacity.
  ///
  /// In en, this message translates to:
  /// **'Megacity'**
  String get tagDenseMegacity;

  /// No description provided for @tagEnergyRich.
  ///
  /// In en, this message translates to:
  /// **'Energy Rich'**
  String get tagEnergyRich;

  /// No description provided for @tagLowConnectivity.
  ///
  /// In en, this message translates to:
  /// **'Low Connectivity'**
  String get tagLowConnectivity;

  /// No description provided for @eventKindNews.
  ///
  /// In en, this message translates to:
  /// **'News'**
  String get eventKindNews;

  /// No description provided for @eventKindCrisis.
  ///
  /// In en, this message translates to:
  /// **'Crisis'**
  String get eventKindCrisis;

  /// No description provided for @eventKindOpportunity.
  ///
  /// In en, this message translates to:
  /// **'Opportunity'**
  String get eventKindOpportunity;

  /// No description provided for @eventKindDecision.
  ///
  /// In en, this message translates to:
  /// **'Decision'**
  String get eventKindDecision;

  /// event.cost
  ///
  /// In en, this message translates to:
  /// **'Cost: {n} points'**
  String eventCost(Object n);

  /// No description provided for @eventNotenoughpoints.
  ///
  /// In en, this message translates to:
  /// **'Not enough points'**
  String get eventNotenoughpoints;

  /// No description provided for @eventMilestone.
  ///
  /// In en, this message translates to:
  /// **'Milestone'**
  String get eventMilestone;

  /// event.upcoming
  ///
  /// In en, this message translates to:
  /// **'Crisis in {n} days'**
  String eventUpcoming(Object n);

  /// No description provided for @abilityTitle.
  ///
  /// In en, this message translates to:
  /// **'Ability Tree'**
  String get abilityTitle;

  /// ability.buy.btn
  ///
  /// In en, this message translates to:
  /// **'Buy ({n})'**
  String abilityBuyBtn(Object n);

  /// ability.requires
  ///
  /// In en, this message translates to:
  /// **'Requires: {x}'**
  String abilityRequires(Object x);

  /// ability.conflicts
  ///
  /// In en, this message translates to:
  /// **'Conflicts with: {x}'**
  String abilityConflicts(Object x);

  /// No description provided for @abilityConflictlocked.
  ///
  /// In en, this message translates to:
  /// **'Locked by a conflict'**
  String get abilityConflictlocked;

  /// No description provided for @catResearch.
  ///
  /// In en, this message translates to:
  /// **'Research'**
  String get catResearch;

  /// No description provided for @catGovernance.
  ///
  /// In en, this message translates to:
  /// **'Governance'**
  String get catGovernance;

  /// No description provided for @catInfrastructure.
  ///
  /// In en, this message translates to:
  /// **'Infrastructure'**
  String get catInfrastructure;

  /// No description provided for @catSociety.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get catSociety;

  /// No description provided for @catResponse.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get catResponse;

  /// No description provided for @catReplication.
  ///
  /// In en, this message translates to:
  /// **'Replication'**
  String get catReplication;

  /// No description provided for @catStealth.
  ///
  /// In en, this message translates to:
  /// **'Stealth'**
  String get catStealth;

  /// No description provided for @catCapability.
  ///
  /// In en, this message translates to:
  /// **'Capability'**
  String get catCapability;

  /// No description provided for @catInfluence.
  ///
  /// In en, this message translates to:
  /// **'Influence'**
  String get catInfluence;

  /// No description provided for @catResilience.
  ///
  /// In en, this message translates to:
  /// **'Resilience'**
  String get catResilience;

  /// bubble.points
  ///
  /// In en, this message translates to:
  /// **'+{n} points'**
  String bubblePoints(Object n);

  /// No description provided for @bubbleAlert.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get bubbleAlert;

  /// No description provided for @resultWin.
  ///
  /// In en, this message translates to:
  /// **'Victory'**
  String get resultWin;

  /// No description provided for @resultNarrowwin.
  ///
  /// In en, this message translates to:
  /// **'Narrow Victory'**
  String get resultNarrowwin;

  /// No description provided for @resultLose.
  ///
  /// In en, this message translates to:
  /// **'Defeat'**
  String get resultLose;

  /// No description provided for @resultNarrowlose.
  ///
  /// In en, this message translates to:
  /// **'Narrow Defeat'**
  String get resultNarrowlose;

  /// result.days
  ///
  /// In en, this message translates to:
  /// **'Days: {n}'**
  String resultDays(Object n);

  /// result.peak
  ///
  /// In en, this message translates to:
  /// **'Peak: {n}'**
  String resultPeak(Object n);

  /// No description provided for @resultReward.
  ///
  /// In en, this message translates to:
  /// **'Reward'**
  String get resultReward;

  /// No description provided for @resultDoubled.
  ///
  /// In en, this message translates to:
  /// **'Doubled!'**
  String get resultDoubled;

  /// No description provided for @resultAgainBtn.
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get resultAgainBtn;

  /// No description provided for @resultShareBtn.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get resultShareBtn;

  /// No description provided for @resultHomeBtn.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get resultHomeBtn;

  /// No description provided for @resultHardunlocked.
  ///
  /// In en, this message translates to:
  /// **'Hard level unlocked!'**
  String get resultHardunlocked;

  /// No description provided for @resultExpertunlocked.
  ///
  /// In en, this message translates to:
  /// **'Expert level unlocked!'**
  String get resultExpertunlocked;

  /// No description provided for @adOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional reward'**
  String get adOptional;

  /// No description provided for @adWatchBtn.
  ///
  /// In en, this message translates to:
  /// **'Watch & earn'**
  String get adWatchBtn;

  /// No description provided for @adNothanksBtn.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get adNothanksBtn;

  /// No description provided for @adUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Not available right now'**
  String get adUnavailable;

  /// ad.cooldown
  ///
  /// In en, this message translates to:
  /// **'Available in {n}s'**
  String adCooldown(Object n);

  /// No description provided for @adLimitreached.
  ///
  /// In en, this message translates to:
  /// **'Limit reached for this match'**
  String get adLimitreached;

  /// No description provided for @adDailylimit.
  ///
  /// In en, this message translates to:
  /// **'Daily limit reached'**
  String get adDailylimit;

  /// No description provided for @adFailed.
  ///
  /// In en, this message translates to:
  /// **'The video didn\'t finish. Nothing was spent.'**
  String get adFailed;

  /// No description provided for @adHookResearchBoost.
  ///
  /// In en, this message translates to:
  /// **'Point Boost'**
  String get adHookResearchBoost;

  /// No description provided for @adHookDelayOpponent.
  ///
  /// In en, this message translates to:
  /// **'Delay Opponent'**
  String get adHookDelayOpponent;

  /// No description provided for @adHookIntelReport.
  ///
  /// In en, this message translates to:
  /// **'Intel Report'**
  String get adHookIntelReport;

  /// No description provided for @adHookQuickResponse.
  ///
  /// In en, this message translates to:
  /// **'Quick Response'**
  String get adHookQuickResponse;

  /// No description provided for @adHookEventReroll.
  ///
  /// In en, this message translates to:
  /// **'Reroll Event'**
  String get adHookEventReroll;

  /// No description provided for @adAdvisor.
  ///
  /// In en, this message translates to:
  /// **'Temporary Advisor'**
  String get adAdvisor;

  /// No description provided for @adAdvisorDesc.
  ///
  /// In en, this message translates to:
  /// **'+30% points for 3 minutes'**
  String get adAdvisorDesc;

  /// No description provided for @adDoubleReward.
  ///
  /// In en, this message translates to:
  /// **'Double Reward'**
  String get adDoubleReward;

  /// No description provided for @adSecondChance.
  ///
  /// In en, this message translates to:
  /// **'Second Chance'**
  String get adSecondChance;

  /// No description provided for @adSecondChanceDesc.
  ///
  /// In en, this message translates to:
  /// **'Return to the match from the brink (once)'**
  String get adSecondChanceDesc;

  /// No description provided for @adRewardedinterstitialIntro.
  ///
  /// In en, this message translates to:
  /// **'A short video for +1 research?'**
  String get adRewardedinterstitialIntro;

  /// No description provided for @labTitle.
  ///
  /// In en, this message translates to:
  /// **'The Lab'**
  String get labTitle;

  /// No description provided for @labSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Permanent features for every match'**
  String get labSubtitle;

  /// lab.cost
  ///
  /// In en, this message translates to:
  /// **'{n} research'**
  String labCost(Object n);

  /// lab.adsProgress
  ///
  /// In en, this message translates to:
  /// **'Ads {a}/{b}'**
  String labAdsprogress(Object a, Object b);

  /// No description provided for @labWatchBtn.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get labWatchBtn;

  /// No description provided for @labUnlockBtn.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get labUnlockBtn;

  /// lab.needResearch
  ///
  /// In en, this message translates to:
  /// **'Needs {n} research first'**
  String labNeedresearch(Object n);

  /// No description provided for @labDiscounthint.
  ///
  /// In en, this message translates to:
  /// **'You doubled your last match: one video is enough'**
  String get labDiscounthint;

  /// No description provided for @labProgressexpired.
  ///
  /// In en, this message translates to:
  /// **'Progress expired'**
  String get labProgressexpired;

  /// lab.powerTotal
  ///
  /// In en, this message translates to:
  /// **'Total ease: {n}%'**
  String labPowertotal(Object n);

  /// No description provided for @dailyTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily Challenge'**
  String get dailyTitle;

  /// No description provided for @dailyModifier.
  ///
  /// In en, this message translates to:
  /// **'Today\'s twist'**
  String get dailyModifier;

  /// No description provided for @dailyBest.
  ///
  /// In en, this message translates to:
  /// **'Best result'**
  String get dailyBest;

  /// No description provided for @dailyDone.
  ///
  /// In en, this message translates to:
  /// **'Today\'s challenge done'**
  String get dailyDone;

  /// daily.streakBonus
  ///
  /// In en, this message translates to:
  /// **'Streak bonus +{n}'**
  String dailyStreakbonus(Object n);

  /// No description provided for @dailyStartBtn.
  ///
  /// In en, this message translates to:
  /// **'Start Challenge'**
  String get dailyStartBtn;

  /// share.caption
  ///
  /// In en, this message translates to:
  /// **'{role} — {result} on day {d}'**
  String shareCaption(Object role, Object result, Object d);

  /// No description provided for @shareCta.
  ///
  /// In en, this message translates to:
  /// **'Can you stop the AI?'**
  String get shareCta;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsSound.
  ///
  /// In en, this message translates to:
  /// **'Sound effects'**
  String get settingsSound;

  /// No description provided for @settingsMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get settingsMusic;

  /// No description provided for @settingsVibration.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsVibration;

  /// No description provided for @settingsPrivacyoptionsBtn.
  ///
  /// In en, this message translates to:
  /// **'Privacy Options'**
  String get settingsPrivacyoptionsBtn;

  /// No description provided for @settingsPrivacypolicyBtn.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacypolicyBtn;

  /// No description provided for @settingsCreditsBtn.
  ///
  /// In en, this message translates to:
  /// **'Credits & Licences'**
  String get settingsCreditsBtn;

  /// settings.version
  ///
  /// In en, this message translates to:
  /// **'Version {v}'**
  String settingsVersion(Object v);

  /// No description provided for @settingsEconomylogBtn.
  ///
  /// In en, this message translates to:
  /// **'Economy Log'**
  String get settingsEconomylogBtn;

  /// No description provided for @settingsResetprogressBtn.
  ///
  /// In en, this message translates to:
  /// **'Reset Progress'**
  String get settingsResetprogressBtn;

  /// No description provided for @settingsResetconfirm.
  ///
  /// In en, this message translates to:
  /// **'All progress will be erased permanently. Are you sure?'**
  String get settingsResetconfirm;

  /// No description provided for @tutorialSkipBtn.
  ///
  /// In en, this message translates to:
  /// **'Skip Tutorial'**
  String get tutorialSkipBtn;

  /// No description provided for @tutorialNextBtn.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get tutorialNextBtn;

  /// No description provided for @creditsFonts.
  ///
  /// In en, this message translates to:
  /// **'Fonts'**
  String get creditsFonts;

  /// No description provided for @creditsSounds.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get creditsSounds;

  /// No description provided for @creditsIcons.
  ///
  /// In en, this message translates to:
  /// **'Icons'**
  String get creditsIcons;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get consentTitle;

  /// No description provided for @consentIntro.
  ///
  /// In en, this message translates to:
  /// **'This game is free and shows optional ads. You can change your choices in Settings.'**
  String get consentIntro;

  /// No description provided for @eventDecisionsHeader.
  ///
  /// In en, this message translates to:
  /// **'Decisions'**
  String get eventDecisionsHeader;

  /// No description provided for @eventEffectsNone.
  ///
  /// In en, this message translates to:
  /// **'No immediate effect'**
  String get eventEffectsNone;

  /// effect.regional
  ///
  /// In en, this message translates to:
  /// **'{label} (regions)'**
  String effectRegional(Object label);

  /// effect.days
  ///
  /// In en, this message translates to:
  /// **'{n}d'**
  String effectDays(Object n);

  /// No description provided for @settingsInfoEventsTitle.
  ///
  /// In en, this message translates to:
  /// **'News pop-ups'**
  String get settingsInfoEventsTitle;

  /// No description provided for @settingsInfoEventsSub.
  ///
  /// In en, this message translates to:
  /// **'When off, news appears in the ticker only'**
  String get settingsInfoEventsSub;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
