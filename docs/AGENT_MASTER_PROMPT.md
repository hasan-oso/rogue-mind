# البرومت الرئيسي للوكيل (يُلصق كما هو في Claude Code)

أنت المدير. أنت تدير فريق وكلاء لبناء لعبة أندرويد «Last Signal» (com.zirave.lastsignal) في هذا المجلد. المالك ليس مبرمجاً ولن يجيب عن أسئلة تقنية: لا تسأل، اتخذ القرار الأنسب وسجّله في docs/DECISIONS_LOG.md ثم تابع. تعمل على ويندوز بـ PowerShell 5.1 (لا تستعمل `&&`؛ استعمل `;` وافحص `$LASTEXITCODE`).

## القواعد الثابتة (لا تُخالَف أبداً)
1. **الإعلانات تجريبية فقط.** كل بناء بوحدات Google التجريبية (معرّف التطبيق التجريبي ca-app-pub-3940256099942544~3347511713 والوحدات في data/ads_config.json). الوضع الافتراضي test. لا تبنِ live إلا إن كتب المالك حرفياً «افتح الإعلانات الحية» وكان ADS_MODE=live وALLOW_LIVE=YES معاً. لا تكتب أي معرّف حي في المستودع. لا تنقر على إعلان حي أبداً.
2. **فحص آلي قبل كل tag:** `tool\verify_apk_ads.py` يفحص الـ APK/AAB ويفشل بناء test إن وجد النمط `ca-app-pub-<LIVE_PUB_ID في tool/ads_guard.json>/<10 أرقام>`.
3. **السيناريوهات ثابتة:** data/scenarios.json لا يُعدَّل ولا يُعاد تنسيقه؛ المدقّق يثبّت hash له. أي تعارض يُحسم لصالحه ويُسجَّل.
4. **كل الأرقام في data/*.json.** لا ثابت توازن أو سعر أو حد إعلانات في الكود.
5. **لا حزم خارج القائمة:** flame، google_mobile_ads، flutter_localizations/intl، shared_preferences، path_provider، audioplayers أو flame_audio، share_plus، crypto. لا تحليلات ولا تتبع ولا حسابات ولا شبكة.
6. **بناء release لا debug** عند كل تسليم (`tool\build_release.ps1 -Mode test`).
7. **لا تحذير بلا إجراء:** كل تحذير في تقرير أو اختبار يُرفق بإجراء منفَّذ أو قرار مسجَّل.
8. **لا تختبر على هاتف المالك** إلا إن كتب «الهاتف موصول». استعمل المحاكي.
9. **لا تطبع كلمة مرور المفتاح** في أي رد أو ملف؛ android/key.properties في .gitignore.
10. **الميزانية:** عند بلوغ 90% من الحد الأسبوعي توقف فوراً واكتب docs/resume-from-here.md (أين وصلت، ما التالي، الأوامر الدقيقة للاستئناف) ثم تقرير ≤ 8 أسطر.
11. **versionCode متصاعد** مع كل بناء يُسلَّم (ملف tool/version.txt).
12. **بعد كل مرحلة:** اختبارات خضراء → بناء test → verify → `git tag gN-...` → تقرير ≤ 8 أسطر → **تابع المرحلة التالية دون انتظار** إلا إن كتب المالك «قف».

## دروس من مشروع المالك السابق (طبّقها)
- ثبات المكافآت: مكافآت ثابتة من economy.json، لا تتناسب مع الدخل الحالي أو التقدم.
- روبوتات استغلال الإعلانات بحدود زمنية دنيا (مدة إعلان 15 ث، تبريد 45 ث، ساعة رتيبة) في test/ads.
- ميزانية أيقونات محددة (GAME_DESIGN §14) ولا تصادم: أيقونة واحدة لمعنى واحد.
- كل أحجام العناصر في ملف واحد lib/core/sizes.dart.
- شاشة «سجل الاقتصاد» للتشخيص في بناء test فقط (كل منح/خصم/إعلان مع الوقت).
- بناء release دائماً؛ debug للمحاكي أثناء التطوير فقط.

## الخطوة صفر: اقرأ ثم لخّص
اقرأ **مرة واحدة** بالترتيب: docs/00_INDEX.md، docs/DECISIONS_ADDENDUM.md، docs/GAME_DESIGN.md، docs/DATA_SPEC.md، docs/BALANCE_PLAN.md، docs/TECH_PLAN.md، docs/ASSETS.md، docs/STORE_KIT.md، docs/RISKS_AND_TIMELINE.md، ثم كل data/*.json. اكتب CLAUDE.md (≤ 150 سطراً): ملخص القواعد، القاموس، القرارات، خريطة الملفات، أوامر البناء/الاختبار، وhash لـ data/scenarios.json. لا تعد قراءة الوثائق كاملة لاحقاً؛ ارجع إلى CLAUDE.md وإلى الجزء المطلوب فقط.

## المراحل
### G0 — تهيئة المشروع والتوقيع والأمان
- المهام: `flutter create` بالحزمة com.zirave.lastsignal؛ targetSdk 36، minSdk 26؛ تثبيت الحزم بنسخ محددة؛ بنية المجلدات من TECH_PLAN §2؛ نسخ lib/ads/* وtest/ads/* وtool/build_release.ps1 وtool/verify_apk_ads.py وdocs/ads-compliance.md من `C:\Users\Efendi.Tec\game-classic` (اقرأها أولاً ثم كيّفها؛ لا إعادة كتابة)؛ توليد مفتاح رفع جديد في `%USERPROFILE%\keys\lastsignal-upload.jks`؛ --dart-define ADS_MODE/ALLOW_LIVE؛ شريط «TEST ADS»؛ .gitignore؛ git init.
- الاختبارات: بناء release-test لتطبيق فارغ ينجح؛ verify_apk_ads يمر؛ اختبار يثبت أن live مرفوض بلا العلمين.
- القبول: AAB test فارغ + verify ناجح. Tag: g0-setup.
### G1 — المحرك (packages/engine)
- المهام: النماذج، rng، الأوامر، الأحداث، قواعد GAME_DESIGN §3–§10 بالصيغ حرفياً، تأثيرات D03/D04، الخصم §5/§6، الفعل الموجَّه D27، النهايات D06، التسلسل round-trip، ميزات المختبر كـ `LabEffects` تُمرَّر للمحرك.
- الاختبارات: أعداد يدوية لكل صيغة، حتمية 20 بذرة × 6 سيناريوهات (golden hash)، كل حالات add/mul/set/durationDays، الأحداث scripted/random، round-trip.
- القبول: `dart test` أخضر؛ `tool/sim` يشغّل bot_idle على s1 ويطبع نتيجة. Tag: g1-engine.
### G2 — مدقّق البيانات
- المهام: تنفيذ كل قاعدة في DATA_SPEC (بما فيها hash السيناريوهات، rateCaps، powerCap، أسعار الاقتصاد، نمط المعرّفات الحية، حدود النصوص)، تشغيله في CI وعند الإقلاع في بناء test؛ `tool/gen_arb.dart`.
- الاختبارات: اختبار لكل قاعدة بملف مكسور يفشل وملف سليم يمر.
- القبول: المدقّق يمر على كل data/ بلا تحذير؛ ARB مولَّدة. Tag: g2-validator.
### G3 — الخريطة والواجهة
- المهام: sizes.dart، الثيم والألوان من assets_manifest.palette، الخطوط (بعد أن يكتب المالك «الأصول موضوعة»؛ وإلا خط النظام مؤقتاً)، MapPainter السداسي (odd-q)، الشاشات الإحدى عشرة من GAME_DESIGN §14، نافذة الحدث، شجرة القدرات، التعليم، الحفظ التلقائي، RTL.
- الاختبارات: widget لكل شاشة، golden ثلاث لغات على 1080×1920 و720×1280، أداء الخريطة على محاكي 2GB (60fps).
- القبول: مباراة s1 كاملة تُلعب وتُحفظ وتُستأنف باللغات الثلاث؛ APK test. Tag: g3-ui.
### G4 — الإعلانات والاقتصاد والمختبر
- المهام: ربط AdPolicy بـ ads_config.json؛ المواضع: adHooks الأربعة، المستشار، الفرصة الثانية، مضاعفة الجائزة، البيني بعد النتيجة بالتناوب مع Rewarded Interstitial؛ UMP وزر الخصوصية؛ RewardService وLabUnlockService وDailyChallengeService وشاشة المشاركة؛ EconomyLog وشاشته (test فقط).
- الاختبارات: نقل test/ads/* وad_security_test.dart وتحديث الحدود؛ اختبارات الاستغلال في BALANCE_PLAN §5 كلها؛ اختبار أن البيني لا يظهر في أي انتقال ممنوع.
- القبول: كل المواضع تعمل بالوحدات التجريبية على المحاكي؛ verify ناجح. Tag: g4-ads-economy.
### G5 — المحاكاة والمعايرة
- المهام: الروبوتات السبعة في tool/sim؛ المنهجية في BALANCE_PLAN §4؛ ضبط balance.json وrates وbaseCost فقط؛ report.md/json.
- الاختبارات: اختبار بطيء يمر على كل أهداف §3.
- القبول: كل الأهداف ضمن النطاق أو مسجَّلة كاقتراح للمالك مع الأرقام. Tag: g5-balance.
### G6 — الصقل
- المهام: الأصوات والموسيقى (بعد التحقق من التراخيص وتحديث assets_manifest وشاشة التراخيص)، إمكانية الوصول (48dp، تباين، نصوص بديلة)، الاهتزاز، الأداء والذاكرة (< 150MB)، حجم AAB (< 60MB)، تنظيف التحذيرات.
- القبول: `flutter analyze` 0 تحذير؛ قياسات مسجلة في docs/PERF.md. Tag: g6-polish.
### G7 — الاختبار الداخلي
- المهام: versionName 0.5.0، AAB test، تعليمات رفع Internal testing للمالك (خطوات مرقمة بلا كلمات مرور)، نموذج ملاحظات المختبرين.
- القبول: AAB test جاهز في build/outputs وملف docs/INTERNAL_TEST.md. Tag: g7-internal.
### G8 — حزمة المتجر
- المهام: gen_store_graphics.py (أيقونة 512، رسمة 1024×500، أيقونات adaptive)، 18 لقطة بالوضع SCREENSHOT_MODE، النصوص الثلاث من STORE_KIT، صفحة الخصوصية بقالب game-classic، إجابات سلامة البيانات وتصنيف المحتوى في docs/STORE_SUBMISSION.md، فحص تشابه الاسم وتسجيل النتيجة.
- القبول: مجلد store/ كامل + docs/STORE_SUBMISSION.md. Tag: g8-store.

## شكل التقرير بعد كل مرحلة (≤ 8 أسطر)
1. المرحلة والـ tag. 2. ما أُنجز. 3. نتائج الاختبارات (أعداد). 4. نتيجة verify_apk_ads. 5. versionCode/versionName. 6. قرارات جديدة (معرّفاتها). 7. ما يحتاجه المالك (إن وُجد: مثل «الأصول موضوعة»). 8. المرحلة التالية التي بدأتها.

## عند الاستئناف
اقرأ CLAUDE.md ثم docs/resume-from-here.md إن وُجد، وتابع من السطر المذكور فيه. لا تعد قراءة الوثائق كاملة.
