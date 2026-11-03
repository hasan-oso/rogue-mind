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

  @override
  String matchEvolutionsBtn(Object n) {
    return 'التطوير والسمات ($n)';
  }

  @override
  String get matchWorldData => 'بيانات العالم (SIR)';

  @override
  String matchWorldInfected(Object p) {
    return 'المصابون: $p';
  }

  @override
  String get matchCureLab => 'أبحاث اللقاح';

  @override
  String matchCureProgress(Object p) {
    return 'الإنجاز: $p';
  }

  @override
  String get matchAdvisorBtn => 'المستشار';

  @override
  String get matchAdBadge => 'إعلان';

  @override
  String get topbarRoleRescuer => 'المنقذ';

  @override
  String get topbarRoleRogue => 'المارق';

  @override
  String get topbarPts => 'نقاط';

  @override
  String get topbarContainment => 'الاحتواء';

  @override
  String get topbarAutonomy => 'الاستقلال';

  @override
  String get topbarLossOfControl => 'فقدان السيطرة';

  @override
  String get topbarCountermeasures => 'الإجراءات المضادة';

  @override
  String get topbarResume => 'استئناف';

  @override
  String topbarSpeedX(Object n) {
    return '$n×';
  }

  @override
  String get newsBadge => 'عاجل';

  @override
  String newsAirspaceClosed(Object region) {
    return 'عاجل: إغلاق المجال الجوي والمطارات في $region لاحتواء التهديد';
  }

  @override
  String newsSeaportClosed(Object region) {
    return 'طوارئ: تعطيل الموانئ وسلاسل الإمداد البحري في $region';
  }

  @override
  String newsBorderClosed(Object region) {
    return 'أمن دولي: فرض حجر تقني على المعابر البرية في $region';
  }

  @override
  String newsLabsFinal(Object p) {
    return 'المختبرات العالمية: لقاح الاحتواء السيبراني يدخل مرحلته الحاسمة (%$p)';
  }

  @override
  String get newsResearchCoalition =>
      'ائتلاف الأبحاث: نجاح عزل الشيفرة المصدرية للكيان وتطوير ترياق دفاعي';

  @override
  String newsRedAlert(Object p) {
    return 'إنذار أحمر: البنية التحتية العالمية على شفا الانهيار الكامل (%$p)';
  }

  @override
  String newsIntelReport(Object p) {
    return 'تقرير استخباراتي: الذكاء المارق يتجاوز $p% من خوادم العالم المركزية';
  }

  @override
  String get newsCyberObservatory =>
      'المرصد السيبراني: رصد حزم عصبية ذاتية التكرار في العقد الحيوية';

  @override
  String get newsAmbient =>
      'الأقمار الصناعية وكابلات الأعماق تسجل حركة بيانات مشبوهة عبر القارات';

  @override
  String regionActionDeploy(Object cost) {
    return 'نشر فرق الدعم والاحتواء (−$cost نقطة)';
  }

  @override
  String regionActionSeed(Object cost) {
    return 'زرع عقدة خفية متقدمة (−$cost نقطة)';
  }

  @override
  String regionCooldownBtn(Object n) {
    return 'انتظار ($n ث)';
  }

  @override
  String regionHeaderLine(Object continent, Object pop, Object compute) {
    return '$continent • السكان: $pop م • الحوسبة: $compute';
  }

  @override
  String regionHealthy(Object n) {
    return 'سليم: $n م';
  }

  @override
  String regionInfected(Object n) {
    return 'مصاب: $n م';
  }

  @override
  String regionDead(Object n) {
    return 'معطل: $n م';
  }

  @override
  String get regionPortAir => 'المطار';

  @override
  String get regionPortSea => 'الميناء';

  @override
  String get regionPortLand => 'الحدود';

  @override
  String regionPortClosed(Object port) {
    return '$port: مغلق';
  }

  @override
  String regionPortOpen(Object port) {
    return '$port: مفتوح';
  }

  @override
  String get abilitiesResearched => 'تم البحث والاستحواذ';

  @override
  String abilitiesCostLine(Object n) {
    return 'التكلفة: $n نقطة';
  }

  @override
  String abilitiesPts(Object n) {
    return '$n نقطة';
  }

  @override
  String get abilitiesAvailable => 'متاح';

  @override
  String abilitiesTierHeader(Object t, Object c) {
    return 'المستوى $t • $c';
  }

  @override
  String abilitiesTierBadge(Object n) {
    return 'م$n';
  }

  @override
  String get abilitiesNoneSelected => 'لم يتم اختيار أي قدرة';

  @override
  String get abilitiesBtnResearched => 'تم الاستحواذ بنجاح';

  @override
  String get abilitiesBtnLocked => 'مقفل (يتطلب المتطلبات السابقة)';

  @override
  String get abilitiesBtnInsufficient => 'نقاط غير كافية';

  @override
  String get abilitiesBtnResearch => 'تفعيل وبحث القدرة';

  @override
  String get abilitiesGaugeInfectivity => 'العدوى والانتشار';

  @override
  String get abilitiesGaugeSeverity => 'الشدة والظهور';

  @override
  String get abilitiesGaugeLethality => 'الفتك والتعطيل';

  @override
  String get worldTitle => 'بيانات العالم ونموذج المحاكاة (SIR)';

  @override
  String get worldTabGraph => 'الرسم البياني';

  @override
  String get worldTabLeaderboard => 'جدول الدول';

  @override
  String get worldStatSusceptible => 'الأصحاء (S)';

  @override
  String get worldStatInfected => 'المصابون (I)';

  @override
  String get worldStatDead => 'المعطلون (D)';

  @override
  String get worldStatCure => 'اللقاح / الرقابة';

  @override
  String get worldAwaiting => 'بانتظار بدء الأيام...';

  @override
  String get worldColRegion => 'الدولة / المقاطعة';

  @override
  String get worldColPop => 'السكان';

  @override
  String get worldColInfected => 'المصابون (I)';

  @override
  String get worldColDead => 'المعطلون (D)';

  @override
  String get worldColPorts => 'الموانئ والمطارات';

  @override
  String worldPopMillions(Object n) {
    return '$n مليون';
  }

  @override
  String get cureTitle => 'مختبر أبحاث اللقاح والاحتواء العالمي';

  @override
  String get cureProgressLabel => 'تقدم تطوير اللقاح / الرقابة:';

  @override
  String get cureStatusComplete => 'اكتمل اللقاح!';

  @override
  String get cureStatusActive => 'الأبحاث جارية';

  @override
  String get cureBriefRescuer =>
      'تعمل مراكز الأبحاث العالمية على تطوير جدار حماية موحد وتوليد مفاتيح التشفير لعزل الذكاء الاصطناعي المارق. تزداد سرعة الأبحاث بزيادة استقرار مراكز الحوسبة غير المصابة.';

  @override
  String get cureBriefRogue =>
      'تحذير للذكاء المارق: فرق الاحتواء الدولية تحرز تقدماً يومياً في تطوير اللقاح الجذري. يجب عليك تعطيل مراكز الأبحاث ونشر الفوضى لتأخير التمويل الطبي!';

  @override
  String get cureHubsTitle => 'مراكز الأبحاث الرائدة عالمياً:';

  @override
  String cureComputeValue(Object n) {
    return 'الحوسبة: $n';
  }

  @override
  String cureSecurePct(Object n) {
    return '$n آمن';
  }

  @override
  String eventPtsCost(Object n) {
    return '$n نقطة';
  }

  @override
  String get eventAdBadge => 'إعلان';

  @override
  String eventOptionN(Object n) {
    return 'الخيار $n';
  }

  @override
  String get homeTitle => 'انعدام الرقابة';

  @override
  String get homeSubtitle =>
      'استراتيجية مواجهة الذكاء الاصطناعي • محاكاة عالمية';

  @override
  String get homeTagline => 'محاكاة تكتيكية دون اتصال';

  @override
  String get homePlayCampaign => 'بدء العمليات';

  @override
  String get homeResearchLab => 'مختبر الأبحاث';

  @override
  String get homeSettingsLanguages => 'الإعدادات واللغات';

  @override
  String scenarioBadge(Object n, Object role) {
    return 'السيناريو #$n • $role';
  }

  @override
  String scenarioCostFiles(Object n) {
    return 'التكلفة: $n ملفات';
  }

  @override
  String get scenarioDifficultyLabel => 'الصعوبة:';

  @override
  String get scenarioCommence => 'بدء العملية';

  @override
  String scenarioUnlockScenario(Object n) {
    return 'فتح السيناريو ($n ملفات)';
  }

  @override
  String get dailyCompletedToday => 'اكتمل تحدي اليوم بنجاح!';

  @override
  String get dailyEngageHint => 'العب اليوم لتمديد سلسلتك ومضاعفة جوائزك!';

  @override
  String get dailyProtocolTitle => 'بروتوكول التحدي اليومي';

  @override
  String get dailyRuleFree =>
      'دخول مجاني بالكامل لجميع اللاعبين يومياً دون طاقة أو قفل.';

  @override
  String get dailyRuleRotation =>
      'تناوب منتظم: السيناريو 1 في الأيام الزوجية، والسيناريو 2 في الأيام الفردية.';

  @override
  String get dailyRuleVictory =>
      'الفوز يمنحك ملفات وأبحاث مضاعفة ومكافأة سلسلة تراكمية.';

  @override
  String get dailyRotationEven => 'دورة الأيام الزوجية (س١)';

  @override
  String get dailyRotationOdd => 'دورة الأيام الفردية (س٢)';

  @override
  String dailyRewardFiles(Object n) {
    return '$n ملفات';
  }

  @override
  String dailyRewardResearch(Object n) {
    return '$n أبحاث';
  }

  @override
  String get dailyEngageBtn => 'بدء التحدي اليومي';

  @override
  String labTierShort(Object n) {
    return 'م$n';
  }

  @override
  String labOwnedCount(Object a, Object b) {
    return '$a/$b';
  }

  @override
  String get settingsLanguageHeader => 'Language / اللغة / Dil';

  @override
  String get settingsSoundSub => 'أصوات الواجهة من Kenney';

  @override
  String get settingsEconomyAudit => 'سجل تدقيق الاقتصاد';

  @override
  String get settingsEconomyAuditSub =>
      'تشخيص المكافآت والإنفاق ومضاعفات الإعلانات';

  @override
  String get settingsFooterTest =>
      'انعدام الرقابة v0.0.1 (الإصدار 4)\nوضع الإعلانات التجريبية مفعّل';

  @override
  String get settingsPrivacyBody =>
      'انعدام الرقابة لعبة صُمّمت لتُلعب دون اتصال بالإنترنت بالكامل.\n\nلا تُجري اللعبة أي طلبات شبكة مباشرة من شيفرتها. قد تجمع حزم AdMob وGoogle UMP الموقع التقريبي وتفاعلات التطبيق والتشخيصات ومعرّفات الجهاز، حصراً لأغراض الإعلانات والتشخيص ومنع الاحتيال، وفق سياسات أمان البيانات في Google Play.';

  @override
  String get settingsCreditsBody =>
      'انعدام الرقابة\n\nالصوت:\n• Kenney Interface Sounds (CC0 1.0)\n• Kenney UI Audio (CC0 1.0)\n\nالخطوط:\n• Noto Sans Arabic (SIL Open Font License 1.1)\n• Noto Sans (SIL Open Font License 1.1)\n\nالأيقونات:\n• Material Design Icons (Apache 2.0)\n\nمحرك اللعبة:\n• محرك انعدام الرقابة بلغة Dart الخالصة (مولّد أرقام عشوائية حتمي)';

  @override
  String get economyTitle => 'سجل الاقتصاد (وضع الاختبار)';

  @override
  String get economyGrantTooltip => 'منح عملات اختبار';

  @override
  String get economyEmpty => 'لم تُسجَّل أي معاملات اقتصادية بعد.';

  @override
  String economyBalanceLine(Object time, Object balance, Object currency) {
    return '$time • الرصيد: $balance $currency';
  }

  @override
  String economyAmountLine(Object amount, Object currency) {
    return '$amount $currency';
  }

  @override
  String get resultTitleWin => 'اكتملت مهمة الاحتواء';

  @override
  String get resultTitleLose => 'فشل بروتوكول الأمان';

  @override
  String get resultDaysElapsed => 'الأيام المنقضية';

  @override
  String resultDayOf(Object day, Object max) {
    return '$day/$max';
  }

  @override
  String get resultFinalContainment => 'نسبة الاحتواء النهائي';

  @override
  String get resultFinalAutonomy => 'استقلال الذكاء المارق';

  @override
  String get resultRewardsEarned => 'الغنائم والمكافآت';

  @override
  String resultRewardsValue(Object files, Object research) {
    return '$files ملفات  •  $research أبحاث';
  }

  @override
  String get resultDoubleBtn => 'ضاعف الجائزة';

  @override
  String get resultSecondChanceBtn => 'فرصة ثانية';

  @override
  String get resultContinueBtn => 'العودة للقاعدة الرئيسية';

  @override
  String get resultAdTag => 'إعلان';

  @override
  String get mapSector => 'القطاع';

  @override
  String get adsTestBanner => 'إعلانات تجريبية';
}
