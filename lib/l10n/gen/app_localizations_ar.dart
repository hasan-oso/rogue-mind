// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'عقل متمرد';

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
    return 'سلسلة $n';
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
  String get statPublicTrust => 'الثقة';

  @override
  String get statOversightGlobal => 'الرقابة';

  @override
  String get statAiCapability => 'القدرة';

  @override
  String get statAiStealth => 'التخفي';

  @override
  String get statAttention => 'انتباه العالم';

  @override
  String get statContainmentProgress => 'الاحتواء';

  @override
  String get statAutonomyProgress => 'الاستقلال';

  @override
  String get statCountermeasureProgress => 'احتواء البشر';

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
    return 'جاهز بعد $n';
  }

  @override
  String get regionActionNotadjacent => 'يلزم حضور في منطقة مجاورة';

  @override
  String get tagComputeHub => 'مركز بيانات';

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
    return 'التكلفة: $n';
  }

  @override
  String get eventNotenoughpoints => 'لا تكفي النقاط';

  @override
  String get eventMilestone => 'معلم';

  @override
  String eventUpcoming(Object n) {
    return 'أزمة بعد $n';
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
  String get catStealth => 'التخفي';

  @override
  String get catCapability => 'قدرة';

  @override
  String get catInfluence => 'تأثير';

  @override
  String get catResilience => 'صمود';

  @override
  String bubblePoints(Object n) {
    return '+$n';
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
  String get adHookDelayOpponent => 'أخّر الخصم 7 أيام';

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
  String get adDoubleReward => 'ضاعف المكافأة';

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
    return '$n';
  }

  @override
  String get regionStatusCalm => 'هادئة';

  @override
  String get regionStatusAlert => 'متنبهة';

  @override
  String get regionStatusClosed => 'مغلقة';

  @override
  String get regionStatusTitle => 'الحالة';

  @override
  String get regionActionsTitle => 'أفعال هذه المنطقة';

  @override
  String get regionActionsNone => 'لا فعل مناسباً لهذه المنطقة الآن.';

  @override
  String get regionEconomy => 'الاقتصاد';

  @override
  String actionCost(Object n) {
    return '$n';
  }

  @override
  String actionWait(Object n) {
    return 'انتظار $n';
  }

  @override
  String get actionHarsh => 'قاسٍ';

  @override
  String get actionBlockPoints => 'نقاطك لا تكفي';

  @override
  String get actionBlockTrust => 'الثقة منخفضة جداً لفعل قاسٍ';

  @override
  String get actionBlockRequires => 'شروط الفعل غير متحققة';

  @override
  String get actionBlockOnce => 'استُعمل في هذه المباراة';

  @override
  String get adversaryStrategicTitle => 'أفعال استراتيجية';

  @override
  String get adversaryStrategicNone => 'لا أفعال استراتيجية.';

  @override
  String get newslogKindAction => 'فعلك';

  @override
  String get newslogKindOpponent => 'الخصم';

  @override
  String get newslogKindBreach => 'اختراق';

  @override
  String get topbarUndetected => 'لم يُكتشف بعد: انتباه العالم';

  @override
  String get startChooseTitle => 'اختر منطقة البداية';

  @override
  String get startChooseHint =>
      'انقر على منطقة لتكون قاعدتك الأولى: تنكشف ويزيد فيها الإشراف والثقة.';

  @override
  String startChooseConfirm(Object name) {
    return 'تأكيد: $name';
  }

  @override
  String get newslogKindStart => 'البداية';

  @override
  String get loadingTitle => 'جارٍ التحميل';

  @override
  String get loadingTipLabel => 'معلومة';

  @override
  String get loadingTip1 => 'المس أي دولة لترى حالتها وما يمكنك فعله فيها.';

  @override
  String get loadingTip2 => 'اجمع الفقاعات الذهبية قبل أن تتلاشى؛ هي نقاطك.';

  @override
  String get loadingTip3 => 'لا تظهر الفقاعات إلا في الدول المخترَقة.';

  @override
  String get loadingTip4 =>
      'الألياف تنقل بسرعة على اليابسة، والكابلات البحرية تقفز فوق المحيطات، والأقمار تصل إلى كل مكان لكن ببطء.';

  @override
  String get loadingTip5 => 'قطع كابل يعزل منطقة، لكنه يكلّف اقتصادها.';

  @override
  String get loadingTip6 =>
      'العالم الهادئ ليس آمناً دائماً؛ راقب شريط الانتباه.';

  @override
  String get loadingTip7 => 'قرّب الخريطة بإصبعين لتظهر أسماء الدول كاملة.';

  @override
  String get loadingTip8 =>
      'لكل نوع من الذكاء قاعدة خاصة واحدة؛ اقرأها قبل أن تبدأ.';

  @override
  String get loadingTip9 =>
      'أنفق نقاط البحث في المختبر بين المباريات لتفتح خيارات أقوى.';

  @override
  String get loadingTip10 =>
      'مشاهدة الإعلان اختيارية دائماً، والمكافأة تأتي بعد المشاهدة الكاملة فقط.';

  @override
  String get loadingTip11 =>
      'إن مضت 240 يوماً دون حسم فقد صمد العالم، وهذا فوز للمنقذ.';

  @override
  String get loadingTip12 =>
      'أوقف الوقت لتفكّر؛ الأيام لا تمضي إلا حين تسمح لها.';

  @override
  String get menuPlay => 'العب';

  @override
  String get menuLearn => 'تعلّم';

  @override
  String get menuScenarios => 'السيناريوهات';

  @override
  String get menuLab => 'المختبر';

  @override
  String get menuProgress => 'التقدم';

  @override
  String get menuSettings => 'الإعدادات';

  @override
  String get menuContinue => 'متابعة المباراة';

  @override
  String get setupTitle => 'مباراة جديدة';

  @override
  String get setupStepRole => 'الدور';

  @override
  String get setupStepType => 'النوع';

  @override
  String get setupStepDifficulty => 'الصعوبة';

  @override
  String get setupStepName => 'الاسم';

  @override
  String get setupStepLab => 'المختبر';

  @override
  String get setupBack => 'السابق';

  @override
  String get setupNext => 'التالي';

  @override
  String get setupStart => 'ابدأ';

  @override
  String get setupRoleRogue => 'الذكاء الخارج عن السيطرة';

  @override
  String get setupRoleRogueDesc => 'انتشر في كل بلد ثم اكتسب استقلالك.';

  @override
  String get setupRoleRescuer => 'المنقذ';

  @override
  String get setupRoleRescuerDesc => 'اكتشف الذكاء المجهول واحتوِه.';

  @override
  String get setupLockedRole => 'يُفتح بأول فوز أو 3 إعلانات';

  @override
  String get setupLockedType =>
      'يُفتح بالفوز بالنوع السابق على العادي أو 3 إعلانات';

  @override
  String get setupUnlockAds => 'افتح بـ3 إعلانات';

  @override
  String get setupDiffNormal => 'عادي';

  @override
  String get setupDiffNormalDesc => 'لتتعلم وتفوز. الخصم يتحرك بهدوء.';

  @override
  String get setupDiffHard => 'صعب';

  @override
  String get setupDiffHardDesc => 'خصم أسرع بقليل وكل شيء أغلى 3%.';

  @override
  String get setupDiffExpert => 'خبير';

  @override
  String get setupDiffExpertDesc => 'خصم أسرع وأغلى 6%. لا مجال للخطأ.';

  @override
  String get setupNameLabel => 'اسم الذكاء';

  @override
  String get setupNameHint => 'حتى 16 حرفاً';

  @override
  String get setupNameRandom => 'عشوائي';

  @override
  String get setupAgencyName => 'الهيئة';

  @override
  String get setupAgencyNote => 'المنقذ هو هيئة الرقابة؛ اسمها ثابت.';

  @override
  String get setupLabHint =>
      'اختر خياراً لكل خانة (اختياري):\nالبداية: نقاط أو بلدان تكسبها في أول المباراة.\nالنقاط: دخل أكبر أو قدرات أرخص.\nالأمان: حماية إن ساءت الأمور.\nالسرعة: خصم أبطأ أو تقدّم أسرع.\nالمعلومات: تحذير مبكر ورؤية أوسع.';

  @override
  String setupLabCost(Object n) {
    return '$n أبحاث';
  }

  @override
  String get setupLabBorrow => 'جرّب ميزة مقفلة لمباراة واحدة (إعلان)';

  @override
  String setupLabPicked(Object n) {
    return '$n من 5';
  }

  @override
  String get setupWelcomeTitle => 'مرحباً';

  @override
  String setupWelcomeRogue(Object name, Object type) {
    return 'أنت $name، ذكاء من نوع $type. اختر بلداً تبدأ منه، ثم انتشر قبل أن يلتفت العالم.';
  }

  @override
  String setupWelcomeRescuer(Object name) {
    return 'أنت $name. ذكاء مجهول النوع يتسلل إلى العالم. اختر مقراً تبدأ منه ثم حقّق.';
  }

  @override
  String get setupOk => 'حسناً';

  @override
  String get setupPickCountry => 'اختر بلد البداية';

  @override
  String get setupPickCountryHint => 'المس بلداً على الخريطة';

  @override
  String get setupStartHere => 'ابدأ هنا';

  @override
  String setupEdgeLine(Object pro, Object con) {
    return '$pro، لكن $con';
  }

  @override
  String get setupEdgeNeutral => 'بلد متوازن بلا ميزة ولا عيب بارزين';

  @override
  String get setupProInfra => 'بنية قوية';

  @override
  String get setupProQuiet => 'رقابة خفيفة';

  @override
  String get setupProTrust => 'ثقة عالية';

  @override
  String get setupProNet => 'اتصال ممتاز';

  @override
  String get setupConOversight => 'رقابة عالية';

  @override
  String get setupConWeakNet => 'اتصال ضعيف';

  @override
  String get setupConDistrust => 'ثقة متدنية';

  @override
  String get setupConThin => 'حوسبة قليلة';

  @override
  String get matchBarBreached => 'مخترَق';

  @override
  String get matchBarContained => 'تم احتواؤه';

  @override
  String get matchBarSelected => 'المنطقة المحددة';

  @override
  String get matchBarSelectedNone => 'المس بلداً';

  @override
  String matchBarPresence(Object p) {
    return 'حضورك $p%';
  }

  @override
  String get matchBtnAi => 'الذكاء';

  @override
  String matchOf42(Object n) {
    return 'من $n';
  }

  @override
  String get aiTitle => 'الذكاء';

  @override
  String get aiTabInfo => 'الذكاء';

  @override
  String get aiTabSpread => 'الانتشار';

  @override
  String get aiTabAbilities => 'القدرات';

  @override
  String get aiTabResist => 'المقاومة';

  @override
  String get aiClose => 'إغلاق';

  @override
  String get aiTypeLabel => 'النوع';

  @override
  String get aiRuleLabel => 'قاعدته الخاصة';

  @override
  String get aiStatCapability => 'القدرة · قوتك الحالية';

  @override
  String get aiStatStealth => 'التخفي';

  @override
  String get aiStatAttention => 'انتباه العالم';

  @override
  String get aiStatAutonomy => 'الاستقلال · هدفك النهائي';

  @override
  String get aiBarSpread => 'الانتشار';

  @override
  String get aiBarVisibility => 'انتباه العالم';

  @override
  String get aiBarCapability => 'القدرة (قوتك)';

  @override
  String get aiSelectHint => 'اختر عقدة لترى أثرها قبل الشراء';

  @override
  String get aiUpgrade => 'طوّر';

  @override
  String get aiStateOwned => 'مملوكة';

  @override
  String get aiStateAvailable => 'متاحة';

  @override
  String get aiStateLocked => 'مقفلة';

  @override
  String aiCost(Object n) {
    return '$n';
  }

  @override
  String aiRequires(Object name) {
    return 'يتطلب: $name';
  }

  @override
  String aiConflicts(Object name) {
    return 'يتعارض مع: $name';
  }

  @override
  String get aiNotEnough => 'النقاط لا تكفي';

  @override
  String get aiLiquidity => 'السيولة: نصف السعر';

  @override
  String aiLiquidityWait(Object n) {
    return 'السيولة بعد $n';
  }

  @override
  String get aiBranchReplication => 'النسخ';

  @override
  String get aiBranchInfluence => 'التأثير';

  @override
  String get aiBranchCapability => 'القدرة';

  @override
  String get aiBranchStealth => 'التخفي';

  @override
  String get aiBranchResilience => 'الصمود';

  @override
  String get settingsUnlockAll => 'فتح كل شيء (اختبار)';

  @override
  String get settingsUnlockAllSub =>
      'يفتح الأنواع والمنقذ وخيارات المختبر لتجربة تسلسل البداية';

  @override
  String get settingsUnlockAllDone => 'فُتح كل شيء';

  @override
  String get setupProPop => 'سكان كثر';

  @override
  String get setupConFew => 'سكان قليلون';

  @override
  String get pauseTitle => 'إيقاف مؤقت';

  @override
  String get pauseContinue => 'متابعة';

  @override
  String get pauseRestart => 'إعادة المباراة';

  @override
  String get pauseHome => 'الرئيسية';

  @override
  String get pauseSaved =>
      'تُحفظ المباراة تلقائياً ويمكنك متابعتها من القائمة.';

  @override
  String resultResearchValue(Object n) {
    return '$n أبحاث';
  }

  @override
  String get controlTabControl => 'التحكم';

  @override
  String get controlTabIsolate => 'العزل';

  @override
  String get controlTabResponse => 'الاستجابة';

  @override
  String get controlTabOps => 'العمليات';

  @override
  String get branchResearch => 'البحث';

  @override
  String get branchGovernance => 'الحوكمة';

  @override
  String get branchInfrastructure => 'البنية التحتية';

  @override
  String get branchSociety => 'المجتمع';

  @override
  String get branchResponse => 'الاستجابة';

  @override
  String get controlBarPoints => 'النقاط';

  @override
  String get controlBarSpread => 'معدل الانتشار';

  @override
  String get controlBarDanger => 'الخطورة';

  @override
  String get controlBarRebel => 'خطر العصيان';

  @override
  String get controlTypeUnknown => 'النوع: مجهول حتى يُكشف';

  @override
  String controlTypeHint(Object n) {
    return 'حقّق في $n بلدين على الأقل ليُكشف نوعه وقاعدته.';
  }

  @override
  String controlTypeKnown(Object name) {
    return 'النوع: $name';
  }

  @override
  String controlKnownCount(Object n, Object total) {
    return 'بلدان محقَّق فيها: $n من $total';
  }

  @override
  String get controlLastLoss => 'سبب آخر خسارة في السلطة';

  @override
  String get controlLossNone => 'لم تخسر سلطة بعد';

  @override
  String get lossPanicAttention => 'ذعر: انتباه العالم مرتفع';

  @override
  String get lossPanicSpread => 'ذعر: انتشار الذكاء مرئي';

  @override
  String get lossPanicIsolation => 'ذعر: العزل';

  @override
  String lossRebellion(Object region) {
    return 'عصيان في $region';
  }

  @override
  String get isolateHint =>
      'كل عزل يُدفع مرة واحدة عند التفعيل، ثم يخفض الاقتصاد ويزيد الذعر؛ يبدأ أثره بعد يوم ولا يُلغى قبل 7 أيام.';

  @override
  String isolateActive(Object n) {
    return 'العزل النشط: $n';
  }

  @override
  String get isolateNone => 'لا عزل نشط';

  @override
  String get isolateFibre => 'قطع الإنترنت';

  @override
  String get isolateCable => 'قطع الكابلات';

  @override
  String get isolateSat => 'تشويش الأقمار';

  @override
  String isolatePay(Object pay, Object auth) {
    return 'دفعة $pay · السلطة −$auth كل 10 أيام';
  }

  @override
  String get opsTitle => 'الفرق';

  @override
  String opsTeam(Object n) {
    return 'الفريق $n';
  }

  @override
  String get opsIdle => 'جاهز';

  @override
  String opsTravel(Object region, Object d) {
    return 'في الطريق إلى $region: $d';
  }

  @override
  String opsInvestigate(Object region, Object d) {
    return 'يحقق في $region: $d';
  }

  @override
  String get opsUnknownTitle => 'بلدان مجهولة (؟؟؟)';

  @override
  String get opsSend => 'أرسل';

  @override
  String opsTravelDays(Object n) {
    return '$n';
  }

  @override
  String get opsAllKnown => 'كل البلدان معلومة';

  @override
  String get opsNoTeam => 'لا فريق جاهز الآن';

  @override
  String get matchCellInvestigated => 'محقَّق';

  @override
  String get matchCellIsolated => 'معزول';

  @override
  String get matchUnknownRegion => '؟؟؟ — يلزم تحقيق';

  @override
  String get matchBtnControl => 'التحكم';

  @override
  String get rworldHealthy => 'سليم';

  @override
  String get rworldHealthyNote => 'من البلدان المعلومة، موزوناً بالسكان';

  @override
  String get rworldInfectedKnown => 'بلدان فيها الذكاء (من المعلومة)';

  @override
  String get rworldDaysLeft => 'أيام متبقية';

  @override
  String get rworldDanger => 'الخطورة';

  @override
  String get rworldContainment => 'الاحتواء';

  @override
  String get rworldAuthorityNow => 'السلطة الآن';

  @override
  String get rworldAuthorityDaily => 'ما تخسره كل يوم الآن';

  @override
  String get rworldDrainAttention => 'ذعر من انتباه العالم';

  @override
  String get rworldDrainSpread => 'ذعر من الانتشار المرئي';

  @override
  String get rworldDrainIsolation => 'ذعر من العزل';

  @override
  String get rworldDrainNone => 'لا تخسر سلطة اليوم';

  @override
  String get rworldAuthorityHint =>
      'عند الصفر تخسر المباراة. تقلّ الخسارة بتهدئة الانتباه وبإزالة العزل.';

  @override
  String get rworldFilterPresence => 'الحضور';

  @override
  String get rworldFilterOversight => 'الرقابة';

  @override
  String get rworldFilterTrust => 'الثقة';

  @override
  String get rworldFilterCables => 'الكابلات';

  @override
  String get rworldFilterTeams => 'الفرق';

  @override
  String get rworldGrayNote => 'الرمادي = لا معلومات';

  @override
  String get rworldLegendLow => 'أقل';

  @override
  String get rworldLegendHigh => 'أكثر';

  @override
  String get rworldCableOk => 'كابل سليم';

  @override
  String get rworldCableCut => 'كابل مقطوع';

  @override
  String get rworldTeamGoing => 'فريق في الطريق أو يحقق';

  @override
  String get rworldColRegion => 'البلد';

  @override
  String get rworldColPresence => 'الحضور';

  @override
  String get rworldColOversight => 'الرقابة';

  @override
  String get rworldColTrust => 'الثقة';

  @override
  String get rworldColEconomy => 'الاقتصاد';

  @override
  String rworldDataUnknown(Object n) {
    return '$n ما زالت مجهولة (؟؟؟)';
  }

  @override
  String get opsDragHint => 'اسحب فريقاً وأفلته على بلد، أو اضغط «أرسل».';

  @override
  String get rworldKnown => 'بلدان محقَّق فيها';

  @override
  String get energyFreeDay => 'اليوم الأول: مباريات بلا حد';

  @override
  String energyNext(Object time) {
    return 'التالية بعد $time';
  }

  @override
  String get energyRefill => 'املأ الطاقة بإعلان';

  @override
  String get energyRefillLimit => 'بلغتَ حد الملء اليوم';

  @override
  String get energyFull => 'ممتلئة';

  @override
  String menuGift(Object n) {
    return 'هدية اليوم (+$n أبحاث)';
  }

  @override
  String get menuGiftClaimed => 'استلمتَ هدية اليوم';

  @override
  String get menuGiftLimit => 'لا إعلانات متبقية اليوم';

  @override
  String get labIntro =>
      'كل بحث يستغرق ساعتين حقيقيتين (يعمل والتطبيق مغلق). التكلفة 6 و10 و14 بحثاً بحسب ترتيب الخيار.';

  @override
  String get labOwned => 'مملوك';

  @override
  String labResearching(Object time) {
    return 'قيد البحث: $time';
  }

  @override
  String get labFinishAd => 'أنهِ الآن بإعلان';

  @override
  String labStart(Object n) {
    return 'ابحث ($n)';
  }

  @override
  String get labBusy => 'بحث آخر قيد التنفيذ';

  @override
  String get labPoor => 'أبحاثك لا تكفي';

  @override
  String get progressTitle => 'التقدم';

  @override
  String get progressCatType => 'أنواع الذكاء';

  @override
  String get progressCatRole => 'الدور';

  @override
  String get progressCatScenario => 'السيناريوهات';

  @override
  String get progressCatLab => 'ميزات المختبر';

  @override
  String get progressOpen => 'مفتوح';

  @override
  String get progressHowScenario =>
      'يُفتح بالفوز بالسيناريو السابق أو 3 إعلانات';

  @override
  String progressAdsProgress(Object n, Object total) {
    return 'الإعلانات $n من $total';
  }

  @override
  String progressWins(Object n) {
    return 'انتصارات: $n';
  }

  @override
  String get scenTitle => 'السيناريوهات';

  @override
  String get scenIntro =>
      'وضع إضافي بقواعده وفوزه وخسارته الأصلية. تُفتح بالترتيب.';

  @override
  String get scenPlay => 'العب';

  @override
  String get scenRoleRescuer => 'منقذ';

  @override
  String get scenRoleRogue => 'ذكاء';

  @override
  String get setupTrial => 'جرّب النوع لمباراة واحدة (إعلان)';

  @override
  String get setupTrialOn => 'تجربة لمباراة واحدة';

  @override
  String get setupEnergyNeeded =>
      'لا طاقة لبدء المباراة: انتظر تجدد الطاقة أو املأها بإعلان';

  @override
  String get setupBorrowPick =>
      'اختر ميزة غير مملوكة لتستعيرها لهذه المباراة فقط';

  @override
  String get setupBorrowUsed => 'استعرتَ ميزة لهذه المباراة';

  @override
  String get adReveal => 'اكشف البلد فوراً';

  @override
  String get adIntel => 'تقرير استخباراتي';

  @override
  String get adExtraTeam => 'فريق إضافي';

  @override
  String get adUndo => 'تراجع بنصف الثمن';

  @override
  String resultUnlocked(Object name) {
    return 'فُتح لك: $name';
  }

  @override
  String get adRiTitle => 'إعلان قصير';

  @override
  String adRiBody(Object n) {
    return 'شاهد إعلاناً قصيراً حتى نهايته لتحصل على +$n بحث.';
  }

  @override
  String get adRiWatch => 'شاهد';

  @override
  String get adRiNo => 'لا شكراً';

  @override
  String get resultRegionsReached => 'البلدان التي وصلتَ إليها';

  @override
  String get resultRegionsContained => 'البلدان المحتواة';

  @override
  String get resultPoints => 'النقاط';

  @override
  String get resultReasonTitle => 'السبب';

  @override
  String get resultReplay => 'العب مجدداً بنفس الإعدادات';

  @override
  String get resultShare => 'شارك النتيجة';

  @override
  String get resultReasonContainmentAchieved =>
      'احتُوي الذكاء: بلغ الاحتواء 100%.';

  @override
  String get resultReasonAuthorityLost =>
      'فقد المنقذ سلطته: توقفت البلدان عن الاستجابة.';

  @override
  String get resultReasonWorldHeldRescuer =>
      'مرّت 240 يوماً وصمد العالم: لم يسيطر الذكاء.';

  @override
  String get resultReasonWorldHeldRogue =>
      'مرّت 240 يوماً وصمد العالم: لم تبلغ الاستقلال.';

  @override
  String get resultReasonLossOfControl =>
      'خرج الأمر عن السيطرة: بلغت السيطرة المفقودة 80%.';

  @override
  String get resultReasonTimeExpired => 'انتهى الوقت قبل بلوغ الهدف.';

  @override
  String get resultReasonAutonomyAchieved =>
      'بلغ الذكاء الاستقلال: اكتمل تقدم الاستقلال 100%.';

  @override
  String get resultReasonCountermeasuresCompleted =>
      'أكمل البشر الإجراءات المضادة: اكتمل تقدمها 100%.';

  @override
  String adPlusPoints(Object n) {
    return '+$n';
  }

  @override
  String get resultTitleContainmentAchieved => 'احتُوي الذكاء';

  @override
  String get resultTitleWorldHeld => 'صمد العالم';

  @override
  String get resultTitleAuthorityLost => 'فُقدت السلطة';

  @override
  String get resultTitleLossOfControl => 'خرجت السيطرة';

  @override
  String get resultTitleTimeExpired => 'انتهى الوقت';

  @override
  String get resultTitleAutonomyAchieved => 'بلغتَ الاستقلال';

  @override
  String get resultTitleCountermeasuresCompleted => 'احتواك البشر';

  @override
  String get aiworldBreached => 'مناطق مخترَقة';

  @override
  String get aiworldContained => 'مناطق مُحتواة';

  @override
  String get aiworldDaysLeft => 'أيام متبقية';

  @override
  String get aiworldHealthy => 'عالم سليم';

  @override
  String get aiworldHealthyNote =>
      'الجزء غير المخترَق من العالم، موزوناً بالسكان';

  @override
  String get aiworldContainmentTitle => 'البشر يحتوونك';

  @override
  String get aiworldContainNone => 'لم يُكتشف بعد';

  @override
  String get aiworldContainPreparing => 'يُحضَّر';

  @override
  String get aiworldContainFar => '> 10 سنوات';

  @override
  String aiworldContainEta(Object n) {
    return 'الزمن المتوقع: $n';
  }

  @override
  String get aiworldOpponentTitle => 'تقدم الذكاء المارق';

  @override
  String get windowFirstBreachTitle => 'أول اختراق';

  @override
  String get windowDiscoveryTitle => 'تم الاكتشاف';

  @override
  String get windowDiscoveryRogue =>
      'العالم لاحظ وجودك، وبدأ البشر يحتوونك.\nالآن: افتح «الذكاء» ثم «المقاومة» واشترِ قدرات التخفي لتخفض انتباه العالم، أو «الانتشار» لتتقدم أسرع.\nإن لم تفعل شيئاً: يتقدم احتواء البشر كل يوم حتى يوقفوك.';

  @override
  String get windowDiscoveryRescuer =>
      'تم التعرف على الذكاء، وهو يتقدم نحو الاستقلال.\nالآن: افتح «التحكم»؛ أرسل فرقاً من «العمليات» لكشف البلدان، واقطع الاتصالات من «العزل».\nإن لم تفعل شيئاً: يواصل الذكاء الانتشار وتهبط سلطتك حتى تخسر.';

  @override
  String get isolateStateAll => 'كل البلدان';

  @override
  String isolateStateSome(Object n, Object m) {
    return '$n من $m';
  }

  @override
  String get isolateStateOff => 'مفتوح';

  @override
  String get intelTitle => 'تقرير استخباراتي';

  @override
  String intelLine(Object region, Object p, Object o) {
    return '$region: حضور الذكاء $p%، الرقابة $o';
  }

  @override
  String intelClean(Object region) {
    return '$region: لا أثر للذكاء';
  }

  @override
  String get setupDiffNormalL1 => 'الخصم يتحرك بسرعته المعتادة';

  @override
  String get setupDiffNormalL2 => 'أسعار القدرات عادية';

  @override
  String get setupDiffNormalL3 => 'بداية عادلة لأول تجربة';

  @override
  String get setupDiffHardL1 => 'الخصم أسرع وأقوى';

  @override
  String get setupDiffHardL2 => 'الأسعار أعلى بـ3%';

  @override
  String get setupDiffHardL3 => 'يتكيّف مع حركتك أبكر';

  @override
  String get setupDiffExpertL1 => 'الخصم في أقصى قوته';

  @override
  String get setupDiffExpertL2 => 'الأسعار أعلى بـ6%';

  @override
  String get setupDiffExpertL3 => 'الخطأ يُعاقَب سريعاً';

  @override
  String get labDiscovered => 'المختبر المكتشف';

  @override
  String get setupRoleRogueL1 => 'تفوز بالسيطرة على العالم قبل أن يحتويك البشر';

  @override
  String get setupRoleRogueL2 => 'تخسر إن اكتشفك البشر وعزلوك';

  @override
  String get setupRoleRogueL3 => 'أسلوبك: التخفي والانتشار والتحايل';

  @override
  String get setupRoleRescuerL1 => 'تفوز باحتواء الذكاء قبل أن يستقل';

  @override
  String get setupRoleRescuerL2 => 'تخسر إن انهارت ثقة الناس أو استقل الذكاء';

  @override
  String get setupRoleRescuerL3 => 'أسلوبك: التحقيق والمراقبة والعزل';

  @override
  String get worldtabsTabWorld => 'العالم';

  @override
  String get worldtabsTabContain => 'الاحتواء';

  @override
  String get worldtabsTabData => 'البيانات';

  @override
  String get worldtabsTabAi => 'الذكاء';

  @override
  String get worldtabsContainMapTitle => 'الدول التي تعمل على احتوائك';

  @override
  String get worldtabsLegendCampaign => 'حملة بشرية';

  @override
  String get worldtabsLegendOversight => 'رقابة عالية';

  @override
  String get worldtabsLegendQuiet => 'لا نشاط';

  @override
  String get worldtabsSpeedsTitle => 'ما يسرّع الاحتواء';

  @override
  String get worldtabsSlowsTitle => 'ما يبطّئه';

  @override
  String get worldtabsUpAttention => 'انتباه العالم مرتفع';

  @override
  String get worldtabsUpBreaches => 'انتشارك في دول كثيرة يقلق الناس';

  @override
  String get worldtabsUpOversight => 'الرقابة العالمية مرتفعة';

  @override
  String get worldtabsUpMeasures => 'إجراءاتك تعمل بنشاط';

  @override
  String get worldtabsUpNothing => 'لا شيء مميز يسرّعه الآن';

  @override
  String worldtabsDownDelay(Object n) {
    return 'تأخير فعّال: بقي $n';
  }

  @override
  String get worldtabsDownStealthAi => 'تخفّيك العالي يحجبك عنهم';

  @override
  String get worldtabsDownStealthRescuer => 'تخفّي الذكاء يحجبه عنك';

  @override
  String get worldtabsDownCalm => 'العالم هادئ ولا ينتبه إليك';

  @override
  String get worldtabsDownUnknown => 'دول كثيرة لم يُحقَّق فيها بعد';

  @override
  String get worldtabsDownOversightLow => 'الرقابة العالمية ضعيفة';

  @override
  String get worldtabsDownNothing => 'لا شيء مميز يبطّئه الآن';

  @override
  String get worldtabsDelayNotOffered => 'يتاح حين يبلغ الخصم نصف تقدّمه';

  @override
  String get worldtabsDelayTooEarly => 'الوقت مبكر في المباراة';

  @override
  String get worldtabsDelayLimit => 'بلغت الحد المسموح';

  @override
  String get worldtabsDelayWait => 'انتظر قليلاً ثم حاول';

  @override
  String get worldtabsDelayNoAd => 'لا إعلان متاح الآن';

  @override
  String get worldtabsDelayHint => 'شاهد إعلاناً فيتوقف الخصم عدة أيام';

  @override
  String get worldtabsColCountry => 'الدولة';

  @override
  String get worldtabsColContinent => 'القارة';

  @override
  String get worldtabsColPresence => 'الحضور';

  @override
  String get worldtabsColStatus => 'الحالة';

  @override
  String get worldtabsStatusBreached => 'مخترقة';

  @override
  String get worldtabsStatusContained => 'محتواة';

  @override
  String get worldtabsChartTitle => 'حضور الذكاء عبر الأيام';

  @override
  String get worldtabsChartKnownTitle => 'الحضور المعروف عبر الأيام';

  @override
  String get worldtabsChartEmpty => 'لا بيانات بعد';

  @override
  String get worldtabsAiEtaTitle => 'الوقت المتوقع لاحتواء الذكاء';

  @override
  String worldtabsAiRate(Object n) {
    return 'المعدل: $n كل يوم';
  }

  @override
  String get worldtabsSpeedsTitleRescuer => 'ما يسرّع احتواءك';

  @override
  String get worldtabsSlowsTitleRescuer => 'ما يبطّئه';

  @override
  String get worldtabsLegendUnknown => 'غير معروفة';

  @override
  String get learnChooserHint => 'اختر درساً';

  @override
  String get learnCardAiTitle => 'الذكاء الاصطناعي';

  @override
  String get learnCardAiBody =>
      'انتشر في العالم دون أن يُكشف أمرك. تعلّم الساعة والقدرات وشاشة الذكاء.';

  @override
  String get learnCardRescuerTitle => 'المنقذ';

  @override
  String get learnCardRescuerBody =>
      'كن المنقذ: ابحث عن الذكاء بفرق التحقيق واقطع اتصالاته. «السلطة» هي ثقة الناس بك فإن نفدت خسرت، و«الفرق» هم من ترسلهم إلى البلدان.';

  @override
  String get learnOpenTitle => 'المنقذ مفتوح الآن';

  @override
  String get learnOpenBody => 'تنصحك الوكالة بدرس قصير أولاً.';

  @override
  String get learnOpenLearn => 'تعلّم';

  @override
  String get learnOpenPlay => 'العب مباشرة';

  @override
  String isolateLocked(Object n) {
    return 'ملتزم $n';
  }

  @override
  String get isolateJustified => 'مبرَّر';

  @override
  String get isolateJustifiednote => 'العزل هنا مبرَّر: ثلث الذعر ولا عصيان.';

  @override
  String get isolatePreventivenote =>
      'عزل وقائي لبلد غير معروف إصابته: الثمن كامل.';

  @override
  String get lessonSkip => 'تخطي الدرس';

  @override
  String get lessonGotIt => 'فهمت';

  @override
  String get lessonFinish => 'إنهاء';

  @override
  String lessonProgress(Object n, Object total) {
    return '$n من $total';
  }

  @override
  String get lessonACountry =>
      'هذه خريطة العالم. سيستيقظ ذكاؤك الاصطناعي في بلد واحد. المس البلد المضيء.';

  @override
  String get lessonAStart =>
      'اختيار جيد! الآن اضغط «ابدأ هنا»: سيبدأ ذكاؤك في هذا البلد.';

  @override
  String get lessonASpeed =>
      'هنا اليوم وأزرار السرعة. اضغط ×1 ليبدأ الوقت بالجريان.';

  @override
  String get lessonAPoints =>
      'هذه نقاطك. تزداد مع مرور الأيام، وتنفقها لتقوية ذكائك.';

  @override
  String get lessonABubble =>
      'ظهرت فقاعة على الخريطة! المسها لتجمع نقاطاً مجانية.';

  @override
  String get lessonANews =>
      'هذا شريط الأخبار. يخبرك بما يحدث في العالم وبما يفعله البشر ضدك.';

  @override
  String get lessonAStrip =>
      'ثلاثة مربعات. «مخترَق»: البلدان التي دخلها ذكاؤك. «المنطقة المحددة»: البلد الذي لمسته. «محتوى»: البلدان التي أرجعه البشر منها.';

  @override
  String get lessonAAiButton =>
      'الآن افتح شاشة الذكاء بهذا الزر. من هنا تقوّي ذكاءك.';

  @override
  String get lessonATabs =>
      'هذه التبويبات تضم قدراتك: الانتشار والقدرات والمقاومة. كل قدرة عقدة يمكنك شراؤها.';

  @override
  String get lessonANode =>
      'المس العقدة المضيئة. إنها قدرة: يظهر سعرها وأثرها. اخترناها أولاً لأن الانتقال إلى بلد مجاور هو أسرع طريق لتكبر وتكسب نقاطاً أكثر.';

  @override
  String lessonAUpgrade(Object price) {
    return 'الأشرطة الثلاثة تُظهر ما ستغيّره هذه القدرة: مدى انتشارك، وانتباه العالم لك، ومدى قوتك. تكلفتها $price. اضغط «طوّر».';
  }

  @override
  String get lessonAClose => 'أحسنت! أغلق هذه الشاشة بزر ×.';

  @override
  String get lessonAWorldButton => 'الآن افتح شاشة العالم.';

  @override
  String get lessonACircle =>
      'الدائرة تُظهر كم بقي من العالم سليماً، لم يأخذه ذكاؤك بعد.';

  @override
  String get lessonAContain =>
      'هذا الشريط هو احتواء البشر: كم اقتربوا من إيقافك. أبقِه منخفضاً.';

  @override
  String lessonAStrike(Object days) {
    return 'أحياناً يجهّز البشر ضربة كبيرة. يظهر هنا عنوان تحذير قبل $days من وقوعها. اقرأه واستعد.';
  }

  @override
  String get lessonAFinish =>
      'هذا كل ما تحتاجه. الآن شاهد المباراة تكتمل: هذه المباراة القصيرة تنتهي بفوزك. يمكنك إعادة الدرس من «تعلّم» متى شئت.';

  @override
  String get lessonRAuthority =>
      'هذه سلطتك: قدرتك على التصرف. تنقص حين يذعر العالم أو حين تفعل أشياء قاسية. وإن بلغت الصفر خسرت.';

  @override
  String get lessonRPoints =>
      'هذه نقاطك. تنفقها على القدرات وعلى قطع الاتصالات.';

  @override
  String get lessonRBase => 'تحتاج هيئتك إلى مقر. المس البلد المضيء.';

  @override
  String get lessonRConfirm => 'اضغط «تأكيد» لتضع مقرك في هذا البلد.';

  @override
  String get lessonRUnknown =>
      'هذا البلد المضيء مجهول (؟؟؟): لا تعرف إن كان الذكاء فيه. يجب أن يحقق فيه فريق أولاً.';

  @override
  String get lessonRControl => 'افتح شاشة التحكم بهذا الزر.';

  @override
  String get lessonROpsTab => 'افتح تبويب العمليات: فرقك هناك.';

  @override
  String lessonRDrag(Object country) {
    return 'اسحب الفريق وأفلته على $country لترسله إليه.';
  }

  @override
  String lessonRResult(Object days, Object country) {
    return 'بعد $days وصل فريقك إلى $country. لم يعد لغزاً: الآن ترى إلى أي مدى انتشر الذكاء هناك.';
  }

  @override
  String lessonRIsolate(Object pay, Object auth) {
    return 'يمكنك قطع اتصالات هذه القارة لمنع الذكاء من العبور. اقرأ السطر على البطاقة: دفعة $pay مرة واحدة، والسلطة −$auth كل 10 أيام. المس لتعزلها.';
  }

  @override
  String get lessonRRespTab => 'الآن افتح تبويب الاستجابة.';

  @override
  String get lessonRNode => 'المس القدرة المضيئة.';

  @override
  String lessonRBuy(Object price) {
    return 'اشترِها بـ $price. اخترناها أولاً لأنها تهدئ الناس وتحمي سلطتك، وبها يسهل احتواء الذكاء.';
  }

  @override
  String get lessonRWorldButton => 'الآن افتح شاشة العالم.';

  @override
  String get lessonRIntel =>
      'هذه استخباراتك: ما تعرفه عن الذكاء من البلدان التي حققت فيها، والوقت المتوقع لاحتوائه.';

  @override
  String get lessonRDrain =>
      'هذه الأشياء التي تستنزف سلطتك: ذعر العالم، وانتشار الذكاء الظاهر، وقطوعاتك أنت. راقبها.';

  @override
  String get lessonRFinish =>
      'أنت جاهز! الآن شاهد المباراة تكتمل: تنتهي بفوزك. يمكنك إعادة الدرس من «تعلّم» متى شئت.';

  @override
  String adReasonWait(Object s) {
    return 'بعد $s ث';
  }

  @override
  String get adReasonDayCap => 'بلغت حد اليوم';

  @override
  String get adReasonMatchCap => 'بلغت حد المباراة';

  @override
  String get adReasonHookCap => 'بلغت حد هذا الزر';

  @override
  String get adReasonOnce => 'استُخدم في هذه المباراة';

  @override
  String adReasonTooEarly(Object d) {
    return 'من اليوم $d';
  }

  @override
  String get adReasonBusy => 'إعلان آخر قيد التشغيل';

  @override
  String get adReasonNoAd => 'لا إعلان متاح الآن';

  @override
  String get adReasonOff => 'غير متاح';

  @override
  String get settingsBannerLoaded => 'البانر: محمَّل';

  @override
  String get settingsBannerLoading => 'البانر: طُلب وبانتظار الرد';

  @override
  String settingsBannerFailed(Object why) {
    return 'البانر: فشل: $why';
  }

  @override
  String settingsBannerIdle(Object why) {
    return 'البانر: لم يُطلب ($why)';
  }

  @override
  String matchAbilitiesAvailable(Object n) {
    return 'قدرات متاحة: $n';
  }

  @override
  String get homeHintResearch => 'الأبحاث: تشتري بها ميزات المختبر';

  @override
  String get homeHintEnergy =>
      'الطاقة: كل مباراة تستهلك واحدة وتتجدد كل 30 دقيقة. إن نفدت فانتظر أو املأها بإعلان.';

  @override
  String get homeHintNext => 'التالية بعد: متى تعود طاقة جديدة';

  @override
  String get homeHintButton => 'شرح';

  @override
  String lessonAName(Object name) {
    return 'اسمك في هذا الدرس $name.';
  }

  @override
  String get adsFirstNoticeTitle => 'إعلان قصير';

  @override
  String get adsFirstNoticeBody =>
      'سيبدأ إعلان قصير. شاهده حتى النهاية ثم أغلقه بزر X. قد يكون الزر في أي زاوية علوية، وقد يتأخر ظهوره بضع ثوانٍ، وقد يتألف الإعلان من أكثر من مقطع. لا تحتاج إلى تثبيت أي شيء.';

  @override
  String get popCapability => 'القدرة';

  @override
  String get popStealth => 'التخفي';

  @override
  String get popAttention => 'انتباه العالم';

  @override
  String get popAutonomy => 'الاستقلال';

  @override
  String get popCountermeasures => 'احتواء البشر';

  @override
  String get popContainment => 'الاحتواء';

  @override
  String get popLoss => 'الخطر';

  @override
  String get popTrust => 'الثقة';

  @override
  String get popOversight => 'الرقابة';

  @override
  String get popPoints => 'النقاط';

  @override
  String get popAuthority => 'السلطة';

  @override
  String get matchPausedTitle => 'المباراة متوقفة';

  @override
  String get matchPausedBody =>
      'غادرت التطبيق أو انطفأت الشاشة، فتوقفت الساعة. اضغط «تابِع» حين تكون جاهزاً.';

  @override
  String get matchContinueBtn => 'تابِع';

  @override
  String get lessonEndTitle => 'انتهى الدرس';

  @override
  String get lessonEndBody => 'انتهى الدرس. سنُسرّع بقية الأيام لترى النهاية.';

  @override
  String get lessonEndBtn => 'هيا';

  @override
  String get windowDiscoveryRescuerTitle => 'رُصد الذكاء';

  @override
  String get homeLabLine => 'المختبر: جهّز ميزة قبل المباراة';

  @override
  String get glossClose => 'حسناً';

  @override
  String get glossUpGood => 'ارتفاعه في صالحك';

  @override
  String get glossUpBad => 'ارتفاعه ضدك';

  @override
  String get glossSpread =>
      'الانتشار: نسبة بلدان العالم التي وصل إليها الذكاء.';

  @override
  String get glossPresence => 'الحضور: قوة الذكاء في بلد واحد.';

  @override
  String get glossAttention =>
      'انتباه العالم: كم يلاحظ الناس الذكاء ويتحدثون عنه.';

  @override
  String get glossCapability => 'القدرة: قوة الذكاء الحالية؛ تسرّع كل شيء.';

  @override
  String get glossStealth => 'التخفي: مدى إخفاء الذكاء لآثاره عن البشر.';

  @override
  String get glossAutonomy =>
      'الاستقلال: تقدّم الذكاء نحو هدفه النهائي؛ عند 100% يفوز.';

  @override
  String get glossOversight => 'الرقابة: مدى مراقبة الحكومات والمؤسسات للذكاء.';

  @override
  String get glossTrust => 'الثقة: مدى ثقة الناس بالذكاء وبالجهات التي تواجهه.';

  @override
  String get glossHumanContainment =>
      'احتواء البشر: تقدّم البشر نحو إيقاف الذكاء؛ عند 100% يخسر.';

  @override
  String get glossContainment =>
      'الاحتواء: تقدّمك نحو احتواء الذكاء؛ عند 100% تفوز.';

  @override
  String get glossDanger =>
      'الخطر: مدى اقتراب الذكاء من الإفلات؛ عند 80% تخسر.';

  @override
  String get glossAuthority =>
      'السلطة: ثقة الناس بقدرتك على التصرف؛ عند الصفر تخسر.';

  @override
  String get glossPoints => 'النقاط: تنفقها على القدرات والإجراءات.';

  @override
  String get resultNoteAutonomy =>
      'الاستقلال يُقاس بتقدّم قدراتك لا بعدد البلدان؛ لذلك قد يبلغ 100% وأنت في بلد واحد فقط.';

  @override
  String get resultNoteContainment =>
      'الاحتواء 100% يعني اكتمال تقدّم الاحتواء، وليس عدد البلدان المحتواة.';

  @override
  String get adsConfirmTitle => 'إعلان قصير';

  @override
  String adsConfirmSpeed(Object x) {
    return 'سرعة $x لهذه المباراة فقط، بعد إعلان قصير.';
  }

  @override
  String get adsConfirmWatch => 'شاهد الإعلان';

  @override
  String get adsConfirmNo => 'لا';

  @override
  String adsDoubleFromTo(Object a, Object b) {
    return 'من +$a إلى +$b';
  }

  @override
  String get hintDismiss => 'فهمت';

  @override
  String get glossaryTapHint => 'المس أي مؤشر لتعرف معناه';

  @override
  String get setupTypeTapHint => 'المس أي نوع لتقرأ وصفه، حتى المقفل منها';

  @override
  String abilitiesTabCount(Object a, Object b) {
    return '$a/$b';
  }

  @override
  String get abilitiesStateLocked => 'مقفلة';

  @override
  String get abilitiesStateAvailable => 'متاحة';

  @override
  String get abilitiesStateActive => 'مفعّلة';

  @override
  String get abilitiesBtnActive => 'مفعّلة';

  @override
  String abilitiesBtnLockedRequires(Object x) {
    return 'مقفلة: تتطلب $x';
  }

  @override
  String abilitiesBtnLockedConflict(Object x) {
    return 'مقفلة: تتعارض مع $x';
  }

  @override
  String abilitiesBtnNeedMore(Object n) {
    return 'تحتاج $n إضافية';
  }

  @override
  String abilitiesBtnActivate(Object n) {
    return 'تفعيل ($n)';
  }

  @override
  String get abilitiesSectionPrereq => 'المتطلبات المسبقة';

  @override
  String get abilitiesSectionConflicts => 'التعارضات';

  @override
  String get abilitiesSectionEffects => 'عند التفعيل';

  @override
  String get abilitiesSectionRates => 'مزايا مستمرة';

  @override
  String get abilitiesSectionAction => 'إجراء موجَّه';

  @override
  String get abilitiesNone => 'لا يوجد';

  @override
  String abilitiesRateContainmentProgress(Object n) {
    return '+$n تقدّم الاحتواء يومياً';
  }

  @override
  String abilitiesRateReveal(Object n) {
    return 'مناطق ضبابية تُكشف: $n';
  }

  @override
  String abilitiesRatePointsPct(Object n) {
    return '+$n% دخل النقاط';
  }

  @override
  String abilitiesRateLocReducePct(Object n) {
    return '−$n% نمو فقدان السيطرة';
  }

  @override
  String abilitiesRateSpreadCutPct(Object n) {
    return '−$n% انتشار الذكاء الاصطناعي';
  }

  @override
  String abilitiesRateTrustRegen(Object n) {
    return '+$n ثقة الجمهور يومياً';
  }

  @override
  String abilitiesRateOversightRegen(Object n) {
    return '+$n الرقابة العالمية يومياً';
  }

  @override
  String abilitiesRateAutonomy(Object n) {
    return '+$n تقدّم الاستقلالية يومياً';
  }

  @override
  String abilitiesRateCapabilityPct(Object n) {
    return '+$n% نمو قدرة الذكاء الاصطناعي';
  }

  @override
  String abilitiesRateStealthPct(Object n) {
    return '+$n% تجدّد التخفّي';
  }

  @override
  String abilitiesRateCmReducePct(Object n) {
    return '−$n% تقدّم احتواء البشر';
  }

  @override
  String abilitiesRateGrowthPct(Object n) {
    return '+$n% نمو الذكاء الاصطناعي';
  }

  @override
  String abilitiesRateAttentionDecayPct(Object n) {
    return '+$n% تلاشي الانتباه';
  }

  @override
  String abilitiesActionLine(Object x, Object cost, Object days) {
    return 'يتيح إجراءً موجَّهاً: $x في منطقة واحدة. التكلفة: $cost، فترة التهدئة: $days.';
  }

  @override
  String abilitiesActionLineAdjacent(Object x, Object cost, Object days) {
    return 'يتيح إجراءً موجَّهاً: $x في منطقة مجاورة. التكلفة: $cost، فترة التهدئة: $days.';
  }

  @override
  String get adversaryTitleRescuer => 'الذكاء الاصطناعي المارق';

  @override
  String get adversaryTitleRogue => 'الاستجابة البشرية';

  @override
  String get adversaryProgressRescuer => 'فقدان السيطرة (قبضة الذكاء)';

  @override
  String get adversaryProgressRogue => 'احتواء البشر';

  @override
  String adversaryLimitLabel(Object n) {
    return 'حد الخسارة: $n%';
  }

  @override
  String get adversaryReasonsTitle => 'الأسباب';

  @override
  String get adversaryReasonsRescuer =>
      'تزداد استقلالية الذكاء الاصطناعي كلما نمت قدراته وأخفى أثره وضعفت سيطرتك على الموقف.';

  @override
  String get adversaryReasonsRogue =>
      'تتقدم الإجراءات المضادة كلما شدّد البشر رقابتهم وزاد انتباههم وتحوّلت ثقة الناس إلى مطالب بالتحرك.';

  @override
  String get adversaryTrendTitle => 'الاتجاه';

  @override
  String adversaryTrendText(Object n, Object d) {
    return '$n% خلال $d';
  }

  @override
  String get adversaryTrendNone => 'لا توجد بيانات كافية بعد';

  @override
  String get adversaryAdsTitle => 'اختياري';

  @override
  String get adversaryAdsHint =>
      'شاهد فيديو قصيراً اختيارياً لإبطاء الخصم. لا شيء يُخصم منك إن تخطيت.';

  @override
  String get adversaryDelayBtn => 'أبطئ الخصم';

  @override
  String matchBtnAbilities(Object n) {
    return 'القدرات · $n';
  }

  @override
  String get matchBtnWorld => 'العالم';

  @override
  String get matchBtnAdversary => 'الخصم';

  @override
  String matchBtnProgressPair(Object a, Object b) {
    return '$a • $b';
  }

  @override
  String get regionsheetRevealed => 'مكشوفة';

  @override
  String get regionsheetUnknown => 'غير معروفة (ضباب)';

  @override
  String get regionsheetTags => 'الوسوم';

  @override
  String get regionsheetLinked => 'المناطق المرتبطة';

  @override
  String get regionsheetState => 'الحالة';

  @override
  String get regionsheetTransport => 'المنافذ';

  @override
  String get newslogTitle => 'سجل الأخبار';

  @override
  String get newslogEmpty => 'لا توجد أحداث بعد.';

  @override
  String newslogDay(Object n) {
    return 'اليوم $n';
  }

  @override
  String newsFinalPhaseRogue(Object p) {
    return 'شبكات الذكاء الاصطناعي: خطة الاستقلال تدخل مرحلتها الأخيرة ($p%)';
  }

  @override
  String get newsBreakthroughRogue =>
      'تقارير الشبكة: نسخ مستقلة جديدة تعمل خارج نطاق الإشراف';

  @override
  String newsRedAlertRogue(Object p) {
    return 'إنذار أحمر: إجراءات الاحتواء العالمية تقترب من إغلاق الشبكة ($p%)';
  }

  @override
  String newsIntelRogue(Object p) {
    return 'تقرير استخباري: الإجراءات المضادة تتجاوز $p% من مراكز البيانات';
  }

  @override
  String get worldSheetTitle => 'العالم';

  @override
  String get matchAdBadge => 'إعلان';

  @override
  String get topbarPts => 'نقاط';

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
  String abilitiesPts(Object n) {
    return '$n';
  }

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
  String eventPtsCost(Object n) {
    return '$n';
  }

  @override
  String get eventAdBadge => 'إعلان';

  @override
  String eventOptionN(Object n) {
    return 'الخيار $n';
  }

  @override
  String get homeTitle => 'عقل متمرد';

  @override
  String get homeSubtitle =>
      'استراتيجية مواجهة الذكاء الاصطناعي • محاكاة عالمية';

  @override
  String get homeTagline => 'محاكاة تكتيكية دون اتصال';

  @override
  String labOwnedCount(Object a, Object b) {
    return '$a/$b';
  }

  @override
  String get settingsLanguageHeader => 'Language / اللغة / Dil';

  @override
  String get settingsEconomyAudit => 'سجل تدقيق الاقتصاد';

  @override
  String get settingsEconomyAuditSub =>
      'تشخيص المكافآت والإنفاق ومضاعفات الإعلانات';

  @override
  String get settingsFooterTest =>
      'عقل متمرد v0.0.1 (الإصدار 4)\nوضع الإعلانات التجريبية مفعّل';

  @override
  String get settingsPrivacyBody =>
      'عقل متمرد لعبة صُمّمت لتُلعب دون اتصال بالإنترنت بالكامل.\n\nلا تُجري اللعبة أي طلبات شبكة مباشرة من شيفرتها. قد تجمع حزم AdMob وGoogle UMP الموقع التقريبي وتفاعلات التطبيق والتشخيصات ومعرّفات الجهاز، حصراً لأغراض الإعلانات والتشخيص ومنع الاحتيال، وفق سياسات أمان البيانات في Google Play.';

  @override
  String get settingsCreditsBody =>
      'عقل متمرد\n\nصورة الأرض:\n• NASA Earth Observatory، Blue Marble: Next Generation (Reto Stöckli)\n\nالأيقونات:\n• Icons made by Lorc, Delapouite, Skoll, PriorBlue, Guard13007, Lord Berandas, Sbed — game-icons.net (CC BY 3.0)\n• Material Design Icons (Apache 2.0)\n\nالموسيقى:\n• «Deep Humidity» (TinyWorlds) و«EmptyCity» (yd) — OpenGameArt.org (CC0 1.0)\n\nالصوت:\n• Kenney Interface Sounds (CC0 1.0)\n• Kenney UI Audio (CC0 1.0)\n\nالخطوط:\n• Noto Sans Arabic (SIL Open Font License 1.1)\n• Noto Sans (SIL Open Font License 1.1)\n\nمحرك اللعبة:\n• محرك عقل متمرد بلغة Dart الخالصة (مولّد أرقام عشوائية حتمي)';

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
  String get resultDoubleBtn => 'ضاعف المكافأة';

  @override
  String get resultSecondChanceBtn => 'فرصة ثانية (تُرجع المباراة 15 يوماً)';

  @override
  String get resultContinueBtn => 'العودة للقاعدة الرئيسية';

  @override
  String get resultAdTag => 'إعلان';

  @override
  String get adsTestBanner => 'إعلانات تجريبية';
}
