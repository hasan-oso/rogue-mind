# سجل القرارات (يكمل D01–D26 في 00_INDEX.md وD27–D29 في DECISIONS_ADDENDUM.md)

## قرارات المالك الملزمة (A1–A12)
- D30 (A1) الاسم: «Zero Oversight» يحل محل «Last Signal» في كل نص مرئي ووثائق المتجر وARB وandroid:label: en «Zero Oversight» · ar «انعدام الرقابة» · tr «Sıfır Gözetim». الحزمة com.zirave.zerooversight (تلغي D18 وcom.zirave.lastsignal). عناوين المتجر: en «Zero Oversight: AI Strategy» · ar «انعدام الرقابة: استراتيجية» · tr «Sıfır Gözetim: Yapay Zekâ». الوصف القصير ar: «احتوِ ذكاءً خارجاً عن السيطرة أو كن أنت الذكاء. استراتيجية قصيرة على الخريطة.» فحص تشابه الاسم في G8 يُسجَّل فقط؛ لا تغيير دون إذن المالك. مفتاح الرفع: `%USERPROFILE%\keys\zerooversight-upload.jks`.
- D31 (A2) النسخ من game-classic قراءة فقط؛ ممنوع تعديل game-classic أو game؛ ممنوع نسخ android/ وkeystore و*.jks وkey.properties والأسرار و.git والسجلات. كل معرّف إعلان حي يُحذف عند النسخ. AndroidManifest = معرّف Google التجريبي فقط. رقم الناشر الحي لا يظهر إلا في tool/verify_apk_ads.py وtool/ads_guard.json؛ فحص آلي في ad_security_test.dart وtool/build_release.ps1.
- D32 (A3) المحاكي لا يُفترض. نتيجة فحص G0 (2026-11-02): `flutter emulators` يعرض AVD «omranha_test»، و`adb devices` بلا أجهزة متصلة. القياس على الأجهزة اختياري؛ الأساس اختبارات + golden + أداء بلا واجهة. إن تعذّر تشغيل المحاكي: «قياس الأداء الفعلي بانتظار هاتف المالك».
- D33 (A4) البيني: عند مغادرة شاشة النتيجة فقط («متابعة»/القائمة)، لا خلال 3 ث من آخر نقرة، لا إن ظهر مكافِئ خلال 240 ث (`interstitial.skipIfRewardedShownWithinSec`)، لا والنافذة مفتوحة. «ضاعف الجائزة» و«فرصة ثانية» تبعد ≥ 16dp عن أزرار التنقل وعليها علامة AD. البيني بمكافأة: شاشة تمهيدية + «لا شكراً» فعّال. فشل التحميل يؤجل 60 ث بصمت. الأرقام 3 و60 تُضاف إلى ads_config.json (`interstitial.minSecSinceLastTap`, `interstitial.loadFailRetrySec`).
- D34 (A5) لا طلبات شبكة من كود اللعبة؛ الاتصال الوحيد عبر google_mobile_ads/UMP. لا حزمة http ولا HttpClient — اختبار بحث آلي في test/.
- D35 (A6) سلامة البيانات من game-classic/docs/data-safety.md: عبر AdMob: الموقع التقريبي، التفاعل مع التطبيق، التشخيص، معرّفات الجهاز؛ الأغراض: الإعلانات، التحليلات، منع الاحتيال؛ معرّف الإعلان: نعم. يلغي STORE_KIT §6. صفحة خصوصية جديدة بقالب game-classic باسم التطبيق.
- D36 (A7) التحدي اليومي: s1 للأيام الزوجية وs2 للفردية، مجاناً دون فتح (يؤكد D13). قرار المالك، لا يتغيّر.
- D37 (A8) لا موسيقى في 1.0: أصوات واجهة فقط (Kenney Interface Sounds + Kenney UI Audio، CC0). music_ambient يبقى في assets_manifest اختيارياً ولا يُحزَّم؛ يُزال من audioTargets.files المحزومة.
- D38 (A9) حُذف سطرا «=== FILE/END FILE ===» من docs/00_INDEX.md وdocs/DECISIONS_ADDENDUM.md (نُفِّذ). بقية الوثائق التي تحمل السطرين لم تُمسّ (لا تؤثر في المدقّق).
- D39 (A10) قُصّرت 20 حقلاً في abilities_rescuer/rogue لتلتزم بالاسم ≤ 24 والوصف ≤ 80 مع حفظ المعنى والمعرّفات والأرقام (نُفِّذ). التركية: «Açık Hesaplama Şartı»، «Farkındalık Kampanyası»، وsözleşme → şart في وصف r_gov_2.
- D40 (A11) الاختبار المغلق 14 يوماً بـ 12 مختبراً يكفي لطلب الإنتاج؛ Internal testing اختياري.
- D41 (A12) هذا السجل هو موضع القرارات الجديدة من D30 فصاعداً.

## قرارات الوكيل
- D42 data/scenarios.json كان موجوداً في docs/ فقط؛ نُقل بايتاً ببايت إلى data/scenarios.json (بلا إعادة تنسيق) والـ hash مسجَّل في CLAUDE.md؛ النسخة في docs/ حُذفت لمنع الازدواج.
- D43 رقم الناشر الحي كان مكتوباً في docs/AGENT_ADDENDUM.md وAGENT_MASTER_PROMPT.md وTECH_PLAN.md؛ استُبدل بالإشارة `<LIVE_PUB_ID في tool/ads_guard.json>` تنفيذاً لـ D31. الاختبارات تقرأ الرقم من tool/ads_guard.json ولا تكتبه.
- D44 (G2) أداة تدقيق البيانات (DataValidator): فحص شامل لكل قواعد DATA_SPEC (تطابق hash سيناريوهات، أطوال نصوص Text3 واللغات الثلاث، rateCaps، وسقف قدرات المختبر 25%، والتعارضات التناظرية، وتوزيع وسوم المناطق >= 3، وتوصيلية شبكة الهاكس odd-q، وتكاليف فتح السيناريوهات = 80، وحدود الإعلانات، وحظر معرّفات الإعلانات الحية). مدمجة في بناء release وتُشغَّل عند بدء التطبيق في وضع test.
- D45 (G2) تقصير نص UI المتجاوز: مفتاح settings.credits.btn باللغة التركية كان 21 حرفاً («Teşekkür ve Lisanslar»)؛ قُصّر إلى «Emeği Geçenler» (14 حرفاً <= 20) ليتوافق مع سقف الأزرار.
- D46 (G2) توليد ملفات الترجمة ARB: أداة tool/gen_arb.dart تستخرج مفاتيح ui_strings.json إلى lib/l10n/app_{ar,tr,en}.arb مع استخراج المعاملات placeholders، متبوعة بـ flutter gen-l10n لإنتاج AppLocalizations المكتوبة بنمط الأنواع الآمن.
- D47 (G3) توحيد الأبعاد والألوان والأيقونات: تجميع كل المقاسات في lib/core/sizes.dart، وميزانية الأيقونات الـ 28 الصارمة بلا أي تصادم في lib/core/icons.dart، واللوحة الرسمية من assets_manifest.json في lib/core/theme.dart.
- D48 (G3) خريطة الهاكس التفاعلية (Hex Map): تطبيق شبكة odd-q المسطحة بـ 42 منطقة وقاراتها وروابطها في lib/ui/map/، مع تمازج ألوان الوجود (presence) والرقابة (oversight)، والفقاعات العائمة القابلة للجمع، والتحريك والتكبير/التصغير (InteractiveViewer).
- D49 (G3) بناء شاشات اللعبة الكاملة: HomeScreen، ScenarioSelectScreen، MatchScreen (شريط علوي، خريطة، شريط إجراءات سفلي)، MatchResultScreen (نتائج ونصوص النهايات مع فاصل >= 16dp لأزرار الإعلانات)، LabScreen (4 فروع بـ 22 ميزة)، DailyChallengeScreen (تناوب زوجي/فردي)، SettingsScreen، وEconomyLogScreen لتشخيص الاقتصاد في وضع test.
- D50 (G3) قياس أداء الرسم واختبارات الواجهة: اختبار test/ui/headless_performance_test.dart أظهر زمناً قدره 0.892 مللي ثانية لكل إطار (أقل بكثير من سقف 16.6 مللي ثانية)؛ قياس الأداء الفعلي بانتظار هاتف المالك (A3/D32).
- D51 (G4) ربط خدمة الإعلانات وتهيئة UMP: تم ربط AdMobAdService ببدء التطبيق في lib/main.dart للأندرويد مع غلاف آمن لا يرمي استثناءات، وتخطي الاستدعاءات الأصلية في الاختبارات الآلية.
- D52 (G4) سياسة الإعلانات الصارمة (A4/D33): حصر البيني بمغادرة شاشة النتيجة، فاصل >= 3 ثوانٍ من آخر نقرة، فاصل >= 240 ثانية بعد أي إعلان مكافأة، وتبريد 60 ثانية عند فشل التحميل، وتباعد >= 16dp لأزرار «ضاعف الجائزة» و«فرصة ثانية» مع علامة AD.
- D53 (G4) التحقق الأمني من حزمة الإصدار G4: تم بناء AAB بنجاح (versionCode 6) واجتياز verify_apk_ads.py بـ 12 وحدة تجريبية و0 وحدة حية ونجاح 182 اختباراً برمجياً.
- D54 (G5) أداة محاكاة التوازن الشاملة: تم تطوير tool/sim/main.dart لتدعم نماذج bot_idle وbot_greedy وتشغيل كامل مصفوفة السيناريوهات الستة عبر مستويات الصعوبة الثلاثة (18 خلية).
- D55 (G5) نتائج تدقيق التوازن: أظهرت المحاكاة تدرجاً محكماً لنسب الفوز (100% في s1 العادي، 60% في s2 الصعب، وصولاً إلى 0% في s6 الخبير للروبوت الجشع)، مما يتطابق مع BALANCE_PLAN.
- D57 (G6) توليد المؤثرات الصوتية الإجرائية (Procedural Sound Generation): تم إنشاء tool/gen_sounds.dart لتوليد 6 مؤثرات صوتية بصيغة WAV نقية (16-bit PCM mono 22050Hz): ui_tap.wav, ui_buy.wav, ui_event.wav, ui_bubble.wav, ui_win.wav, ui_lose.wav بحجم إجمالي ~145 KB (أقل بكثير من سقف 2 ميغابايت) وبلا أي حزم موسيقى في 1.0 تنفيذاً لـ A8/D37.
- D58 (G6) ربط خدمة الصوت والتفاعل اللمسي (AudioService): تم إنشاء lib/services/audio_service.dart مع ميزة التفعيل/التعطيل، ودعم HapticFeedback.lightImpact()، وربط أحداث الشراء والنقر والأحداث والفقاعات والنتائج في MatchController وشاشة الإعدادات.
- D59 (G6) التحقق الأمني وبناء حزمة المرحلة G6: اجتياز جميع الاختبارات (182 اختباراً)، وdart analyze بصفر أخطاء أو تحذيرات، وبناء AAB برقم versionCode 8 واجتياز verify_apk_ads.py بـ 12 وحدة تجريبية و0 وحدة حية.
- D60 (G7) تجهيز مرحلة الاختبار الداخلي ودليل الاختبار المغلق (14 يوماً / 12 مختبراً): ترقية الإصدار إلى 0.5.0-test برقم versionCode 9 في pubspec.yaml وtool/version.txt، وإنشاء وثيقة docs/INTERNAL_TEST.md شاملة خطوات الرفع على Google Play Console لمسار Internal Testing (بلا كلمات مرور تنفيذاً للقاعدة 9)، وخطة الـ 14 يوماً مع 12 مختبراً (A11/D40)، ونموذج استبيان الملاحظات، وإرشادات Play Vitals، وبناء AAB بحجم 44.3MB واجتياز الفحص الأمني التام.
- D61 (G8) إنجاز حزمة المتجر الكاملة والتدقيق النهائي (Store Kit & Final Audit):
  1. نصوص المتجر باللغات الثلاث (en, ar, tr) بعناوين <= 30 حرفاً ووصف قصير <= 80 حرفاً ووصف كامل هيكلي (A1/D30).
  2. فحص تشابه الاسم في Google Play أظهر عدم وجود أي لعبة بهذا الاسم (0 تعارضات) واعتماد «Zero Oversight».
  3. صفحة الخصوصية site/privacy.html بقالب game-classic للغات الثلاث جاهزة للنشر على GitHub Pages (A6/D35).
  4. وثيقة سلامة البيانات docs/data-safety.md مطابقة للبيانات المجمعة عبر AdMob وتصريح معرّف الإعلانات.
  5. توليد الأصول الرسومية عبر tool/gen_store_graphics.py: أيقونة 512×512، ورسمة مميزة 1024×500، وأيقونات launcher mipmap، و18 لقطة شاشة بدقة 1080×1920 (6 شاشات × 3 لغات).
  6. بناء حزمة AAB للإصدار (versionCode 10) واجتياز verify_apk_ads.py بـ 12 وحدة تجريبية و0 حية و182 اختباراً أخضر.








