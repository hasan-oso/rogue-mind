# قائمة فحص الإصدار — عقل متمرد (Rogue Mind)

أُنشئت في G12 (2026-11-06). تُقرأ مع `docs/INTERNAL_TEST.md` (الاختبار) و`docs/STORE_SUBMISSION.md` (المتجر) وCLAUDE.md (القواعد).

## أ. الآن حتى 28 نوفمبر 2026 (حساب AdMob موقوف)
- [ ] كل البناءات `-Mode test` (وحدات Google التجريبية فقط). لا تنشئ شيئاً في AdMob، ولا تنقر أي إعلان حي من أي جهاز.
- [ ] الاختبار الداخلي ثم المغلق (12 مختبراً × 14 يوماً) على بناء test. الإعلانات التجريبية آمنة للمختبرين (علامة Test Ad).
- [ ] صفحة الخصوصية منشورة (STORE_KIT §5) والمتجر مكتمل (STORE_SUBMISSION).
- [ ] قبل كل رفع: `flutter test` + `cd packages\engine; dart test` + `dart run packages/engine/bin/validate.dart data` + `flutter analyze` + `dart run tool/lint_l10n.dart` خضراء، وSHA-256 لـ`data/scenarios.json` = `73dd317e…b792a4`.
- [ ] `powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Mode test -Target appbundle` ثم تحقق من «VERIFICATION RESULT: PASSED» وأن الحي = 0، وسجّل الرقم والحجم.

## ب. بعد 28 نوفمبر 2026 — بالترتيب، ولا شيء منه قبل أن يكتب المالك العبارة المذكورة
1. [ ] **تحقق من رفع التعليق** في لوحة AdMob واقرأ سبب التعليق السابق وسياسة «Invalid traffic». لا تتابع إن لم يُرفع.
2. [ ] **أنشئ التطبيق في AdMob** (Apps ← Add app ← Android ← الحزمة `com.zirave.roguemind`؛ إن لم يكن منشوراً على Play بعد اختر «No» وأربطه لاحقاً). انسخ App ID (`ca-app-pub-…~…`).
3. [ ] **أنشئ أربع وحدات** (لا ثلاثاً: البانر أُضيف في G11i): Banner (adaptive)، Interstitial، Rewarded، Rewarded Interstitial. انسخ المعرّفات الأربعة (`ca-app-pub-…/…`).
4. [ ] **سجّل هاتف المالك «جهاز اختبار»** في AdMob (Settings ← Test devices) وضع معرّفه المجزّأ (يطبعه logcat) في `AdsConfig.testDeviceIds` — حتى لا يُنقر إعلان حي بالخطأ.
5. [ ] **العبارة:** لا يبدأ البند 6 إلا بعد أن يكتب المالك حرفياً «افتح الإعلانات الحية».
6. [ ] **عمل كود مطلوب (غير منجز اليوم — اكتشفته G12):** مسار الحي غير موصول فعلاً. في `lib/config/ads_config.dart` فرع `live ?` يعيد معرّفات Google التجريبية نفسها (لا معرّفات حية)، وفي `AndroidManifest.xml` معرّف التطبيق (`APPLICATION_ID`) هو معرّف Google التجريبي ثابتاً. المطلوب في مرحلة مستقلة بعد العبارة: (أ) قراءة المعرّفات الأربعة من `String.fromEnvironment` داخل فرع `live` فقط ومن الملف المحلي `ads_live.local.json` (في `.gitignore`، يُمرَّر بـ`--dart-define-from-file`)؛ (ب) أخذ App ID للـmanifest من ملف محلي خارج git (مثل `android/ads.local.properties` عبر `manifestPlaceholders`)؛ (ج) تحديث `tool/verify_apk_ads.py --mode live` بحيث يتوقع وحدات الناشر الحي (الرقم الحي لا يُكتب إلا في `tool/verify_apk_ads.py` و`tool/ads_guard.json`، D31/D43)؛ (د) اختبارات `test/ads/ad_security_test.dart` تبقى خضراء وتثبت أن بناء test لا يحمل معرّفاً حياً.
7. [ ] **بناء الحي:** في PowerShell، وفي الجلسة نفسها فقط (لا تُخزَّن في بيئة دائمة):
```powershell
$env:ADS_MODE='live'; $env:ALLOW_LIVE='YES'
powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Mode live -Target appbundle
Remove-Item Env:ADS_MODE; Remove-Item Env:ALLOW_LIVE
```
   السكربت يرفض البناء إن غاب أحد العلمين أو غاب `ads_live.local.json`.
8. [ ] **فحص verify بالنمط الحي:** `python tool\verify_apk_ads.py build\app\outputs\bundle\release\app-release.aab --mode live` ← يجب «PASSED» بوحدات حية > 0 (وحدات الناشر الحي فقط، لا وحدات تجريبية مخلوطة)، ولا `kernel_blob.bin`.
9. [ ] **تجربة الجهاز المسجَّل فقط** (بعد «فحصتُ وأذنت بالتثبيت» من المالك، A17): الإعلانات يجب أن تُعرض بعلامة Test Ad لأن الجهاز مسجَّل؛ إن ظهر إعلان حقيقي بلا علامة فاخرج فوراً ولا تنقر.
10. [ ] **اربط AdMob بـPlay** بعد نشر النسخة الأولى (App settings ← Link to Google Play)، وأضف `app-ads.txt` إن وُجد موقع للمطوّر.
11. [ ] **أول أسبوع بعد الإنتاج:** راقب نسبة النقر (CTR)؛ إن تجاوزت ~3% فعطّل الوحدة مؤقتاً (البانر أولاً) وراجع التخطيط (STORE_SUBMISSION §8) — نقرات عرضية.
12. [ ] **بعد الإنتاج:** نسخة الإنتاج `0.5.0` أو الأعلى تُبنى بلا لاحقة `-test` (يضيفها السكربت تلقائياً لما عدا live)، وversionCode أعلى من كل ما رُفع.

## ج. ما لا يُفعل أبداً
- **لا ينقر المالك (ولا أحد من فريقه) على إعلان حي**، ولا من هاتفه الشخصي ولا من حساب آخر، ولا يطلب من أصدقاء ذلك؛ النقر الذاتي سبب التعليق السابق. الإعلان الحي يُرى ولا يُنقر.
- لا يُكتب الرقم الحي للناشر إلا في `tool/verify_apk_ads.py` و`tool/ads_guard.json`؛ ولا يُرفع `ads_live.local.json` ولا `android/key.properties` ولا ملف `.jks` إلى git أو أي مكان.
- لا `ADS_MODE=live` ولا `ALLOW_LIVE=YES` قبل عبارة «افتح الإعلانات الحية»، ولا بناء live يُرسَل لمختبرين.
- لا تُطبع كلمة مرور مفتاح الرفع، ولا تُحفظ في ملف في المستودع.
- لا تثبيت ولا حذف على الهاتف الشخصي إلا بعبارة «فحصتُ وأذنت بالتثبيت» (A17)، ولا لقطات شاشة له إلا بطلب.
- لا تعديل لـ`data/scenarios.json`، ولا حزم جديدة خارج القائمة المسموحة، ولا طلب شبكة من كود اللعبة (D34).
- لا تنضمّ اللعبة إلى «Designed for Families» ولا تُستهدف فئة أقل من 13.
