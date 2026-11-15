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
  /// **'Rogue Mind'**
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
  /// **'{n} streak'**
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
  /// **'Trust'**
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
  /// **'World attention'**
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
  /// **'Human containment'**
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
  /// **'Ready in {n}'**
  String regionActionCooldown(Object n);

  /// No description provided for @regionActionNotadjacent.
  ///
  /// In en, this message translates to:
  /// **'Needs presence in a neighbouring region'**
  String get regionActionNotadjacent;

  /// No description provided for @tagComputeHub.
  ///
  /// In en, this message translates to:
  /// **'Data Center'**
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
  /// **'Cost: {n}'**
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
  /// **'Crisis in {n}'**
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
  /// **'+{n}'**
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
  /// **'Delay the opponent 7 days'**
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
  /// **'Double the reward'**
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
  /// **'{n}'**
  String effectDays(Object n);

  /// No description provided for @regionStatusCalm.
  ///
  /// In en, this message translates to:
  /// **'Calm'**
  String get regionStatusCalm;

  /// No description provided for @regionStatusAlert.
  ///
  /// In en, this message translates to:
  /// **'On alert'**
  String get regionStatusAlert;

  /// No description provided for @regionStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get regionStatusClosed;

  /// No description provided for @regionStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get regionStatusTitle;

  /// No description provided for @regionActionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Actions here'**
  String get regionActionsTitle;

  /// No description provided for @regionActionsNone.
  ///
  /// In en, this message translates to:
  /// **'No fitting action for this region now.'**
  String get regionActionsNone;

  /// No description provided for @regionEconomy.
  ///
  /// In en, this message translates to:
  /// **'Economy'**
  String get regionEconomy;

  /// action.cost
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String actionCost(Object n);

  /// action.wait
  ///
  /// In en, this message translates to:
  /// **'wait {n}'**
  String actionWait(Object n);

  /// No description provided for @actionHarsh.
  ///
  /// In en, this message translates to:
  /// **'Harsh'**
  String get actionHarsh;

  /// No description provided for @actionBlockPoints.
  ///
  /// In en, this message translates to:
  /// **'Not enough points'**
  String get actionBlockPoints;

  /// No description provided for @actionBlockTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust too low for a harsh action'**
  String get actionBlockTrust;

  /// No description provided for @actionBlockRequires.
  ///
  /// In en, this message translates to:
  /// **'Conditions not met'**
  String get actionBlockRequires;

  /// No description provided for @actionBlockOnce.
  ///
  /// In en, this message translates to:
  /// **'Already used this match'**
  String get actionBlockOnce;

  /// No description provided for @adversaryStrategicTitle.
  ///
  /// In en, this message translates to:
  /// **'Strategic actions'**
  String get adversaryStrategicTitle;

  /// No description provided for @adversaryStrategicNone.
  ///
  /// In en, this message translates to:
  /// **'No strategic actions.'**
  String get adversaryStrategicNone;

  /// No description provided for @newslogKindAction.
  ///
  /// In en, this message translates to:
  /// **'Your move'**
  String get newslogKindAction;

  /// No description provided for @newslogKindOpponent.
  ///
  /// In en, this message translates to:
  /// **'Adversary'**
  String get newslogKindOpponent;

  /// No description provided for @newslogKindBreach.
  ///
  /// In en, this message translates to:
  /// **'Breach'**
  String get newslogKindBreach;

  /// No description provided for @topbarUndetected.
  ///
  /// In en, this message translates to:
  /// **'Not detected yet: world attention'**
  String get topbarUndetected;

  /// No description provided for @startChooseTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your starting region'**
  String get startChooseTitle;

  /// No description provided for @startChooseHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a region to be your first base: it is revealed and gains oversight and trust.'**
  String get startChooseHint;

  /// start.choose.confirm
  ///
  /// In en, this message translates to:
  /// **'Confirm: {name}'**
  String startChooseConfirm(Object name);

  /// No description provided for @newslogKindStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get newslogKindStart;

  /// No description provided for @loadingTitle.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loadingTitle;

  /// No description provided for @loadingTipLabel.
  ///
  /// In en, this message translates to:
  /// **'Tip'**
  String get loadingTipLabel;

  /// No description provided for @loadingTip1.
  ///
  /// In en, this message translates to:
  /// **'Tap a country to see its status and what you can do there.'**
  String get loadingTip1;

  /// No description provided for @loadingTip2.
  ///
  /// In en, this message translates to:
  /// **'Collect the golden bubbles before they fade; they are your points.'**
  String get loadingTip2;

  /// No description provided for @loadingTip3.
  ///
  /// In en, this message translates to:
  /// **'Bubbles only appear in breached countries.'**
  String get loadingTip3;

  /// No description provided for @loadingTip4.
  ///
  /// In en, this message translates to:
  /// **'Fibre spreads fast over land, undersea cables jump oceans, satellites reach everywhere but slowly.'**
  String get loadingTip4;

  /// No description provided for @loadingTip5.
  ///
  /// In en, this message translates to:
  /// **'Cutting a cable isolates a region, but it costs its economy.'**
  String get loadingTip5;

  /// No description provided for @loadingTip6.
  ///
  /// In en, this message translates to:
  /// **'A quiet world is not always a safe one; watch the attention bar.'**
  String get loadingTip6;

  /// No description provided for @loadingTip7.
  ///
  /// In en, this message translates to:
  /// **'Pinch the map to zoom in and see the full country names.'**
  String get loadingTip7;

  /// No description provided for @loadingTip8.
  ///
  /// In en, this message translates to:
  /// **'Every AI type has one special rule; read it before you start.'**
  String get loadingTip8;

  /// No description provided for @loadingTip9.
  ///
  /// In en, this message translates to:
  /// **'Spend research points in the lab between matches to unlock stronger options.'**
  String get loadingTip9;

  /// No description provided for @loadingTip10.
  ///
  /// In en, this message translates to:
  /// **'Watching an ad is always optional, and the reward comes only after a full view.'**
  String get loadingTip10;

  /// No description provided for @loadingTip11.
  ///
  /// In en, this message translates to:
  /// **'If 240 days pass without a decision the world held, and the rescuer wins.'**
  String get loadingTip11;

  /// No description provided for @loadingTip12.
  ///
  /// In en, this message translates to:
  /// **'Pause to think; days only pass when you let them.'**
  String get loadingTip12;

  /// No description provided for @menuPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get menuPlay;

  /// No description provided for @menuLearn.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get menuLearn;

  /// No description provided for @menuScenarios.
  ///
  /// In en, this message translates to:
  /// **'Scenarios'**
  String get menuScenarios;

  /// No description provided for @menuLab.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get menuLab;

  /// No description provided for @menuProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get menuProgress;

  /// No description provided for @menuSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get menuSettings;

  /// No description provided for @menuContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue match'**
  String get menuContinue;

  /// No description provided for @setupTitle.
  ///
  /// In en, this message translates to:
  /// **'New match'**
  String get setupTitle;

  /// No description provided for @setupStepRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get setupStepRole;

  /// No description provided for @setupStepType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get setupStepType;

  /// No description provided for @setupStepDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get setupStepDifficulty;

  /// No description provided for @setupStepName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get setupStepName;

  /// No description provided for @setupStepLab.
  ///
  /// In en, this message translates to:
  /// **'Lab'**
  String get setupStepLab;

  /// No description provided for @setupBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get setupBack;

  /// No description provided for @setupNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get setupNext;

  /// No description provided for @setupStart.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get setupStart;

  /// No description provided for @setupRoleRogue.
  ///
  /// In en, this message translates to:
  /// **'The Rogue AI'**
  String get setupRoleRogue;

  /// No description provided for @setupRoleRogueDesc.
  ///
  /// In en, this message translates to:
  /// **'Spread to every country, then win your autonomy.'**
  String get setupRoleRogueDesc;

  /// No description provided for @setupRoleRescuer.
  ///
  /// In en, this message translates to:
  /// **'The Rescuer'**
  String get setupRoleRescuer;

  /// No description provided for @setupRoleRescuerDesc.
  ///
  /// In en, this message translates to:
  /// **'Find the unknown AI and contain it.'**
  String get setupRoleRescuerDesc;

  /// No description provided for @setupLockedRole.
  ///
  /// In en, this message translates to:
  /// **'Unlocks with a first win or 3 ads'**
  String get setupLockedRole;

  /// No description provided for @setupLockedType.
  ///
  /// In en, this message translates to:
  /// **'Unlocks by beating the previous type on Normal, or 3 ads'**
  String get setupLockedType;

  /// No description provided for @setupUnlockAds.
  ///
  /// In en, this message translates to:
  /// **'Unlock with 3 ads'**
  String get setupUnlockAds;

  /// No description provided for @setupDiffNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get setupDiffNormal;

  /// No description provided for @setupDiffNormalDesc.
  ///
  /// In en, this message translates to:
  /// **'To learn and win. The opponent moves calmly.'**
  String get setupDiffNormalDesc;

  /// No description provided for @setupDiffHard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get setupDiffHard;

  /// No description provided for @setupDiffHardDesc.
  ///
  /// In en, this message translates to:
  /// **'A slightly faster opponent and everything costs 3% more.'**
  String get setupDiffHardDesc;

  /// No description provided for @setupDiffExpert.
  ///
  /// In en, this message translates to:
  /// **'Expert'**
  String get setupDiffExpert;

  /// No description provided for @setupDiffExpertDesc.
  ///
  /// In en, this message translates to:
  /// **'A faster opponent and 6% dearer. No room for error.'**
  String get setupDiffExpertDesc;

  /// No description provided for @setupNameLabel.
  ///
  /// In en, this message translates to:
  /// **'AI name'**
  String get setupNameLabel;

  /// No description provided for @setupNameHint.
  ///
  /// In en, this message translates to:
  /// **'Up to 16 characters'**
  String get setupNameHint;

  /// No description provided for @setupNameRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get setupNameRandom;

  /// No description provided for @setupAgencyName.
  ///
  /// In en, this message translates to:
  /// **'The Agency'**
  String get setupAgencyName;

  /// No description provided for @setupAgencyNote.
  ///
  /// In en, this message translates to:
  /// **'The rescuer is the oversight agency; its name is fixed.'**
  String get setupAgencyNote;

  /// No description provided for @setupLabHint.
  ///
  /// In en, this message translates to:
  /// **'Pick one option per slot (optional):\nStart: points or countries you gain at the start.\nPoints: more income or cheaper abilities.\nSafety: protection if things go wrong.\nSpeed: a slower opponent or faster progress.\nInfo: early warning and a wider view.'**
  String get setupLabHint;

  /// setup.lab_cost
  ///
  /// In en, this message translates to:
  /// **'{n} research'**
  String setupLabCost(Object n);

  /// No description provided for @setupLabBorrow.
  ///
  /// In en, this message translates to:
  /// **'Try a locked feature for one match (ad)'**
  String get setupLabBorrow;

  /// setup.lab_picked
  ///
  /// In en, this message translates to:
  /// **'{n} of 5'**
  String setupLabPicked(Object n);

  /// No description provided for @setupWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome'**
  String get setupWelcomeTitle;

  /// setup.welcome_rogue
  ///
  /// In en, this message translates to:
  /// **'You are {name}, an AI of the {type} type. Pick a country to begin in, then spread before the world notices.'**
  String setupWelcomeRogue(Object name, Object type);

  /// setup.welcome_rescuer
  ///
  /// In en, this message translates to:
  /// **'You are {name}. An AI of unknown type is seeping into the world. Pick a base to begin from, then investigate.'**
  String setupWelcomeRescuer(Object name);

  /// No description provided for @setupOk.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get setupOk;

  /// No description provided for @setupPickCountry.
  ///
  /// In en, this message translates to:
  /// **'Pick the start country'**
  String get setupPickCountry;

  /// No description provided for @setupPickCountryHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a country on the map'**
  String get setupPickCountryHint;

  /// No description provided for @setupStartHere.
  ///
  /// In en, this message translates to:
  /// **'Start here'**
  String get setupStartHere;

  /// setup.edge_line
  ///
  /// In en, this message translates to:
  /// **'{pro}, but {con}'**
  String setupEdgeLine(Object pro, Object con);

  /// No description provided for @setupEdgeNeutral.
  ///
  /// In en, this message translates to:
  /// **'A balanced country with no clear edge or flaw'**
  String get setupEdgeNeutral;

  /// No description provided for @setupProInfra.
  ///
  /// In en, this message translates to:
  /// **'strong infrastructure'**
  String get setupProInfra;

  /// No description provided for @setupProQuiet.
  ///
  /// In en, this message translates to:
  /// **'light oversight'**
  String get setupProQuiet;

  /// No description provided for @setupProTrust.
  ///
  /// In en, this message translates to:
  /// **'high trust'**
  String get setupProTrust;

  /// No description provided for @setupProNet.
  ///
  /// In en, this message translates to:
  /// **'excellent connectivity'**
  String get setupProNet;

  /// No description provided for @setupConOversight.
  ///
  /// In en, this message translates to:
  /// **'oversight is high'**
  String get setupConOversight;

  /// No description provided for @setupConWeakNet.
  ///
  /// In en, this message translates to:
  /// **'connectivity is weak'**
  String get setupConWeakNet;

  /// No description provided for @setupConDistrust.
  ///
  /// In en, this message translates to:
  /// **'trust is low'**
  String get setupConDistrust;

  /// No description provided for @setupConThin.
  ///
  /// In en, this message translates to:
  /// **'compute is thin'**
  String get setupConThin;

  /// No description provided for @matchBarBreached.
  ///
  /// In en, this message translates to:
  /// **'Breached'**
  String get matchBarBreached;

  /// No description provided for @matchBarContained.
  ///
  /// In en, this message translates to:
  /// **'Contained'**
  String get matchBarContained;

  /// No description provided for @matchBarSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected region'**
  String get matchBarSelected;

  /// No description provided for @matchBarSelectedNone.
  ///
  /// In en, this message translates to:
  /// **'Tap a country'**
  String get matchBarSelectedNone;

  /// match.bar_presence
  ///
  /// In en, this message translates to:
  /// **'Your presence {p}%'**
  String matchBarPresence(Object p);

  /// No description provided for @matchBtnAi.
  ///
  /// In en, this message translates to:
  /// **'The AI'**
  String get matchBtnAi;

  /// match.of42
  ///
  /// In en, this message translates to:
  /// **'of {n}'**
  String matchOf42(Object n);

  /// No description provided for @aiTitle.
  ///
  /// In en, this message translates to:
  /// **'The AI'**
  String get aiTitle;

  /// No description provided for @aiTabInfo.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get aiTabInfo;

  /// No description provided for @aiTabSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread'**
  String get aiTabSpread;

  /// No description provided for @aiTabAbilities.
  ///
  /// In en, this message translates to:
  /// **'Abilities'**
  String get aiTabAbilities;

  /// No description provided for @aiTabResist.
  ///
  /// In en, this message translates to:
  /// **'Resilience'**
  String get aiTabResist;

  /// No description provided for @aiClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get aiClose;

  /// No description provided for @aiTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get aiTypeLabel;

  /// No description provided for @aiRuleLabel.
  ///
  /// In en, this message translates to:
  /// **'Its special rule'**
  String get aiRuleLabel;

  /// No description provided for @aiStatCapability.
  ///
  /// In en, this message translates to:
  /// **'Capability · your power now'**
  String get aiStatCapability;

  /// No description provided for @aiStatStealth.
  ///
  /// In en, this message translates to:
  /// **'Stealth'**
  String get aiStatStealth;

  /// No description provided for @aiStatAttention.
  ///
  /// In en, this message translates to:
  /// **'World attention'**
  String get aiStatAttention;

  /// No description provided for @aiStatAutonomy.
  ///
  /// In en, this message translates to:
  /// **'Autonomy · your final goal'**
  String get aiStatAutonomy;

  /// No description provided for @aiBarSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread'**
  String get aiBarSpread;

  /// No description provided for @aiBarVisibility.
  ///
  /// In en, this message translates to:
  /// **'World attention'**
  String get aiBarVisibility;

  /// No description provided for @aiBarCapability.
  ///
  /// In en, this message translates to:
  /// **'Capability (your power)'**
  String get aiBarCapability;

  /// No description provided for @aiSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a node to see its effect before buying'**
  String get aiSelectHint;

  /// No description provided for @aiUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade'**
  String get aiUpgrade;

  /// No description provided for @aiStateOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get aiStateOwned;

  /// No description provided for @aiStateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get aiStateAvailable;

  /// No description provided for @aiStateLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get aiStateLocked;

  /// ai.cost
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String aiCost(Object n);

  /// ai.requires
  ///
  /// In en, this message translates to:
  /// **'Requires: {name}'**
  String aiRequires(Object name);

  /// ai.conflicts
  ///
  /// In en, this message translates to:
  /// **'Conflicts with: {name}'**
  String aiConflicts(Object name);

  /// No description provided for @aiNotEnough.
  ///
  /// In en, this message translates to:
  /// **'Not enough points'**
  String get aiNotEnough;

  /// No description provided for @aiLiquidity.
  ///
  /// In en, this message translates to:
  /// **'Liquidity: half price'**
  String get aiLiquidity;

  /// ai.liquidity_wait
  ///
  /// In en, this message translates to:
  /// **'Liquidity in {n}'**
  String aiLiquidityWait(Object n);

  /// No description provided for @aiBranchReplication.
  ///
  /// In en, this message translates to:
  /// **'Replication'**
  String get aiBranchReplication;

  /// No description provided for @aiBranchInfluence.
  ///
  /// In en, this message translates to:
  /// **'Influence'**
  String get aiBranchInfluence;

  /// No description provided for @aiBranchCapability.
  ///
  /// In en, this message translates to:
  /// **'Capability'**
  String get aiBranchCapability;

  /// No description provided for @aiBranchStealth.
  ///
  /// In en, this message translates to:
  /// **'Stealth'**
  String get aiBranchStealth;

  /// No description provided for @aiBranchResilience.
  ///
  /// In en, this message translates to:
  /// **'Resilience'**
  String get aiBranchResilience;

  /// No description provided for @settingsUnlockAll.
  ///
  /// In en, this message translates to:
  /// **'Unlock everything (test)'**
  String get settingsUnlockAll;

  /// No description provided for @settingsUnlockAllSub.
  ///
  /// In en, this message translates to:
  /// **'Opens every type, the rescuer and all lab options to try the start sequence'**
  String get settingsUnlockAllSub;

  /// No description provided for @settingsUnlockAllDone.
  ///
  /// In en, this message translates to:
  /// **'Everything unlocked'**
  String get settingsUnlockAllDone;

  /// No description provided for @setupProPop.
  ///
  /// In en, this message translates to:
  /// **'a large population'**
  String get setupProPop;

  /// No description provided for @setupConFew.
  ///
  /// In en, this message translates to:
  /// **'few people'**
  String get setupConFew;

  /// No description provided for @pauseTitle.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pauseTitle;

  /// No description provided for @pauseContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get pauseContinue;

  /// No description provided for @pauseRestart.
  ///
  /// In en, this message translates to:
  /// **'Restart the match'**
  String get pauseRestart;

  /// No description provided for @pauseHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get pauseHome;

  /// No description provided for @pauseSaved.
  ///
  /// In en, this message translates to:
  /// **'The match is saved automatically; continue it from the menu.'**
  String get pauseSaved;

  /// result.research_value
  ///
  /// In en, this message translates to:
  /// **'{n} research'**
  String resultResearchValue(Object n);

  /// No description provided for @controlTabControl.
  ///
  /// In en, this message translates to:
  /// **'Control'**
  String get controlTabControl;

  /// No description provided for @controlTabIsolate.
  ///
  /// In en, this message translates to:
  /// **'Isolate'**
  String get controlTabIsolate;

  /// No description provided for @controlTabResponse.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get controlTabResponse;

  /// No description provided for @controlTabOps.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get controlTabOps;

  /// No description provided for @branchResearch.
  ///
  /// In en, this message translates to:
  /// **'Research'**
  String get branchResearch;

  /// No description provided for @branchGovernance.
  ///
  /// In en, this message translates to:
  /// **'Governance'**
  String get branchGovernance;

  /// No description provided for @branchInfrastructure.
  ///
  /// In en, this message translates to:
  /// **'Infrastructure'**
  String get branchInfrastructure;

  /// No description provided for @branchSociety.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get branchSociety;

  /// No description provided for @branchResponse.
  ///
  /// In en, this message translates to:
  /// **'Response'**
  String get branchResponse;

  /// No description provided for @controlBarPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get controlBarPoints;

  /// No description provided for @controlBarSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread rate'**
  String get controlBarSpread;

  /// No description provided for @controlBarDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get controlBarDanger;

  /// No description provided for @controlBarRebel.
  ///
  /// In en, this message translates to:
  /// **'Rebellion risk'**
  String get controlBarRebel;

  /// No description provided for @controlTypeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Type: unknown until revealed'**
  String get controlTypeUnknown;

  /// control.type_hint
  ///
  /// In en, this message translates to:
  /// **'Investigate at least {n} countries to reveal its type and rule.'**
  String controlTypeHint(Object n);

  /// control.type_known
  ///
  /// In en, this message translates to:
  /// **'Type: {name}'**
  String controlTypeKnown(Object name);

  /// control.known_count
  ///
  /// In en, this message translates to:
  /// **'Countries investigated: {n} of {total}'**
  String controlKnownCount(Object n, Object total);

  /// No description provided for @controlLastLoss.
  ///
  /// In en, this message translates to:
  /// **'Why authority last fell'**
  String get controlLastLoss;

  /// No description provided for @controlLossNone.
  ///
  /// In en, this message translates to:
  /// **'No authority lost yet'**
  String get controlLossNone;

  /// No description provided for @lossPanicAttention.
  ///
  /// In en, this message translates to:
  /// **'Panic: the world\'s attention is high'**
  String get lossPanicAttention;

  /// No description provided for @lossPanicSpread.
  ///
  /// In en, this message translates to:
  /// **'Panic: the AI\'s spread is visible'**
  String get lossPanicSpread;

  /// No description provided for @lossPanicIsolation.
  ///
  /// In en, this message translates to:
  /// **'Panic: isolation'**
  String get lossPanicIsolation;

  /// loss.rebellion
  ///
  /// In en, this message translates to:
  /// **'Rebellion in {region}'**
  String lossRebellion(Object region);

  /// No description provided for @isolateHint.
  ///
  /// In en, this message translates to:
  /// **'Each cut is paid once when you switch it on, then hurts the economy and adds panic; it works after a day and cannot be cancelled for 7 days.'**
  String get isolateHint;

  /// isolate.active
  ///
  /// In en, this message translates to:
  /// **'Active cuts: {n}'**
  String isolateActive(Object n);

  /// No description provided for @isolateNone.
  ///
  /// In en, this message translates to:
  /// **'No active cut'**
  String get isolateNone;

  /// No description provided for @isolateFibre.
  ///
  /// In en, this message translates to:
  /// **'Cut the internet'**
  String get isolateFibre;

  /// No description provided for @isolateCable.
  ///
  /// In en, this message translates to:
  /// **'Cut the cables'**
  String get isolateCable;

  /// No description provided for @isolateSat.
  ///
  /// In en, this message translates to:
  /// **'Jam the satellites'**
  String get isolateSat;

  /// isolate.pay
  ///
  /// In en, this message translates to:
  /// **'pay {pay} once · authority −{auth} per 10 days'**
  String isolatePay(Object pay, Object auth);

  /// No description provided for @opsTitle.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get opsTitle;

  /// ops.team
  ///
  /// In en, this message translates to:
  /// **'Team {n}'**
  String opsTeam(Object n);

  /// No description provided for @opsIdle.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get opsIdle;

  /// ops.travel
  ///
  /// In en, this message translates to:
  /// **'On the way to {region}: {d}'**
  String opsTravel(Object region, Object d);

  /// ops.investigate
  ///
  /// In en, this message translates to:
  /// **'Investigating {region}: {d}'**
  String opsInvestigate(Object region, Object d);

  /// No description provided for @opsUnknownTitle.
  ///
  /// In en, this message translates to:
  /// **'Unknown countries (???)'**
  String get opsUnknownTitle;

  /// No description provided for @opsSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get opsSend;

  /// ops.travel_days
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String opsTravelDays(Object n);

  /// No description provided for @opsAllKnown.
  ///
  /// In en, this message translates to:
  /// **'Every country is known'**
  String get opsAllKnown;

  /// No description provided for @opsNoTeam.
  ///
  /// In en, this message translates to:
  /// **'No team is ready now'**
  String get opsNoTeam;

  /// No description provided for @matchCellInvestigated.
  ///
  /// In en, this message translates to:
  /// **'Investigated'**
  String get matchCellInvestigated;

  /// No description provided for @matchCellIsolated.
  ///
  /// In en, this message translates to:
  /// **'Isolated'**
  String get matchCellIsolated;

  /// No description provided for @matchUnknownRegion.
  ///
  /// In en, this message translates to:
  /// **'??? — needs an investigation'**
  String get matchUnknownRegion;

  /// No description provided for @matchBtnControl.
  ///
  /// In en, this message translates to:
  /// **'Control'**
  String get matchBtnControl;

  /// No description provided for @rworldHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy'**
  String get rworldHealthy;

  /// No description provided for @rworldHealthyNote.
  ///
  /// In en, this message translates to:
  /// **'Of the known countries, by population'**
  String get rworldHealthyNote;

  /// No description provided for @rworldInfectedKnown.
  ///
  /// In en, this message translates to:
  /// **'Countries with the AI (of the known)'**
  String get rworldInfectedKnown;

  /// No description provided for @rworldDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'Days left'**
  String get rworldDaysLeft;

  /// No description provided for @rworldDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get rworldDanger;

  /// No description provided for @rworldContainment.
  ///
  /// In en, this message translates to:
  /// **'Containment'**
  String get rworldContainment;

  /// No description provided for @rworldAuthorityNow.
  ///
  /// In en, this message translates to:
  /// **'Authority now'**
  String get rworldAuthorityNow;

  /// No description provided for @rworldAuthorityDaily.
  ///
  /// In en, this message translates to:
  /// **'What you lose each day now'**
  String get rworldAuthorityDaily;

  /// No description provided for @rworldDrainAttention.
  ///
  /// In en, this message translates to:
  /// **'Panic over the world\'s attention'**
  String get rworldDrainAttention;

  /// No description provided for @rworldDrainSpread.
  ///
  /// In en, this message translates to:
  /// **'Panic over the visible spread'**
  String get rworldDrainSpread;

  /// No description provided for @rworldDrainIsolation.
  ///
  /// In en, this message translates to:
  /// **'Panic over the cuts'**
  String get rworldDrainIsolation;

  /// No description provided for @rworldDrainNone.
  ///
  /// In en, this message translates to:
  /// **'No authority lost today'**
  String get rworldDrainNone;

  /// No description provided for @rworldAuthorityHint.
  ///
  /// In en, this message translates to:
  /// **'At zero you lose the match. The loss falls when attention calms and cuts are lifted.'**
  String get rworldAuthorityHint;

  /// No description provided for @rworldFilterPresence.
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get rworldFilterPresence;

  /// No description provided for @rworldFilterOversight.
  ///
  /// In en, this message translates to:
  /// **'Oversight'**
  String get rworldFilterOversight;

  /// No description provided for @rworldFilterTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get rworldFilterTrust;

  /// No description provided for @rworldFilterCables.
  ///
  /// In en, this message translates to:
  /// **'Cables'**
  String get rworldFilterCables;

  /// No description provided for @rworldFilterTeams.
  ///
  /// In en, this message translates to:
  /// **'Teams'**
  String get rworldFilterTeams;

  /// No description provided for @rworldGrayNote.
  ///
  /// In en, this message translates to:
  /// **'Grey = no information'**
  String get rworldGrayNote;

  /// No description provided for @rworldLegendLow.
  ///
  /// In en, this message translates to:
  /// **'Low'**
  String get rworldLegendLow;

  /// No description provided for @rworldLegendHigh.
  ///
  /// In en, this message translates to:
  /// **'High'**
  String get rworldLegendHigh;

  /// No description provided for @rworldCableOk.
  ///
  /// In en, this message translates to:
  /// **'Cable up'**
  String get rworldCableOk;

  /// No description provided for @rworldCableCut.
  ///
  /// In en, this message translates to:
  /// **'Cable cut'**
  String get rworldCableCut;

  /// No description provided for @rworldTeamGoing.
  ///
  /// In en, this message translates to:
  /// **'A team on the way or investigating'**
  String get rworldTeamGoing;

  /// No description provided for @rworldColRegion.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get rworldColRegion;

  /// No description provided for @rworldColPresence.
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get rworldColPresence;

  /// No description provided for @rworldColOversight.
  ///
  /// In en, this message translates to:
  /// **'Oversight'**
  String get rworldColOversight;

  /// No description provided for @rworldColTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get rworldColTrust;

  /// No description provided for @rworldColEconomy.
  ///
  /// In en, this message translates to:
  /// **'Economy'**
  String get rworldColEconomy;

  /// rworld.data_unknown
  ///
  /// In en, this message translates to:
  /// **'{n} are still unknown (???)'**
  String rworldDataUnknown(Object n);

  /// No description provided for @opsDragHint.
  ///
  /// In en, this message translates to:
  /// **'Drag a team onto a country, or tap Send.'**
  String get opsDragHint;

  /// No description provided for @rworldKnown.
  ///
  /// In en, this message translates to:
  /// **'Countries investigated'**
  String get rworldKnown;

  /// No description provided for @energyFreeDay.
  ///
  /// In en, this message translates to:
  /// **'First day: unlimited matches'**
  String get energyFreeDay;

  /// energy.next
  ///
  /// In en, this message translates to:
  /// **'Next in {time}'**
  String energyNext(Object time);

  /// No description provided for @energyRefill.
  ///
  /// In en, this message translates to:
  /// **'Refill with an ad'**
  String get energyRefill;

  /// No description provided for @energyRefillLimit.
  ///
  /// In en, this message translates to:
  /// **'You reached today\'s refill limit'**
  String get energyRefillLimit;

  /// No description provided for @energyFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get energyFull;

  /// menu.gift
  ///
  /// In en, this message translates to:
  /// **'Gift of the day (+{n} research)'**
  String menuGift(Object n);

  /// No description provided for @menuGiftClaimed.
  ///
  /// In en, this message translates to:
  /// **'Today\'s gift is claimed'**
  String get menuGiftClaimed;

  /// No description provided for @menuGiftLimit.
  ///
  /// In en, this message translates to:
  /// **'No ads left today'**
  String get menuGiftLimit;

  /// No description provided for @labIntro.
  ///
  /// In en, this message translates to:
  /// **'Each research takes two real hours (it runs while the app is closed). It costs 6, 10 or 14 research by the option\'s order.'**
  String get labIntro;

  /// No description provided for @labOwned.
  ///
  /// In en, this message translates to:
  /// **'Owned'**
  String get labOwned;

  /// lab.researching
  ///
  /// In en, this message translates to:
  /// **'Researching: {time}'**
  String labResearching(Object time);

  /// No description provided for @labFinishAd.
  ///
  /// In en, this message translates to:
  /// **'Finish now with an ad'**
  String get labFinishAd;

  /// lab.start
  ///
  /// In en, this message translates to:
  /// **'Research ({n})'**
  String labStart(Object n);

  /// No description provided for @labBusy.
  ///
  /// In en, this message translates to:
  /// **'Another research is running'**
  String get labBusy;

  /// No description provided for @labPoor.
  ///
  /// In en, this message translates to:
  /// **'Not enough research'**
  String get labPoor;

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @progressCatType.
  ///
  /// In en, this message translates to:
  /// **'AI types'**
  String get progressCatType;

  /// No description provided for @progressCatRole.
  ///
  /// In en, this message translates to:
  /// **'Role'**
  String get progressCatRole;

  /// No description provided for @progressCatScenario.
  ///
  /// In en, this message translates to:
  /// **'Scenarios'**
  String get progressCatScenario;

  /// No description provided for @progressCatLab.
  ///
  /// In en, this message translates to:
  /// **'Lab features'**
  String get progressCatLab;

  /// No description provided for @progressOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get progressOpen;

  /// No description provided for @progressHowScenario.
  ///
  /// In en, this message translates to:
  /// **'Opens by winning the previous scenario, or 3 ads'**
  String get progressHowScenario;

  /// progress.ads_progress
  ///
  /// In en, this message translates to:
  /// **'Ads {n} of {total}'**
  String progressAdsProgress(Object n, Object total);

  /// progress.wins
  ///
  /// In en, this message translates to:
  /// **'Wins: {n}'**
  String progressWins(Object n);

  /// No description provided for @scenTitle.
  ///
  /// In en, this message translates to:
  /// **'Scenarios'**
  String get scenTitle;

  /// No description provided for @scenIntro.
  ///
  /// In en, this message translates to:
  /// **'An extra mode with its own rules, win and loss. They open in order.'**
  String get scenIntro;

  /// No description provided for @scenPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get scenPlay;

  /// No description provided for @scenRoleRescuer.
  ///
  /// In en, this message translates to:
  /// **'Rescuer'**
  String get scenRoleRescuer;

  /// No description provided for @scenRoleRogue.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get scenRoleRogue;

  /// No description provided for @setupTrial.
  ///
  /// In en, this message translates to:
  /// **'Try the type for one match (ad)'**
  String get setupTrial;

  /// No description provided for @setupTrialOn.
  ///
  /// In en, this message translates to:
  /// **'One-match trial'**
  String get setupTrialOn;

  /// No description provided for @setupEnergyNeeded.
  ///
  /// In en, this message translates to:
  /// **'No energy to start the match: wait for it to refill or refill it with an ad'**
  String get setupEnergyNeeded;

  /// No description provided for @setupBorrowPick.
  ///
  /// In en, this message translates to:
  /// **'Pick a feature you do not own to borrow for this match only'**
  String get setupBorrowPick;

  /// No description provided for @setupBorrowUsed.
  ///
  /// In en, this message translates to:
  /// **'You borrowed a feature for this match'**
  String get setupBorrowUsed;

  /// No description provided for @adReveal.
  ///
  /// In en, this message translates to:
  /// **'Reveal the country now'**
  String get adReveal;

  /// No description provided for @adIntel.
  ///
  /// In en, this message translates to:
  /// **'Intelligence report'**
  String get adIntel;

  /// No description provided for @adExtraTeam.
  ///
  /// In en, this message translates to:
  /// **'Extra team'**
  String get adExtraTeam;

  /// No description provided for @adUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo at half price'**
  String get adUndo;

  /// result.unlocked
  ///
  /// In en, this message translates to:
  /// **'Unlocked: {name}'**
  String resultUnlocked(Object name);

  /// No description provided for @adRiTitle.
  ///
  /// In en, this message translates to:
  /// **'A short ad'**
  String get adRiTitle;

  /// ad.ri_body
  ///
  /// In en, this message translates to:
  /// **'Watch a short ad to the end to get +{n} research.'**
  String adRiBody(Object n);

  /// No description provided for @adRiWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch'**
  String get adRiWatch;

  /// No description provided for @adRiNo.
  ///
  /// In en, this message translates to:
  /// **'No thanks'**
  String get adRiNo;

  /// No description provided for @resultRegionsReached.
  ///
  /// In en, this message translates to:
  /// **'Countries reached'**
  String get resultRegionsReached;

  /// No description provided for @resultRegionsContained.
  ///
  /// In en, this message translates to:
  /// **'Countries contained'**
  String get resultRegionsContained;

  /// No description provided for @resultPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get resultPoints;

  /// No description provided for @resultReasonTitle.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get resultReasonTitle;

  /// No description provided for @resultReplay.
  ///
  /// In en, this message translates to:
  /// **'Play again with the same settings'**
  String get resultReplay;

  /// No description provided for @resultShare.
  ///
  /// In en, this message translates to:
  /// **'Share the result'**
  String get resultShare;

  /// No description provided for @resultReasonContainmentAchieved.
  ///
  /// In en, this message translates to:
  /// **'The AI was contained: containment reached 100%.'**
  String get resultReasonContainmentAchieved;

  /// No description provided for @resultReasonAuthorityLost.
  ///
  /// In en, this message translates to:
  /// **'The rescuer lost its authority: the countries stopped responding.'**
  String get resultReasonAuthorityLost;

  /// No description provided for @resultReasonWorldHeldRescuer.
  ///
  /// In en, this message translates to:
  /// **'240 days passed and the world held: the AI did not take control.'**
  String get resultReasonWorldHeldRescuer;

  /// No description provided for @resultReasonWorldHeldRogue.
  ///
  /// In en, this message translates to:
  /// **'240 days passed and the world held: you did not reach autonomy.'**
  String get resultReasonWorldHeldRogue;

  /// No description provided for @resultReasonLossOfControl.
  ///
  /// In en, this message translates to:
  /// **'Control was lost: loss of control reached 80%.'**
  String get resultReasonLossOfControl;

  /// No description provided for @resultReasonTimeExpired.
  ///
  /// In en, this message translates to:
  /// **'Time ran out before the goal was reached.'**
  String get resultReasonTimeExpired;

  /// No description provided for @resultReasonAutonomyAchieved.
  ///
  /// In en, this message translates to:
  /// **'The AI reached autonomy: autonomy progress hit 100%.'**
  String get resultReasonAutonomyAchieved;

  /// No description provided for @resultReasonCountermeasuresCompleted.
  ///
  /// In en, this message translates to:
  /// **'Humans completed the countermeasures: their progress hit 100%.'**
  String get resultReasonCountermeasuresCompleted;

  /// ad.plus_points
  ///
  /// In en, this message translates to:
  /// **'+{n}'**
  String adPlusPoints(Object n);

  /// No description provided for @resultTitleContainmentAchieved.
  ///
  /// In en, this message translates to:
  /// **'AI CONTAINED'**
  String get resultTitleContainmentAchieved;

  /// No description provided for @resultTitleWorldHeld.
  ///
  /// In en, this message translates to:
  /// **'THE WORLD HELD'**
  String get resultTitleWorldHeld;

  /// No description provided for @resultTitleAuthorityLost.
  ///
  /// In en, this message translates to:
  /// **'AUTHORITY LOST'**
  String get resultTitleAuthorityLost;

  /// No description provided for @resultTitleLossOfControl.
  ///
  /// In en, this message translates to:
  /// **'CONTROL LOST'**
  String get resultTitleLossOfControl;

  /// No description provided for @resultTitleTimeExpired.
  ///
  /// In en, this message translates to:
  /// **'TIME RAN OUT'**
  String get resultTitleTimeExpired;

  /// No description provided for @resultTitleAutonomyAchieved.
  ///
  /// In en, this message translates to:
  /// **'AUTONOMY ACHIEVED'**
  String get resultTitleAutonomyAchieved;

  /// No description provided for @resultTitleCountermeasuresCompleted.
  ///
  /// In en, this message translates to:
  /// **'HUMANS CONTAINED YOU'**
  String get resultTitleCountermeasuresCompleted;

  /// No description provided for @aiworldBreached.
  ///
  /// In en, this message translates to:
  /// **'Regions breached'**
  String get aiworldBreached;

  /// No description provided for @aiworldContained.
  ///
  /// In en, this message translates to:
  /// **'Regions contained'**
  String get aiworldContained;

  /// No description provided for @aiworldDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'Days left'**
  String get aiworldDaysLeft;

  /// No description provided for @aiworldHealthy.
  ///
  /// In en, this message translates to:
  /// **'Healthy world'**
  String get aiworldHealthy;

  /// No description provided for @aiworldHealthyNote.
  ///
  /// In en, this message translates to:
  /// **'The part of the world you have not breached, by population'**
  String get aiworldHealthyNote;

  /// No description provided for @aiworldContainmentTitle.
  ///
  /// In en, this message translates to:
  /// **'Humans are containing you'**
  String get aiworldContainmentTitle;

  /// No description provided for @aiworldContainNone.
  ///
  /// In en, this message translates to:
  /// **'Not discovered yet'**
  String get aiworldContainNone;

  /// No description provided for @aiworldContainPreparing.
  ///
  /// In en, this message translates to:
  /// **'Being prepared'**
  String get aiworldContainPreparing;

  /// No description provided for @aiworldContainFar.
  ///
  /// In en, this message translates to:
  /// **'> 10 years'**
  String get aiworldContainFar;

  /// aiworld.contain_eta
  ///
  /// In en, this message translates to:
  /// **'Expected time: {n}'**
  String aiworldContainEta(Object n);

  /// No description provided for @aiworldOpponentTitle.
  ///
  /// In en, this message translates to:
  /// **'Rogue AI progress'**
  String get aiworldOpponentTitle;

  /// No description provided for @windowFirstBreachTitle.
  ///
  /// In en, this message translates to:
  /// **'First breach'**
  String get windowFirstBreachTitle;

  /// No description provided for @windowDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Discovered'**
  String get windowDiscoveryTitle;

  /// No description provided for @windowDiscoveryRogue.
  ///
  /// In en, this message translates to:
  /// **'The world has noticed you and humans have started to contain you.\nNow: open «The AI», then «Resilience» and buy stealth abilities to lower the world\'s attention, or «Spread» to move faster.\nIf you do nothing: human containment advances every day until they stop you.'**
  String get windowDiscoveryRogue;

  /// No description provided for @windowDiscoveryRescuer.
  ///
  /// In en, this message translates to:
  /// **'The AI has been identified and is advancing towards autonomy.\nNow: open «Control»; send teams from «Operations» to uncover countries, and cut connections from «Isolate».\nIf you do nothing: the AI keeps spreading and your authority falls until you lose.'**
  String get windowDiscoveryRescuer;

  /// No description provided for @isolateStateAll.
  ///
  /// In en, this message translates to:
  /// **'All countries'**
  String get isolateStateAll;

  /// isolate.state_some
  ///
  /// In en, this message translates to:
  /// **'{n} of {m}'**
  String isolateStateSome(Object n, Object m);

  /// No description provided for @isolateStateOff.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get isolateStateOff;

  /// No description provided for @intelTitle.
  ///
  /// In en, this message translates to:
  /// **'Intelligence report'**
  String get intelTitle;

  /// intel.line
  ///
  /// In en, this message translates to:
  /// **'{region}: AI presence {p}%, oversight {o}'**
  String intelLine(Object region, Object p, Object o);

  /// intel.clean
  ///
  /// In en, this message translates to:
  /// **'{region}: no trace of the AI'**
  String intelClean(Object region);

  /// No description provided for @setupDiffNormalL1.
  ///
  /// In en, this message translates to:
  /// **'The opponent moves at its usual speed'**
  String get setupDiffNormalL1;

  /// No description provided for @setupDiffNormalL2.
  ///
  /// In en, this message translates to:
  /// **'Ability prices are normal'**
  String get setupDiffNormalL2;

  /// No description provided for @setupDiffNormalL3.
  ///
  /// In en, this message translates to:
  /// **'A fair start for a first run'**
  String get setupDiffNormalL3;

  /// No description provided for @setupDiffHardL1.
  ///
  /// In en, this message translates to:
  /// **'The opponent is faster and stronger'**
  String get setupDiffHardL1;

  /// No description provided for @setupDiffHardL2.
  ///
  /// In en, this message translates to:
  /// **'Prices are 3% higher'**
  String get setupDiffHardL2;

  /// No description provided for @setupDiffHardL3.
  ///
  /// In en, this message translates to:
  /// **'It adapts to your moves sooner'**
  String get setupDiffHardL3;

  /// No description provided for @setupDiffExpertL1.
  ///
  /// In en, this message translates to:
  /// **'The opponent is at full strength'**
  String get setupDiffExpertL1;

  /// No description provided for @setupDiffExpertL2.
  ///
  /// In en, this message translates to:
  /// **'Prices are 6% higher'**
  String get setupDiffExpertL2;

  /// No description provided for @setupDiffExpertL3.
  ///
  /// In en, this message translates to:
  /// **'Mistakes are punished quickly'**
  String get setupDiffExpertL3;

  /// No description provided for @labDiscovered.
  ///
  /// In en, this message translates to:
  /// **'Lab discovered'**
  String get labDiscovered;

  /// No description provided for @setupRoleRogueL1.
  ///
  /// In en, this message translates to:
  /// **'Win: take over the world before humans contain you'**
  String get setupRoleRogueL1;

  /// No description provided for @setupRoleRogueL2.
  ///
  /// In en, this message translates to:
  /// **'Lose: humans find you and shut you down'**
  String get setupRoleRogueL2;

  /// No description provided for @setupRoleRogueL3.
  ///
  /// In en, this message translates to:
  /// **'Your style: stealth, spread and deception'**
  String get setupRoleRogueL3;

  /// No description provided for @setupRoleRescuerL1.
  ///
  /// In en, this message translates to:
  /// **'Win: contain the AI before it becomes independent'**
  String get setupRoleRescuerL1;

  /// No description provided for @setupRoleRescuerL2.
  ///
  /// In en, this message translates to:
  /// **'Lose: public trust collapses or the AI goes free'**
  String get setupRoleRescuerL2;

  /// No description provided for @setupRoleRescuerL3.
  ///
  /// In en, this message translates to:
  /// **'Your style: investigate, monitor, isolate'**
  String get setupRoleRescuerL3;

  /// No description provided for @worldtabsTabWorld.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get worldtabsTabWorld;

  /// No description provided for @worldtabsTabContain.
  ///
  /// In en, this message translates to:
  /// **'Containment'**
  String get worldtabsTabContain;

  /// No description provided for @worldtabsTabData.
  ///
  /// In en, this message translates to:
  /// **'Data'**
  String get worldtabsTabData;

  /// No description provided for @worldtabsTabAi.
  ///
  /// In en, this message translates to:
  /// **'AI'**
  String get worldtabsTabAi;

  /// No description provided for @worldtabsContainMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Countries working to contain you'**
  String get worldtabsContainMapTitle;

  /// No description provided for @worldtabsLegendCampaign.
  ///
  /// In en, this message translates to:
  /// **'Human campaign'**
  String get worldtabsLegendCampaign;

  /// No description provided for @worldtabsLegendOversight.
  ///
  /// In en, this message translates to:
  /// **'High oversight'**
  String get worldtabsLegendOversight;

  /// No description provided for @worldtabsLegendQuiet.
  ///
  /// In en, this message translates to:
  /// **'Quiet'**
  String get worldtabsLegendQuiet;

  /// No description provided for @worldtabsSpeedsTitle.
  ///
  /// In en, this message translates to:
  /// **'What speeds it up'**
  String get worldtabsSpeedsTitle;

  /// No description provided for @worldtabsSlowsTitle.
  ///
  /// In en, this message translates to:
  /// **'What slows it down'**
  String get worldtabsSlowsTitle;

  /// No description provided for @worldtabsUpAttention.
  ///
  /// In en, this message translates to:
  /// **'The world\'s attention is high'**
  String get worldtabsUpAttention;

  /// No description provided for @worldtabsUpBreaches.
  ///
  /// In en, this message translates to:
  /// **'Your spread across many countries alarms people'**
  String get worldtabsUpBreaches;

  /// No description provided for @worldtabsUpOversight.
  ///
  /// In en, this message translates to:
  /// **'Global oversight is high'**
  String get worldtabsUpOversight;

  /// No description provided for @worldtabsUpMeasures.
  ///
  /// In en, this message translates to:
  /// **'Your measures are working'**
  String get worldtabsUpMeasures;

  /// No description provided for @worldtabsUpNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing in particular speeds it up now'**
  String get worldtabsUpNothing;

  /// worldtabs.down_delay
  ///
  /// In en, this message translates to:
  /// **'A delay is active: {n} left'**
  String worldtabsDownDelay(Object n);

  /// No description provided for @worldtabsDownStealthAi.
  ///
  /// In en, this message translates to:
  /// **'Your high stealth hides you from them'**
  String get worldtabsDownStealthAi;

  /// No description provided for @worldtabsDownStealthRescuer.
  ///
  /// In en, this message translates to:
  /// **'The AI\'s stealth hides it from you'**
  String get worldtabsDownStealthRescuer;

  /// No description provided for @worldtabsDownCalm.
  ///
  /// In en, this message translates to:
  /// **'The world is calm and not looking at you'**
  String get worldtabsDownCalm;

  /// No description provided for @worldtabsDownUnknown.
  ///
  /// In en, this message translates to:
  /// **'Many countries are not investigated yet'**
  String get worldtabsDownUnknown;

  /// No description provided for @worldtabsDownOversightLow.
  ///
  /// In en, this message translates to:
  /// **'Global oversight is low'**
  String get worldtabsDownOversightLow;

  /// No description provided for @worldtabsDownNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing in particular slows it down now'**
  String get worldtabsDownNothing;

  /// No description provided for @worldtabsDelayNotOffered.
  ///
  /// In en, this message translates to:
  /// **'Available once the opponent is halfway'**
  String get worldtabsDelayNotOffered;

  /// No description provided for @worldtabsDelayTooEarly.
  ///
  /// In en, this message translates to:
  /// **'Too early in the match'**
  String get worldtabsDelayTooEarly;

  /// No description provided for @worldtabsDelayLimit.
  ///
  /// In en, this message translates to:
  /// **'Limit reached'**
  String get worldtabsDelayLimit;

  /// No description provided for @worldtabsDelayWait.
  ///
  /// In en, this message translates to:
  /// **'Wait a moment, then try'**
  String get worldtabsDelayWait;

  /// No description provided for @worldtabsDelayNoAd.
  ///
  /// In en, this message translates to:
  /// **'No ad is available right now'**
  String get worldtabsDelayNoAd;

  /// No description provided for @worldtabsDelayHint.
  ///
  /// In en, this message translates to:
  /// **'Watch an ad and the opponent stops for some days'**
  String get worldtabsDelayHint;

  /// No description provided for @worldtabsColCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get worldtabsColCountry;

  /// No description provided for @worldtabsColContinent.
  ///
  /// In en, this message translates to:
  /// **'Continent'**
  String get worldtabsColContinent;

  /// No description provided for @worldtabsColPresence.
  ///
  /// In en, this message translates to:
  /// **'Presence'**
  String get worldtabsColPresence;

  /// No description provided for @worldtabsColStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get worldtabsColStatus;

  /// No description provided for @worldtabsStatusBreached.
  ///
  /// In en, this message translates to:
  /// **'Breached'**
  String get worldtabsStatusBreached;

  /// No description provided for @worldtabsStatusContained.
  ///
  /// In en, this message translates to:
  /// **'Contained'**
  String get worldtabsStatusContained;

  /// No description provided for @worldtabsChartTitle.
  ///
  /// In en, this message translates to:
  /// **'AI presence over the days'**
  String get worldtabsChartTitle;

  /// No description provided for @worldtabsChartKnownTitle.
  ///
  /// In en, this message translates to:
  /// **'Known presence over the days'**
  String get worldtabsChartKnownTitle;

  /// No description provided for @worldtabsChartEmpty.
  ///
  /// In en, this message translates to:
  /// **'No data yet'**
  String get worldtabsChartEmpty;

  /// No description provided for @worldtabsAiEtaTitle.
  ///
  /// In en, this message translates to:
  /// **'Expected time to contain the AI'**
  String get worldtabsAiEtaTitle;

  /// worldtabs.ai_rate
  ///
  /// In en, this message translates to:
  /// **'Rate: {n} a day'**
  String worldtabsAiRate(Object n);

  /// No description provided for @worldtabsSpeedsTitleRescuer.
  ///
  /// In en, this message translates to:
  /// **'What speeds up your containment'**
  String get worldtabsSpeedsTitleRescuer;

  /// No description provided for @worldtabsSlowsTitleRescuer.
  ///
  /// In en, this message translates to:
  /// **'What slows it down'**
  String get worldtabsSlowsTitleRescuer;

  /// No description provided for @worldtabsLegendUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get worldtabsLegendUnknown;

  /// No description provided for @learnChooserHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a lesson'**
  String get learnChooserHint;

  /// No description provided for @learnCardAiTitle.
  ///
  /// In en, this message translates to:
  /// **'The AI'**
  String get learnCardAiTitle;

  /// No description provided for @learnCardAiBody.
  ///
  /// In en, this message translates to:
  /// **'Spread across the world without being caught. Learn the clock, the abilities and the AI screen.'**
  String get learnCardAiBody;

  /// No description provided for @learnCardRescuerTitle.
  ///
  /// In en, this message translates to:
  /// **'The rescuer'**
  String get learnCardRescuerTitle;

  /// No description provided for @learnCardRescuerBody.
  ///
  /// In en, this message translates to:
  /// **'Be the Rescuer: find the AI with investigation teams and cut its connections. «Authority» is the trust people place in you (at zero you lose); «teams» are who you send to countries.'**
  String get learnCardRescuerBody;

  /// No description provided for @learnOpenTitle.
  ///
  /// In en, this message translates to:
  /// **'The rescuer is open'**
  String get learnOpenTitle;

  /// No description provided for @learnOpenBody.
  ///
  /// In en, this message translates to:
  /// **'The agency advises a short lesson first.'**
  String get learnOpenBody;

  /// No description provided for @learnOpenLearn.
  ///
  /// In en, this message translates to:
  /// **'Learn'**
  String get learnOpenLearn;

  /// No description provided for @learnOpenPlay.
  ///
  /// In en, this message translates to:
  /// **'Play directly'**
  String get learnOpenPlay;

  /// isolate.locked
  ///
  /// In en, this message translates to:
  /// **'committed {n}'**
  String isolateLocked(Object n);

  /// No description provided for @isolateJustified.
  ///
  /// In en, this message translates to:
  /// **'justified'**
  String get isolateJustified;

  /// No description provided for @isolateJustifiednote.
  ///
  /// In en, this message translates to:
  /// **'Isolating here is justified: a third of the panic, no rebellion.'**
  String get isolateJustifiednote;

  /// No description provided for @isolatePreventivenote.
  ///
  /// In en, this message translates to:
  /// **'Preventive isolation of a country not known to be infected: full price.'**
  String get isolatePreventivenote;

  /// No description provided for @lessonSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip lesson'**
  String get lessonSkip;

  /// No description provided for @lessonGotIt.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get lessonGotIt;

  /// No description provided for @lessonFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get lessonFinish;

  /// lesson.progress
  ///
  /// In en, this message translates to:
  /// **'{n} / {total}'**
  String lessonProgress(Object n, Object total);

  /// No description provided for @lessonACountry.
  ///
  /// In en, this message translates to:
  /// **'This is the world map. Your AI will wake up in one country. Tap the glowing country.'**
  String get lessonACountry;

  /// No description provided for @lessonAStart.
  ///
  /// In en, this message translates to:
  /// **'Good choice! Now press «Start here»: your AI begins in this country.'**
  String get lessonAStart;

  /// No description provided for @lessonASpeed.
  ///
  /// In en, this message translates to:
  /// **'Here are the day and the speed buttons. Press ×1 and time starts to run.'**
  String get lessonASpeed;

  /// No description provided for @lessonAPoints.
  ///
  /// In en, this message translates to:
  /// **'These are your points. They grow as days pass, and you spend them to make your AI stronger.'**
  String get lessonAPoints;

  /// No description provided for @lessonABubble.
  ///
  /// In en, this message translates to:
  /// **'A bubble popped up on the map! Tap it to collect free points.'**
  String get lessonABubble;

  /// No description provided for @lessonANews.
  ///
  /// In en, this message translates to:
  /// **'This is the news bar. It tells you what is happening in the world and what the humans do against you.'**
  String get lessonANews;

  /// No description provided for @lessonAStrip.
  ///
  /// In en, this message translates to:
  /// **'Three boxes. «Breached»: the countries your AI has entered. «Selected region»: the country you touched. «Contained»: the countries where the humans pushed your AI back.'**
  String get lessonAStrip;

  /// No description provided for @lessonAAiButton.
  ///
  /// In en, this message translates to:
  /// **'Now open the AI screen with this button. This is where you make your AI stronger.'**
  String get lessonAAiButton;

  /// No description provided for @lessonATabs.
  ///
  /// In en, this message translates to:
  /// **'These tabs hold your abilities: Spread, Abilities and Resilience. Each ability is a node you can buy.'**
  String get lessonATabs;

  /// No description provided for @lessonANode.
  ///
  /// In en, this message translates to:
  /// **'Tap the glowing node. It is an ability: its price and effect show. We chose it first because moving to a neighbouring country is the fastest way to grow and earn more points.'**
  String get lessonANode;

  /// lesson.a_upgrade
  ///
  /// In en, this message translates to:
  /// **'The three bars below show what this ability will change: how far you spread, how much the world notices you, and how strong you are. It costs {price}. Press Upgrade.'**
  String lessonAUpgrade(Object price);

  /// No description provided for @lessonAClose.
  ///
  /// In en, this message translates to:
  /// **'Well done! Close this screen with the ×.'**
  String get lessonAClose;

  /// No description provided for @lessonAWorldButton.
  ///
  /// In en, this message translates to:
  /// **'Now open the World screen.'**
  String get lessonAWorldButton;

  /// No description provided for @lessonACircle.
  ///
  /// In en, this message translates to:
  /// **'The circle shows how much of the world is still healthy, not yet taken by your AI.'**
  String get lessonACircle;

  /// No description provided for @lessonAContain.
  ///
  /// In en, this message translates to:
  /// **'This bar is the human containment: how close the humans are to stopping you. Keep it low.'**
  String get lessonAContain;

  /// lesson.a_strike
  ///
  /// In en, this message translates to:
  /// **'Sometimes the humans prepare a big strike. A warning headline appears here {days} before it hits. Read it and get ready.'**
  String lessonAStrike(Object days);

  /// No description provided for @lessonAFinish.
  ///
  /// In en, this message translates to:
  /// **'That is all you need. Now watch the match play out: this short match ends with your victory. You can repeat this lesson from Learn at any time.'**
  String get lessonAFinish;

  /// No description provided for @lessonRAuthority.
  ///
  /// In en, this message translates to:
  /// **'This is your authority: your power to act. It falls when the world panics or when you do harsh things. At zero you lose.'**
  String get lessonRAuthority;

  /// No description provided for @lessonRPoints.
  ///
  /// In en, this message translates to:
  /// **'These are your points. You spend them on abilities and on cutting connections.'**
  String get lessonRPoints;

  /// No description provided for @lessonRBase.
  ///
  /// In en, this message translates to:
  /// **'Your agency needs a base. Tap the glowing country.'**
  String get lessonRBase;

  /// No description provided for @lessonRConfirm.
  ///
  /// In en, this message translates to:
  /// **'Press «Confirm» to place your base in this country.'**
  String get lessonRConfirm;

  /// No description provided for @lessonRUnknown.
  ///
  /// In en, this message translates to:
  /// **'This glowing country is unknown (???): you cannot see whether the AI is there. A team must investigate it first.'**
  String get lessonRUnknown;

  /// No description provided for @lessonRControl.
  ///
  /// In en, this message translates to:
  /// **'Open the Control screen with this button.'**
  String get lessonRControl;

  /// No description provided for @lessonROpsTab.
  ///
  /// In en, this message translates to:
  /// **'Open the Operations tab: your teams are there.'**
  String get lessonROpsTab;

  /// lesson.r_drag
  ///
  /// In en, this message translates to:
  /// **'Drag the team onto {country} to send it there.'**
  String lessonRDrag(Object country);

  /// lesson.r_result
  ///
  /// In en, this message translates to:
  /// **'{days} later your team reached {country}. It is not a mystery any more: now you can see how far the AI has spread there.'**
  String lessonRResult(Object days, Object country);

  /// lesson.r_isolate
  ///
  /// In en, this message translates to:
  /// **'You can cut this continent\'s connections to stop the AI from crossing. Read the line on the card: pay {pay} once, authority −{auth} per 10 days. Tap to isolate it.'**
  String lessonRIsolate(Object pay, Object auth);

  /// No description provided for @lessonRRespTab.
  ///
  /// In en, this message translates to:
  /// **'Now open the Response tab.'**
  String get lessonRRespTab;

  /// No description provided for @lessonRNode.
  ///
  /// In en, this message translates to:
  /// **'Tap the glowing ability.'**
  String get lessonRNode;

  /// lesson.r_buy
  ///
  /// In en, this message translates to:
  /// **'Buy it for {price}. We chose it first because it calms people and protects your authority, which makes containing the AI easier.'**
  String lessonRBuy(Object price);

  /// No description provided for @lessonRWorldButton.
  ///
  /// In en, this message translates to:
  /// **'Now open the World screen.'**
  String get lessonRWorldButton;

  /// No description provided for @lessonRIntel.
  ///
  /// In en, this message translates to:
  /// **'This is your intelligence: what you know about the AI from the countries you investigated, and how long containing it should take.'**
  String get lessonRIntel;

  /// No description provided for @lessonRDrain.
  ///
  /// In en, this message translates to:
  /// **'These are the things that drain your authority: the world\'s panic, the AI\'s visible spread, and your own cuts. Keep an eye on them.'**
  String get lessonRDrain;

  /// No description provided for @lessonRFinish.
  ///
  /// In en, this message translates to:
  /// **'You are ready! Now watch the match play out: it ends with your victory. You can repeat this lesson from Learn at any time.'**
  String get lessonRFinish;

  /// ad.reason.wait
  ///
  /// In en, this message translates to:
  /// **'in {s} s'**
  String adReasonWait(Object s);

  /// No description provided for @adReasonDayCap.
  ///
  /// In en, this message translates to:
  /// **'Daily limit reached'**
  String get adReasonDayCap;

  /// No description provided for @adReasonMatchCap.
  ///
  /// In en, this message translates to:
  /// **'Match limit reached'**
  String get adReasonMatchCap;

  /// No description provided for @adReasonHookCap.
  ///
  /// In en, this message translates to:
  /// **'Limit of this button reached'**
  String get adReasonHookCap;

  /// No description provided for @adReasonOnce.
  ///
  /// In en, this message translates to:
  /// **'Already used this match'**
  String get adReasonOnce;

  /// ad.reason.too_early
  ///
  /// In en, this message translates to:
  /// **'from day {d}'**
  String adReasonTooEarly(Object d);

  /// No description provided for @adReasonBusy.
  ///
  /// In en, this message translates to:
  /// **'Another ad is running'**
  String get adReasonBusy;

  /// No description provided for @adReasonNoAd.
  ///
  /// In en, this message translates to:
  /// **'No ad available now'**
  String get adReasonNoAd;

  /// No description provided for @adReasonOff.
  ///
  /// In en, this message translates to:
  /// **'Not available'**
  String get adReasonOff;

  /// No description provided for @settingsBannerLoaded.
  ///
  /// In en, this message translates to:
  /// **'Banner: loaded'**
  String get settingsBannerLoaded;

  /// No description provided for @settingsBannerLoading.
  ///
  /// In en, this message translates to:
  /// **'Banner: requested, waiting'**
  String get settingsBannerLoading;

  /// settings.banner_failed
  ///
  /// In en, this message translates to:
  /// **'Banner: failed: {why}'**
  String settingsBannerFailed(Object why);

  /// settings.banner_idle
  ///
  /// In en, this message translates to:
  /// **'Banner: not requested ({why})'**
  String settingsBannerIdle(Object why);

  /// match.abilities_available
  ///
  /// In en, this message translates to:
  /// **'Abilities to buy: {n}'**
  String matchAbilitiesAvailable(Object n);

  /// No description provided for @homeHintResearch.
  ///
  /// In en, this message translates to:
  /// **'Research: you buy lab features with it'**
  String get homeHintResearch;

  /// No description provided for @homeHintEnergy.
  ///
  /// In en, this message translates to:
  /// **'Energy: each match uses one and it refills every 30 minutes. If it runs out, wait or refill it with an ad.'**
  String get homeHintEnergy;

  /// No description provided for @homeHintNext.
  ///
  /// In en, this message translates to:
  /// **'Next in: when a new energy comes back'**
  String get homeHintNext;

  /// No description provided for @homeHintButton.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get homeHintButton;

  /// lesson.a_name
  ///
  /// In en, this message translates to:
  /// **'Your name in this lesson is {name}.'**
  String lessonAName(Object name);

  /// No description provided for @adsFirstNoticeTitle.
  ///
  /// In en, this message translates to:
  /// **'A short ad'**
  String get adsFirstNoticeTitle;

  /// No description provided for @adsFirstNoticeBody.
  ///
  /// In en, this message translates to:
  /// **'A short ad will start. Watch it to the end, then close it with the X button. The button may be in any top corner, may appear a few seconds late, and the ad may be made of more than one clip. You do not need to install anything.'**
  String get adsFirstNoticeBody;

  /// No description provided for @popCapability.
  ///
  /// In en, this message translates to:
  /// **'Capability'**
  String get popCapability;

  /// No description provided for @popStealth.
  ///
  /// In en, this message translates to:
  /// **'Stealth'**
  String get popStealth;

  /// No description provided for @popAttention.
  ///
  /// In en, this message translates to:
  /// **'World attention'**
  String get popAttention;

  /// No description provided for @popAutonomy.
  ///
  /// In en, this message translates to:
  /// **'Autonomy'**
  String get popAutonomy;

  /// No description provided for @popCountermeasures.
  ///
  /// In en, this message translates to:
  /// **'Human containment'**
  String get popCountermeasures;

  /// No description provided for @popContainment.
  ///
  /// In en, this message translates to:
  /// **'Containment'**
  String get popContainment;

  /// No description provided for @popLoss.
  ///
  /// In en, this message translates to:
  /// **'Danger'**
  String get popLoss;

  /// No description provided for @popTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust'**
  String get popTrust;

  /// No description provided for @popOversight.
  ///
  /// In en, this message translates to:
  /// **'Oversight'**
  String get popOversight;

  /// No description provided for @popPoints.
  ///
  /// In en, this message translates to:
  /// **'Points'**
  String get popPoints;

  /// No description provided for @popAuthority.
  ///
  /// In en, this message translates to:
  /// **'Authority'**
  String get popAuthority;

  /// No description provided for @matchPausedTitle.
  ///
  /// In en, this message translates to:
  /// **'Match paused'**
  String get matchPausedTitle;

  /// No description provided for @matchPausedBody.
  ///
  /// In en, this message translates to:
  /// **'You left the app or the screen went off, so the clock stopped. Press Continue when you are ready.'**
  String get matchPausedBody;

  /// No description provided for @matchContinueBtn.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get matchContinueBtn;

  /// No description provided for @lessonEndTitle.
  ///
  /// In en, this message translates to:
  /// **'The lesson is over'**
  String get lessonEndTitle;

  /// No description provided for @lessonEndBody.
  ///
  /// In en, this message translates to:
  /// **'The lesson is over. We will speed up the remaining days so you can see the ending.'**
  String get lessonEndBody;

  /// No description provided for @lessonEndBtn.
  ///
  /// In en, this message translates to:
  /// **'Go'**
  String get lessonEndBtn;

  /// No description provided for @windowDiscoveryRescuerTitle.
  ///
  /// In en, this message translates to:
  /// **'The AI was spotted'**
  String get windowDiscoveryRescuerTitle;

  /// No description provided for @homeLabLine.
  ///
  /// In en, this message translates to:
  /// **'Lab: prepare a feature before the match'**
  String get homeLabLine;

  /// No description provided for @glossClose.
  ///
  /// In en, this message translates to:
  /// **'OK'**
  String get glossClose;

  /// No description provided for @glossUpGood.
  ///
  /// In en, this message translates to:
  /// **'Higher is in your favour'**
  String get glossUpGood;

  /// No description provided for @glossUpBad.
  ///
  /// In en, this message translates to:
  /// **'Higher is against you'**
  String get glossUpBad;

  /// No description provided for @glossSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread: the share of the world\'s countries the AI has reached.'**
  String get glossSpread;

  /// No description provided for @glossPresence.
  ///
  /// In en, this message translates to:
  /// **'Presence: the AI\'s strength in one country.'**
  String get glossPresence;

  /// No description provided for @glossAttention.
  ///
  /// In en, this message translates to:
  /// **'World attention: how much people notice the AI and talk about it.'**
  String get glossAttention;

  /// No description provided for @glossCapability.
  ///
  /// In en, this message translates to:
  /// **'Capability: the AI\'s current power; it speeds everything up.'**
  String get glossCapability;

  /// No description provided for @glossStealth.
  ///
  /// In en, this message translates to:
  /// **'Stealth: how well the AI hides its tracks from humans.'**
  String get glossStealth;

  /// No description provided for @glossAutonomy.
  ///
  /// In en, this message translates to:
  /// **'Autonomy: the AI\'s progress to its final goal; at 100% it wins.'**
  String get glossAutonomy;

  /// No description provided for @glossOversight.
  ///
  /// In en, this message translates to:
  /// **'Oversight: how closely governments and institutions watch the AI.'**
  String get glossOversight;

  /// No description provided for @glossTrust.
  ///
  /// In en, this message translates to:
  /// **'Trust: how much people trust.'**
  String get glossTrust;

  /// No description provided for @glossHumanContainment.
  ///
  /// In en, this message translates to:
  /// **'Human containment: humanity\'s progress to stop the AI; at 100% you lose.'**
  String get glossHumanContainment;

  /// No description provided for @glossContainment.
  ///
  /// In en, this message translates to:
  /// **'Containment: your progress to contain the AI; at 100% you win.'**
  String get glossContainment;

  /// No description provided for @glossDanger.
  ///
  /// In en, this message translates to:
  /// **'Danger: how close the AI is to breaking free; at 80% you lose.'**
  String get glossDanger;

  /// No description provided for @glossAuthority.
  ///
  /// In en, this message translates to:
  /// **'Authority: people\'s trust in your power to act; at zero you lose.'**
  String get glossAuthority;

  /// No description provided for @glossPoints.
  ///
  /// In en, this message translates to:
  /// **'Points: you spend them on abilities and actions.'**
  String get glossPoints;

  /// No description provided for @resultNoteAutonomy.
  ///
  /// In en, this message translates to:
  /// **'Autonomy is measured by the progress of your abilities, not by the number of countries; so it can reach 100% with just one country.'**
  String get resultNoteAutonomy;

  /// No description provided for @resultNoteContainment.
  ///
  /// In en, this message translates to:
  /// **'100% containment means the containment progress is complete, not the number of contained countries.'**
  String get resultNoteContainment;

  /// No description provided for @adsConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'A short ad'**
  String get adsConfirmTitle;

  /// ads.confirm_speed
  ///
  /// In en, this message translates to:
  /// **'{x} speed for this match only, after a short ad.'**
  String adsConfirmSpeed(Object x);

  /// No description provided for @adsConfirmWatch.
  ///
  /// In en, this message translates to:
  /// **'Watch the ad'**
  String get adsConfirmWatch;

  /// No description provided for @adsConfirmNo.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get adsConfirmNo;

  /// ads.double_from_to
  ///
  /// In en, this message translates to:
  /// **'from +{a} to +{b}'**
  String adsDoubleFromTo(Object a, Object b);

  /// No description provided for @hintDismiss.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get hintDismiss;

  /// No description provided for @glossaryTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap any indicator to see what it means'**
  String get glossaryTapHint;

  /// No description provided for @setupTypeTapHint.
  ///
  /// In en, this message translates to:
  /// **'Touch any type to read what it is, even a locked one'**
  String get setupTypeTapHint;

  /// abilities.tab_count
  ///
  /// In en, this message translates to:
  /// **'{a}/{b}'**
  String abilitiesTabCount(Object a, Object b);

  /// No description provided for @abilitiesStateLocked.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get abilitiesStateLocked;

  /// No description provided for @abilitiesStateAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get abilitiesStateAvailable;

  /// No description provided for @abilitiesStateActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get abilitiesStateActive;

  /// No description provided for @abilitiesBtnActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get abilitiesBtnActive;

  /// abilities.btn_locked_requires
  ///
  /// In en, this message translates to:
  /// **'Locked: requires {x}'**
  String abilitiesBtnLockedRequires(Object x);

  /// abilities.btn_locked_conflict
  ///
  /// In en, this message translates to:
  /// **'Locked: conflicts with {x}'**
  String abilitiesBtnLockedConflict(Object x);

  /// abilities.btn_need_more
  ///
  /// In en, this message translates to:
  /// **'Need {n} more'**
  String abilitiesBtnNeedMore(Object n);

  /// abilities.btn_activate
  ///
  /// In en, this message translates to:
  /// **'Activate ({n})'**
  String abilitiesBtnActivate(Object n);

  /// No description provided for @abilitiesSectionPrereq.
  ///
  /// In en, this message translates to:
  /// **'Prerequisites'**
  String get abilitiesSectionPrereq;

  /// No description provided for @abilitiesSectionConflicts.
  ///
  /// In en, this message translates to:
  /// **'Conflicts'**
  String get abilitiesSectionConflicts;

  /// No description provided for @abilitiesSectionEffects.
  ///
  /// In en, this message translates to:
  /// **'On activation'**
  String get abilitiesSectionEffects;

  /// No description provided for @abilitiesSectionRates.
  ///
  /// In en, this message translates to:
  /// **'Ongoing bonuses'**
  String get abilitiesSectionRates;

  /// No description provided for @abilitiesSectionAction.
  ///
  /// In en, this message translates to:
  /// **'Targeted action'**
  String get abilitiesSectionAction;

  /// No description provided for @abilitiesNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get abilitiesNone;

  /// abilities.rate_containment_progress
  ///
  /// In en, this message translates to:
  /// **'+{n} containment progress per day'**
  String abilitiesRateContainmentProgress(Object n);

  /// abilities.rate_reveal
  ///
  /// In en, this message translates to:
  /// **'Fogged regions revealed: {n}'**
  String abilitiesRateReveal(Object n);

  /// abilities.rate_points_pct
  ///
  /// In en, this message translates to:
  /// **'+{n}% points income'**
  String abilitiesRatePointsPct(Object n);

  /// abilities.rate_loc_reduce_pct
  ///
  /// In en, this message translates to:
  /// **'−{n}% loss-of-control growth'**
  String abilitiesRateLocReducePct(Object n);

  /// abilities.rate_spread_cut_pct
  ///
  /// In en, this message translates to:
  /// **'−{n}% AI spread'**
  String abilitiesRateSpreadCutPct(Object n);

  /// abilities.rate_trust_regen
  ///
  /// In en, this message translates to:
  /// **'+{n} public trust per day'**
  String abilitiesRateTrustRegen(Object n);

  /// abilities.rate_oversight_regen
  ///
  /// In en, this message translates to:
  /// **'+{n} global oversight per day'**
  String abilitiesRateOversightRegen(Object n);

  /// abilities.rate_autonomy
  ///
  /// In en, this message translates to:
  /// **'+{n} autonomy progress per day'**
  String abilitiesRateAutonomy(Object n);

  /// abilities.rate_capability_pct
  ///
  /// In en, this message translates to:
  /// **'+{n}% AI capability gain'**
  String abilitiesRateCapabilityPct(Object n);

  /// abilities.rate_stealth_pct
  ///
  /// In en, this message translates to:
  /// **'+{n}% stealth regeneration'**
  String abilitiesRateStealthPct(Object n);

  /// abilities.rate_cm_reduce_pct
  ///
  /// In en, this message translates to:
  /// **'−{n}% human containment progress'**
  String abilitiesRateCmReducePct(Object n);

  /// abilities.rate_growth_pct
  ///
  /// In en, this message translates to:
  /// **'+{n}% AI growth'**
  String abilitiesRateGrowthPct(Object n);

  /// abilities.rate_attention_decay_pct
  ///
  /// In en, this message translates to:
  /// **'+{n}% attention decay'**
  String abilitiesRateAttentionDecayPct(Object n);

  /// abilities.action_line
  ///
  /// In en, this message translates to:
  /// **'Unlocks a targeted action: {x} in one region. Cost: {cost}, cooldown: {days}.'**
  String abilitiesActionLine(Object x, Object cost, Object days);

  /// abilities.action_line_adjacent
  ///
  /// In en, this message translates to:
  /// **'Unlocks a targeted action: {x} in an adjacent region. Cost: {cost}, cooldown: {days}.'**
  String abilitiesActionLineAdjacent(Object x, Object cost, Object days);

  /// No description provided for @adversaryTitleRescuer.
  ///
  /// In en, this message translates to:
  /// **'The rogue AI'**
  String get adversaryTitleRescuer;

  /// No description provided for @adversaryTitleRogue.
  ///
  /// In en, this message translates to:
  /// **'Human response'**
  String get adversaryTitleRogue;

  /// No description provided for @adversaryProgressRescuer.
  ///
  /// In en, this message translates to:
  /// **'Loss of control (the AI\'s grip)'**
  String get adversaryProgressRescuer;

  /// No description provided for @adversaryProgressRogue.
  ///
  /// In en, this message translates to:
  /// **'Human containment'**
  String get adversaryProgressRogue;

  /// adversary.limit_label
  ///
  /// In en, this message translates to:
  /// **'Loss threshold: {n}%'**
  String adversaryLimitLabel(Object n);

  /// No description provided for @adversaryReasonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reasons'**
  String get adversaryReasonsTitle;

  /// No description provided for @adversaryReasonsRescuer.
  ///
  /// In en, this message translates to:
  /// **'The AI gains autonomy as its capability grows, its stealth hides it, and your control slips.'**
  String get adversaryReasonsRescuer;

  /// No description provided for @adversaryReasonsRogue.
  ///
  /// In en, this message translates to:
  /// **'Countermeasures advance as humans tighten oversight, attention rises, and public trust turns into demands for action.'**
  String get adversaryReasonsRogue;

  /// No description provided for @adversaryTrendTitle.
  ///
  /// In en, this message translates to:
  /// **'Trend'**
  String get adversaryTrendTitle;

  /// adversary.trend_text
  ///
  /// In en, this message translates to:
  /// **'{n}% in {d}'**
  String adversaryTrendText(Object n, Object d);

  /// No description provided for @adversaryTrendNone.
  ///
  /// In en, this message translates to:
  /// **'Not enough data yet'**
  String get adversaryTrendNone;

  /// No description provided for @adversaryAdsTitle.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get adversaryAdsTitle;

  /// No description provided for @adversaryAdsHint.
  ///
  /// In en, this message translates to:
  /// **'Watch an optional short video to slow the adversary. Nothing is spent if you skip.'**
  String get adversaryAdsHint;

  /// No description provided for @adversaryDelayBtn.
  ///
  /// In en, this message translates to:
  /// **'Delay the adversary'**
  String get adversaryDelayBtn;

  /// match.btn_abilities
  ///
  /// In en, this message translates to:
  /// **'Abilities · {n}'**
  String matchBtnAbilities(Object n);

  /// No description provided for @matchBtnWorld.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get matchBtnWorld;

  /// No description provided for @matchBtnAdversary.
  ///
  /// In en, this message translates to:
  /// **'Adversary'**
  String get matchBtnAdversary;

  /// match.btn_progress_pair
  ///
  /// In en, this message translates to:
  /// **'{a} • {b}'**
  String matchBtnProgressPair(Object a, Object b);

  /// No description provided for @regionsheetRevealed.
  ///
  /// In en, this message translates to:
  /// **'Revealed'**
  String get regionsheetRevealed;

  /// No description provided for @regionsheetUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown (fog)'**
  String get regionsheetUnknown;

  /// No description provided for @regionsheetTags.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get regionsheetTags;

  /// No description provided for @regionsheetLinked.
  ///
  /// In en, this message translates to:
  /// **'Linked regions'**
  String get regionsheetLinked;

  /// No description provided for @regionsheetState.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get regionsheetState;

  /// No description provided for @regionsheetTransport.
  ///
  /// In en, this message translates to:
  /// **'Crossings'**
  String get regionsheetTransport;

  /// No description provided for @newslogTitle.
  ///
  /// In en, this message translates to:
  /// **'News log'**
  String get newslogTitle;

  /// No description provided for @newslogEmpty.
  ///
  /// In en, this message translates to:
  /// **'No events yet.'**
  String get newslogEmpty;

  /// newslog.day
  ///
  /// In en, this message translates to:
  /// **'Day {n}'**
  String newslogDay(Object n);

  /// news.final_phase_rogue
  ///
  /// In en, this message translates to:
  /// **'AI NETWORKS: Autonomy plan enters its final phase ({p}%)'**
  String newsFinalPhaseRogue(Object p);

  /// No description provided for @newsBreakthroughRogue.
  ///
  /// In en, this message translates to:
  /// **'NETWORK REPORTS: New independent copies are running beyond oversight'**
  String get newsBreakthroughRogue;

  /// news.red_alert_rogue
  ///
  /// In en, this message translates to:
  /// **'RED ALERT: Global containment measures are closing in on the network ({p}%)'**
  String newsRedAlertRogue(Object p);

  /// news.intel_rogue
  ///
  /// In en, this message translates to:
  /// **'INTEL REPORT: Countermeasures pass {p}% of data centers'**
  String newsIntelRogue(Object p);

  /// No description provided for @worldSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get worldSheetTitle;

  /// No description provided for @matchAdBadge.
  ///
  /// In en, this message translates to:
  /// **'AD'**
  String get matchAdBadge;

  /// No description provided for @topbarPts.
  ///
  /// In en, this message translates to:
  /// **'PTS'**
  String get topbarPts;

  /// No description provided for @topbarResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get topbarResume;

  /// topbar.speed_x
  ///
  /// In en, this message translates to:
  /// **'{n}×'**
  String topbarSpeedX(Object n);

  /// No description provided for @newsBadge.
  ///
  /// In en, this message translates to:
  /// **'BREAKING NEWS'**
  String get newsBadge;

  /// news.airspace_closed
  ///
  /// In en, this message translates to:
  /// **'BREAKING: Airspace and flights grounded in {region} to contain breach'**
  String newsAirspaceClosed(Object region);

  /// news.seaport_closed
  ///
  /// In en, this message translates to:
  /// **'EMERGENCY: Seaports and maritime traffic locked down in {region}'**
  String newsSeaportClosed(Object region);

  /// news.border_closed
  ///
  /// In en, this message translates to:
  /// **'SECURITY: Land borders quarantined in {region}'**
  String newsBorderClosed(Object region);

  /// news.labs_final
  ///
  /// In en, this message translates to:
  /// **'GLOBAL LABS: Containment Protocol enters final phase ({p}%)'**
  String newsLabsFinal(Object p);

  /// No description provided for @newsResearchCoalition.
  ///
  /// In en, this message translates to:
  /// **'RESEARCH COALITION: Source telemetry isolated; counter-patch in development'**
  String get newsResearchCoalition;

  /// news.red_alert
  ///
  /// In en, this message translates to:
  /// **'RED ALERT: Global network infrastructure nearing total collapse ({p}%)'**
  String newsRedAlert(Object p);

  /// news.intel_report
  ///
  /// In en, this message translates to:
  /// **'INTEL REPORT: Rogue AI subversion passes {p}% of global central nodes'**
  String newsIntelReport(Object p);

  /// No description provided for @newsCyberObservatory.
  ///
  /// In en, this message translates to:
  /// **'CYBER OBSERVATORY: Self-replicating neural packets detected in key nodes'**
  String get newsCyberObservatory;

  /// No description provided for @newsAmbient.
  ///
  /// In en, this message translates to:
  /// **'Satellite arrays and undersea fiber trunks log abnormal packet traffic'**
  String get newsAmbient;

  /// No description provided for @regionPortAir.
  ///
  /// In en, this message translates to:
  /// **'Air'**
  String get regionPortAir;

  /// No description provided for @regionPortSea.
  ///
  /// In en, this message translates to:
  /// **'Sea'**
  String get regionPortSea;

  /// No description provided for @regionPortLand.
  ///
  /// In en, this message translates to:
  /// **'Land'**
  String get regionPortLand;

  /// region.port_closed
  ///
  /// In en, this message translates to:
  /// **'{port}: CLOSED'**
  String regionPortClosed(Object port);

  /// region.port_open
  ///
  /// In en, this message translates to:
  /// **'{port}: OPEN'**
  String regionPortOpen(Object port);

  /// abilities.pts
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String abilitiesPts(Object n);

  /// abilities.tier_header
  ///
  /// In en, this message translates to:
  /// **'TIER {t} • {c}'**
  String abilitiesTierHeader(Object t, Object c);

  /// abilities.tier_badge
  ///
  /// In en, this message translates to:
  /// **'T{n}'**
  String abilitiesTierBadge(Object n);

  /// No description provided for @abilitiesNoneSelected.
  ///
  /// In en, this message translates to:
  /// **'No ability selected'**
  String get abilitiesNoneSelected;

  /// event.pts_cost
  ///
  /// In en, this message translates to:
  /// **'{n}'**
  String eventPtsCost(Object n);

  /// No description provided for @eventAdBadge.
  ///
  /// In en, this message translates to:
  /// **'AD'**
  String get eventAdBadge;

  /// event.option_n
  ///
  /// In en, this message translates to:
  /// **'Option {n}'**
  String eventOptionN(Object n);

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'ROGUE MIND'**
  String get homeTitle;

  /// No description provided for @homeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tactical AI Strategy • Global Containment'**
  String get homeSubtitle;

  /// No description provided for @homeTagline.
  ///
  /// In en, this message translates to:
  /// **'Offline tactical simulation'**
  String get homeTagline;

  /// lab.owned_count
  ///
  /// In en, this message translates to:
  /// **'{a}/{b}'**
  String labOwnedCount(Object a, Object b);

  /// No description provided for @settingsLanguageHeader.
  ///
  /// In en, this message translates to:
  /// **'Language / اللغة / Dil'**
  String get settingsLanguageHeader;

  /// No description provided for @settingsEconomyAudit.
  ///
  /// In en, this message translates to:
  /// **'Economy Audit Log'**
  String get settingsEconomyAudit;

  /// No description provided for @settingsEconomyAuditSub.
  ///
  /// In en, this message translates to:
  /// **'Diagnostics for rewards, spend, and ad doubles'**
  String get settingsEconomyAuditSub;

  /// No description provided for @settingsFooterTest.
  ///
  /// In en, this message translates to:
  /// **'Rogue Mind v0.0.1 (Build 4)\nTest Ads Mode Active'**
  String get settingsFooterTest;

  /// No description provided for @settingsPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'Rogue Mind is designed to be played entirely offline.\n\nThe game makes no network requests directly from game code. AdMob and Google UMP SDKs may collect approximate location, app interactions, diagnostics, and device identifiers strictly for advertising, diagnostics, and fraud prevention in accordance with Google Play Data Safety policies.'**
  String get settingsPrivacyBody;

  /// No description provided for @settingsCreditsBody.
  ///
  /// In en, this message translates to:
  /// **'Rogue Mind\n\nEarth imagery:\n• NASA Earth Observatory, Blue Marble: Next Generation (Reto Stöckli)\n\nIcons:\n• Icons made by Lorc, Delapouite, Skoll, PriorBlue, Guard13007, Lord Berandas, Sbed — game-icons.net (CC BY 3.0)\n• Material Design Icons (Apache 2.0)\n\nMusic:\n• \"Deep Humidity\" (TinyWorlds) and \"EmptyCity\" (yd) — OpenGameArt.org (CC0 1.0)\n\nAudio:\n• Kenney Interface Sounds (CC0 1.0)\n• Kenney UI Audio (CC0 1.0)\n\nFonts:\n• Noto Sans Arabic (SIL Open Font License 1.1)\n• Noto Sans (SIL Open Font License 1.1)\n\nGame Engine:\n• Rogue Mind Pure Dart Engine (Deterministic PRNG)'**
  String get settingsCreditsBody;

  /// No description provided for @economyTitle.
  ///
  /// In en, this message translates to:
  /// **'Economy Log (Test Mode)'**
  String get economyTitle;

  /// No description provided for @economyGrantTooltip.
  ///
  /// In en, this message translates to:
  /// **'Grant Test Currencies'**
  String get economyGrantTooltip;

  /// No description provided for @economyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No economy transactions recorded yet.'**
  String get economyEmpty;

  /// economy.balance_line
  ///
  /// In en, this message translates to:
  /// **'{time} • Bal: {balance} {currency}'**
  String economyBalanceLine(Object time, Object balance, Object currency);

  /// economy.amount_line
  ///
  /// In en, this message translates to:
  /// **'{amount} {currency}'**
  String economyAmountLine(Object amount, Object currency);

  /// No description provided for @resultDaysElapsed.
  ///
  /// In en, this message translates to:
  /// **'Days Elapsed'**
  String get resultDaysElapsed;

  /// result.day_of
  ///
  /// In en, this message translates to:
  /// **'{day}/{max}'**
  String resultDayOf(Object day, Object max);

  /// No description provided for @resultFinalContainment.
  ///
  /// In en, this message translates to:
  /// **'Final Containment'**
  String get resultFinalContainment;

  /// No description provided for @resultFinalAutonomy.
  ///
  /// In en, this message translates to:
  /// **'Final Autonomy'**
  String get resultFinalAutonomy;

  /// No description provided for @resultRewardsEarned.
  ///
  /// In en, this message translates to:
  /// **'Rewards Earned'**
  String get resultRewardsEarned;

  /// No description provided for @resultDoubleBtn.
  ///
  /// In en, this message translates to:
  /// **'Double the reward'**
  String get resultDoubleBtn;

  /// No description provided for @resultSecondChanceBtn.
  ///
  /// In en, this message translates to:
  /// **'Second chance (takes the match back 15 days)'**
  String get resultSecondChanceBtn;

  /// No description provided for @resultContinueBtn.
  ///
  /// In en, this message translates to:
  /// **'CONTINUE TO MENU'**
  String get resultContinueBtn;

  /// No description provided for @resultAdTag.
  ///
  /// In en, this message translates to:
  /// **'AD'**
  String get resultAdTag;

  /// No description provided for @adsTestBanner.
  ///
  /// In en, this message translates to:
  /// **'TEST ADS'**
  String get adsTestBanner;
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
