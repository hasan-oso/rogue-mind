# CLAUDE.md — Rogue Mind (com.zirave.roguemind)

ارجع إلى هذا الملف وإلى الجزء المطلوب من docs/ فقط؛ لا تعد قراءة الوثائق كاملة.
عند الاستئناف: هذا الملف ← docs/resume-from-here.md (إن وُجد).

## الهوية
- الاسم: en «Rogue Mind» · ar «عقل متمرد» · tr «Asi Zihin» (D102، يلغي D30؛ المصدر tool/app_name.json). مفتاح الرفع القديم zerooversight-upload.jks يبقى. الحزمة com.zirave.roguemind.
- لعبة استراتيجية خريطة سداسية: دوران (rescuer / rogue_ai)، 6 سيناريوهات، 240 يوماً، مختبر، تحدٍّ يومي.
- ويندوز + PowerShell 5.1: لا `&&`؛ `;` ثم `if ($LASTEXITCODE -ne 0) { exit 1 }`.

## القواعد الثابتة (مختصر)
1. إعلانات تجريبية فقط (وبانر تجريبي محجوز في كل الشاشات: `lib/ads/banner_slot.dart`، يُخفى في النوافذ و«تعلّم») (appId ca-app-pub-3940256099942544~3347511713 والوحدات في data/ads_config.json). live فقط إن كتب المالك «افتح الإعلانات الحية» + ADS_MODE=live + ALLOW_LIVE=YES. لا معرّف حي في المستودع. لا نقر على إعلان حي.
2. رقم الناشر الحي لا يظهر إلا في tool/verify_apk_ads.py وtool/ads_guard.json (D31/D43). فحص آلي في test/ads/ad_security_test.dart وtool/build_release.ps1.
3. data/scenarios.json لا يُعدَّل ولا يُعاد تنسيقه. SHA-256 = `73dd317ef4babc0fa3bd76d6e24f7722baa7ff862c9e782a7101bb9704b792a4`.
4. كل رقم توازن/سعر/حد إعلانات في data/*.json؛ لا ثوابت في الكود (المحرك يرفض مفتاحاً ناقصاً).
5. الحزم المسموحة فقط: flame، google_mobile_ads، flutter_localizations/intl، shared_preferences، path_provider، audioplayers، share_plus، crypto. لا شبكة: لا http ولا HttpClient (D34).
6. بناء release دائماً: `tool\build_release.ps1 -Mode test`. versionCode في tool/version.txt يتصاعد.
7. لا تحذير بلا إجراء. الهاتف شخصي (A17): لا تثبيت ولا حذف لأي APK عليه إلا بعد أن يكتب المالك «فحصتُ وأذنت بالتثبيت»، ولا لقطات شاشة له إلا بطلبه. لا طباعة كلمة مرور المفتاح.
8. الميزانية 90% ← docs/resume-from-here.md + تقرير ≤ 8 أسطر.
9. بعد كل مرحلة: اختبارات خضراء ← بناء test ← verify ← `git tag gN-...` ← تقرير ≤ 8 أسطر ← تابع.
10. game-classic وgame قراءة فقط؛ لا نسخ android/ ولا مفاتيح ولا .git ولا سجلات.

## القاموس (من scenarios.json)
- السيناريوهات: s1_first_signal (rescuer, free) · s2_open_weights (rogue_ai, 8) · s3_brownout (rescuer, 12) · s4_silent_partner (rogue_ai, 16) · s5_broken_trust (rescuer, 20) · s6_the_leap (rogue_ai, 24).
- القارات السبع الحقيقية: north_america, south_america, europe, africa, middle_east, asia, oceania (المدقّق يرفض غيرها؛ لا أسماء قارات خيالية).
- متغيرات عامة: loss_of_control, public_trust, oversight_global, ai_capability, ai_stealth, attention, containment_progress, autonomy_progress, countermeasure_progress, points. منطقة: ai_presence, oversight, trust (+ compute, connectivity ثابتان).
- الوسوم: compute_hub, research_cluster, industrial_belt, emerging_market, island_network, remote_area, financial_center, dense_megacity, energy_rich, low_connectivity.
- العمليات add/mul/set؛ durationDays 40/45/60/90/120. الأحداث news/crisis/opportunity/decision؛ scripted{day} وrandom{weight,minDay,maxDay,conditions,cooldownDays,once}.
- adHooks: intel_report, research_boost, quick_response, delay_opponent (event_reroll معطّل D17) + advisor + doubleReward + secondChance.
- معاملات الخصم: rescuer ai_growth_rate/ai_spread_rate/ai_stealth_base/ai_adaptation؛ rogue human_response_rate/detection_sensitivity/regulation_speed/public_alarm_decay.
- فئات: research, governance, infrastructure, society, response | replication, stealth, capability, influence, resilience.
- النهايات win/narrowWin/lose/narrowLose (D06).

## القرارات الأساسية
- D01 42 منطقة/7 قارات سداسي odd-q إجرائي. D02 يوم = 3 ث عند ×1؛ ×1/×2/×4.
- D03 mul: من modifier بلا مدة = مضاعف معدل دائم؛ من حدث/خيار/معلم بلا مدة = ضرب فوري؛ مع مدة = مضاعف مؤقت. add بمدة يُعكس. set مقيَّد.
- D04 ترتيب اليوم: scripted ← milestones ← random (≤1) ← أوامر ← الخصم ← المحاكاة ← التقييد (0–100، points 0–999).
- D05 visibilityPct؛ الضبابي يعرض نطاقاً. D06 narrowWin/narrowLose. D07 rates للقدرات.
- D08 خصم المنقذ سكربت. D11 المختبر/lastMatchDoubled. D12 مكافآت ثابتة. D13/D36 اليومي s1 زوجي/s2 فردي.
- D14 حدث random 0.12 → 0.20 بعد 12 يوماً. D15 التكيف. D16 الصعوبة ×1/1.15/1.3. D20 points ≤ 999، فقاعات.
- D21 إيقاف عند decision/crisis/opportunity ذات choices. D22 فرصة ثانية. D24 حفظ كل 10 أيام.
- D27 action موجَّه في القدرات. D28 تعارضان فقط. D29 المدقّق يحذّر من الحقول المجهولة.
- D30–D43 في docs/DECISIONS_LOG.md (الاسم، النسخ، المحاكي، توقيت البيني، الشبكة، سلامة البيانات، لا موسيقى، A10، الاختبار المغلق).

## توقيت البيني (D33)
عند مغادرة شاشة النتيجة فقط؛ ≥ 3 ث من آخر نقرة؛ لا إن ظهر مكافِئ خلال 240 ث؛ لا ونافذة مفتوحة؛ فاصل ≥ 240 ث عن أي ملء شاشة؛ تناوب standard/rewarded_interstitial (تمهيد + «لا شكراً»)؛ رفضان ← standard؛ فشل التحميل ← تأجيل 60 ث بصمت.

## خريطة الملفات
- data/ — المصدر الوحيد (scenarios, balance, regions, abilities_rescuer/rogue, lab_features, economy, ads_config, ui_strings, assets_manifest).
- packages/engine/ — Dart نقي: model/, rules/, commands.dart, engine.dart, rng.dart, validator/.
- lib/ — core/sizes.dart (كل الأحجام)، theme، data loaders، engine_bridge، persistence، ads/ (منقول)، economy/، ui/، l10n/.
- tool/ — build_release.ps1، verify_apk_ads.py، ads_guard.json، version.txt، gen_arb.dart، sim/، gen_store_graphics.py.
- docs/ — الوثائق؛ docs/DECISIONS_LOG.md للقرارات الجديدة.
- مفتاح الرفع: %USERPROFILE%\keys\zerooversight-upload.jks؛ android/key.properties خارج git.

## الأوامر
- محرك: `cd packages\engine; dart test`
- مدقّق: `dart run packages/engine/bin/validate.dart data`
- واجهة: `flutter test`؛ `flutter analyze`
- ARB: `dart run tool/gen_arb.dart`
- بناء: `powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Mode test`
- فحص: `python tool\verify_apk_ads.py <apk|aab> --mode test`
- محاكاة: `dart run tool/sim/main.dart --bot bot_idle --scenario s1_first_signal`

## المحاكي (D32)
AVD «omranha_test» موجود، لا جهاز متصل. لا تثبيت على أي جهاز حقيقي.

