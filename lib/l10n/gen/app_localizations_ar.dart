// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'انعدام الرقابة';

  @override
  String get commonOkBtn => 'حسناً';

  @override
  String get commonCancelBtn => 'إلغاء';

  @override
  String get commonBackBtn => 'رجوع';

  @override
  String get commonContinueBtn => 'متابعة';

  @override
  String get commonConfirmBtn => 'تأكيد';

  @override
  String get commonCloseBtn => 'إغلاق';

  @override
  String get commonYesBtn => 'نعم';

  @override
  String get commonNoBtn => 'لا';

  @override
  String get commonLocked => 'مقفل';

  @override
  String get commonFree => 'مجاني';

  @override
  String get commonOwned => 'مملوك';

  @override
  String get commonDay => 'اليوم';

  @override
  String get commonPoints => 'نقاط';

  @override
  String get commonFiles => 'الملفات';

  @override
  String get commonResearch => 'الأبحاث';

  @override
  String get commonLoading => 'جارٍ التحميل…';

  @override
  String get commonError => 'حدث خطأ';

  @override
  String get homePlayBtn => 'العب';

  @override
  String get homeDailyBtn => 'التحدي اليومي';

  @override
  String get homeLabBtn => 'المختبر';

  @override
  String get homeSettingsBtn => 'الإعدادات';

  @override
  String get homeResumeBtn => 'استئناف المباراة';

  @override
  String homeStreak(Object n) {
    return 'سلسلة $n أيام';
  }

  @override
  String get roleRescuer => 'المنقذ';

  @override
  String get roleRogueAi => 'الذكاء الخارج';

  @override
  String get scenarioTitle => 'اختر سيناريو';

  @override
  String scenarioTier(Object n) {
    return 'الطبقة $n';
  }

  @override
  String scenarioUnlockBtn(Object n) {
    return 'افتح بـ $n ملفات';
  }

  @override
  String scenarioUnlockConfirm(Object n) {
    return 'هل تنفق $n ملفات لفتح هذا السيناريو؟';
  }

  @override
  String get scenarioUnlockNotenough =>
      'لا تكفي الملفات. اكسبها بإنهاء المباريات.';

  @override
  String get scenarioDifficultyNormal => 'عادي';

  @override
  String get scenarioDifficultyHard => 'صعب';

  @override
  String get scenarioDifficultyExpert => 'خبير';

  @override
  String get scenarioDifficultyLockedhint => 'افتحه بالفوز بالمستوى السابق';

  @override
  String get prematchTitle => 'إحاطة المهمة';

  @override
  String get prematchModifiers => 'الظروف الخاصة';

  @override
  String prematchAdaptive(Object n) {
    return 'تكيّف الخصم +$n%';
  }

  @override
  String get prematchStartBtn => 'ابدأ';

  @override
  String get matchPauseBtn => 'إيقاف';

  @override
  String get matchSpeed1Btn => '×1';

  @override
  String get matchSpeed2Btn => '×2';

  @override
  String get matchSpeed4Btn => '×4';

  @override
  String get matchAbilitiesBtn => 'القدرات';

  @override
  String get matchMenuBtn => 'القائمة';

  @override
  String get matchQuitConfirm =>
      'الانسحاب الآن يُلغي مكافأة المباراة. هل تنسحب؟';

  @override
  String matchDayof(Object d, Object t) {
    return 'اليوم $d من $t';
  }

  @override
  String get matchWarningLoss => 'تنبيه: اقتربت من حد الخسارة';

  @override
  String get statLossOfControl => 'فقدان السيطرة';

  @override
  String get statPublicTrust => 'الثقة العامة';

  @override
  String get statOversightGlobal => 'الرقابة';

  @override
  String get statAiCapability => 'القدرة';

  @override
  String get statAiStealth => 'التخفي';

  @override
  String get statAttention => 'الانتباه';

  @override
  String get statContainmentProgress => 'الاحتواء';

  @override
  String get statAutonomyProgress => 'الاستقلال';

  @override
  String get statCountermeasureProgress => 'الإجراءات المضادة';

  @override
  String get regionAiPresence => 'الحضور';

  @override
  String get regionOversight => 'الرقابة';

  @override
  String get regionTrust => 'الثقة';

  @override
  String get regionCompute => 'القدرة الحاسوبية';

  @override
  String get regionConnectivity => 'الاتصال';

  @override
  String get regionFogged => 'بيانات تقديرية';

  @override
  String get regionRangeLow => 'منخفض';

  @override
  String get regionRangeMid => 'متوسط';

  @override
  String get regionRangeHigh => 'مرتفع';

  @override
  String regionActionRespondBtn(Object n) {
    return 'استجابة ($n)';
  }

  @override
  String regionActionSpreadBtn(Object n) {
    return 'انتشار ($n)';
  }

  @override
  String regionActionCooldown(Object n) {
    return 'جاهز بعد $n أيام';
  }

  @override
  String get regionActionNotadjacent => 'يلزم حضور في منطقة مجاورة';

  @override
  String get tagComputeHub => 'مركز حاسوبي';

  @override
  String get tagResearchCluster => 'عنقود بحثي';

  @override
  String get tagIndustrialBelt => 'حزام صناعي';

  @override
  String get tagEmergingMarket => 'سوق ناشئة';

  @override
  String get tagIslandNetwork => 'شبكة جزر';

  @override
  String get tagRemoteArea => 'منطقة نائية';

  @override
  String get tagFinancialCenter => 'مركز مالي';

  @override
  String get tagDenseMegacity => 'مدينة كبرى';

  @override
  String get tagEnergyRich => 'غنية بالطاقة';

  @override
  String get tagLowConnectivity => 'ضعيفة الاتصال';

  @override
  String get eventKindNews => 'خبر';

  @override
  String get eventKindCrisis => 'أزمة';

  @override
  String get eventKindOpportunity => 'فرصة';

  @override
  String get eventKindDecision => 'قرار';

  @override
  String eventCost(Object n) {
    return 'التكلفة: $n نقاط';
  }

  @override
  String get eventNotenoughpoints => 'لا تكفي النقاط';

  @override
  String get eventMilestone => 'معلم';

  @override
  String eventUpcoming(Object n) {
    return 'أزمة بعد $n أيام';
  }

  @override
  String get abilityTitle => 'شجرة القدرات';

  @override
  String abilityBuyBtn(Object n) {
    return 'شراء ($n)';
  }

  @override
  String abilityRequires(Object x) {
    return 'يتطلب: $x';
  }

  @override
  String abilityConflicts(Object x) {
    return 'يتعارض مع: $x';
  }

  @override
  String get abilityConflictlocked => 'مقفل بسبب تعارض';

  @override
  String get catResearch => 'بحث';

  @override
  String get catGovernance => 'حوكمة';

  @override
  String get catInfrastructure => 'بنية';

  @override
  String get catSociety => 'مجتمع';

  @override
  String get catResponse => 'استجابة';

  @override
  String get catReplication => 'تكرار';

  @override
  String get catStealth => 'تخفٍّ';

  @override
  String get catCapability => 'قدرة';

  @override
  String get catInfluence => 'تأثير';

  @override
  String get catResilience => 'صمود';

  @override
  String bubblePoints(Object n) {
    return '+$n نقاط';
  }

  @override
  String get bubbleAlert => 'تنبيه';

  @override
  String get resultWin => 'فوز';

  @override
  String get resultNarrowwin => 'فوز بصعوبة';

  @override
  String get resultLose => 'خسارة';

  @override
  String get resultNarrowlose => 'خسارة بفارق ضئيل';

  @override
  String resultDays(Object n) {
    return 'الأيام: $n';
  }

  @override
  String resultPeak(Object n) {
    return 'الذروة: $n';
  }

  @override
  String get resultReward => 'المكافأة';

  @override
  String get resultDoubled => 'مضاعفة!';

  @override
  String get resultAgainBtn => 'العب مجدداً';

  @override
  String get resultShareBtn => 'شارك';

  @override
  String get resultHomeBtn => 'القائمة';

  @override
  String get resultHardunlocked => 'فُتح المستوى الصعب!';

  @override
  String get resultExpertunlocked => 'فُتح مستوى الخبير!';

  @override
  String get adOptional => 'مكافأة اختيارية';

  @override
  String get adWatchBtn => 'شاهد واحصل';

  @override
  String get adNothanksBtn => 'لا شكراً';

  @override
  String get adUnavailable => 'غير متاح الآن';

  @override
  String adCooldown(Object n) {
    return 'متاح بعد $n ث';
  }

  @override
  String get adLimitreached => 'بلغت الحد لهذه المباراة';

  @override
  String get adDailylimit => 'بلغت الحد اليومي';

  @override
  String get adFailed => 'لم يكتمل العرض. لم يُخصم شيء.';

  @override
  String get adHookResearchBoost => 'دفعة نقاط';

  @override
  String get adHookDelayOpponent => 'تأخير الخصم';

  @override
  String get adHookIntelReport => 'تقرير استخباري';

  @override
  String get adHookQuickResponse => 'استجابة سريعة';

  @override
  String get adHookEventReroll => 'إعادة الحدث';

  @override
  String get adAdvisor => 'مستشار مؤقت';

  @override
  String get adAdvisorDesc => '+30% نقاط لثلاث دقائق';

  @override
  String get adDoubleReward => 'ضاعف الجائزة';

  @override
  String get adSecondChance => 'فرصة ثانية';

  @override
  String get adSecondChanceDesc =>
      'عد إلى المباراة من حافة الخسارة (مرة واحدة)';

  @override
  String get adRewardedinterstitialIntro => 'فيديو قصير مقابل +1 أبحاث؟';

  @override
  String get labTitle => 'المختبر';

  @override
  String get labSubtitle => 'ميزات دائمة لكل المباريات';

  @override
  String labCost(Object n) {
    return '$n أبحاث';
  }

  @override
  String labAdsprogress(Object a, Object b) {
    return 'الإعلانات $a/$b';
  }

  @override
  String get labWatchBtn => 'شاهد';

  @override
  String get labUnlockBtn => 'افتح';

  @override
  String labNeedresearch(Object n) {
    return 'يلزم $n أبحاث أولاً';
  }

  @override
  String get labDiscounthint => 'ضاعفت آخر مباراة: إعلان واحد يكفي';

  @override
  String get labProgressexpired => 'انتهت صلاحية التقدم';

  @override
  String labPowertotal(Object n) {
    return 'إجمالي التسهيل: $n%';
  }

  @override
  String get dailyTitle => 'التحدي اليومي';

  @override
  String get dailyModifier => 'معدِّل اليوم';

  @override
  String get dailyBest => 'أفضل نتيجة';

  @override
  String get dailyDone => 'أنجزت تحدي اليوم';

  @override
  String dailyStreakbonus(Object n) {
    return 'مكافأة السلسلة +$n';
  }

  @override
  String get dailyStartBtn => 'ابدأ التحدي';

  @override
  String shareCaption(Object role, Object result, Object d) {
    return '$role — $result في اليوم $d';
  }

  @override
  String get shareCta => 'هل تستطيع إيقاف الذكاء؟';

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsLanguage => 'اللغة';

  @override
  String get settingsSound => 'المؤثرات';

  @override
  String get settingsMusic => 'الموسيقى';

  @override
  String get settingsVibration => 'الاهتزاز';

  @override
  String get settingsPrivacyoptionsBtn => 'خيارات الخصوصية';

  @override
  String get settingsPrivacypolicyBtn => 'سياسة الخصوصية';

  @override
  String get settingsCreditsBtn => 'الشكر والتراخيص';

  @override
  String settingsVersion(Object v) {
    return 'الإصدار $v';
  }

  @override
  String get settingsEconomylogBtn => 'سجل الاقتصاد';

  @override
  String get settingsResetprogressBtn => 'مسح التقدم';

  @override
  String get settingsResetconfirm => 'سيُمسح كل التقدم نهائياً. متأكد؟';

  @override
  String get tutorialSkipBtn => 'تخطي التعليم';

  @override
  String get tutorialNextBtn => 'فهمت';

  @override
  String get creditsFonts => 'الخطوط';

  @override
  String get creditsSounds => 'الأصوات';

  @override
  String get creditsIcons => 'الأيقونات';

  @override
  String get consentTitle => 'الخصوصية';

  @override
  String get consentIntro =>
      'هذه اللعبة مجانية وتعرض إعلانات اختيارية. يمكنك تغيير اختياراتك من الإعدادات.';

  @override
  String get eventDecisionsHeader => 'القرارات';

  @override
  String get eventEffectsNone => 'بلا أثر فوري';

  @override
  String effectRegional(Object label) {
    return '$label (مناطق)';
  }

  @override
  String effectDays(Object n) {
    return '$n يوم';
  }

  @override
  String get settingsInfoEventsTitle => 'نوافذ الأخبار';

  @override
  String get settingsInfoEventsSub => 'عند الإيقاف تظهر الأخبار في الشريط فقط';
}
