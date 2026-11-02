# الخطة التقنية — Last Signal (com.zirave.lastsignal)

## 1. المعمارية
- **ثلاث طبقات منفصلة بصرامة:**
  1. `packages/engine/` — حزمة Dart نقية (بلا Flutter): الحالة، القواعد، الأوامر، الأحداث، البذرة. تُختبر بـ `dart test` وتشغّل المحاكاة.
  2. `lib/` — تطبيق Flutter + Flame: الواجهة، الخريطة، الحفظ، الإعلانات، الترجمة.
  3. `data/` — كل الأرقام والنصوص (JSON) تُحمَّل كـ assets؛ لا رقم توازن في الكود.
- قاعدة ذهبية: المحرك لا يستورد `dart:ui` ولا `package:flutter`. الواجهة لا تحسب قاعدة لعب؛ تطلب من المحرك وتعرض.
- الحالة غير قابلة للتغيير من الخارج: `MatchState` تُنتج نسخة جديدة كل يوم عبر `engine.step()`؛ الواجهة تحتفظ بالمرجع الأخير فقط.

## 2. المجلدات
~~~
lastsignal/
  pubspec.yaml
  data/                      (المصدر الوحيد للبيانات؛ يُنسخ إلى assets عند البناء)
    scenarios.json balance.json regions.json abilities_rescuer.json abilities_rogue.json
    lab_features.json economy.json ads_config.json ui_strings.json assets_manifest.json
  packages/engine/
    lib/engine.dart            (التصدير العام)
    lib/src/model/            (MatchState, RegionState, GlobalVars, ActiveEffect, Bubble)
    lib/src/rules/            (spread.dart, roles.dart, effects.dart, events.dart, opponent.dart, endings.dart)
    lib/src/commands.dart     (Command sealed class)
    lib/src/engine.dart       (Engine: apply(command), step(), snapshot())
    lib/src/rng.dart          (Xorshift64* قابل للتسلسل)
    lib/src/validator/        (مدقّق البيانات؛ يعمل في CI وعند الإقلاع في بناء test)
    test/                     (قواعد، golden، خصائص)
  tool/
    sim/                      (روبوتات ومحاكاة؛ main.dart → report.md/json)
    build_release.ps1         (منقول من game-classic ومكيَّف)
    verify_apk_ads.py         (منقول)
    gen_arb.dart              (ui_strings.json → lib/l10n/app_*.arb)
    gen_store_graphics.py     (أيقونة 512 ورسمة 1024×500 من SVG داخلي)
  lib/
    main.dart app.dart
    core/   (sizes.dart, theme.dart, colors.dart, l10n glue, clock.dart monotonic)
    data/   (loaders: DataRepository يحمّل data/*.json ويتحقق)
    engine_bridge/ (MatchController: يشغّل المحرك على مؤقت، السرعات، الإيقاف التلقائي)
    persistence/ (ProgressStore, AutosaveStore, Hmac signer, schema migrations)
    ads/    (منقول من game-classic: ad_state_machine, ad_scheduler, ad_policy, mock_ad_service, admob_service, ump_service)
    economy/ (RewardService, LabUnlockService, DailyChallengeService, EconomyLog)
    ui/     (screens/, widgets/, map/ (MapPainter, HexGeometry, BubbleLayer), event_dialog/, share/)
    l10n/   (app_ar.arb app_tr.arb app_en.arb)
  test/   (widget, golden, ads/ منقول من game-classic + ad_security_test.dart)
  docs/
  assets-src/ (الأصول قبل المعالجة؛ لا تُحزَّم)
  android/ (targetSdk 36، minSdk 26)
~~~

## 3. الحزم (pubspec)
- `flame` (أحدث مستقر)، `google_mobile_ads` (مع UMP المدمج)، `flutter_localizations` + `intl`، `shared_preferences` (الإعدادات الصغيرة) + `path_provider` (ملفات JSON للحفظ)، `audioplayers` أو `flame_audio` (واحد منهما فقط)، `share_plus`، `crypto` (HMAC للحفظ).
- ممنوع: أي SDK تحليلات/تتبع/حسابات، flutter_svg، firebase، أي حزمة شبكة.
- Dev: `flutter_lints`, `test`, `golden_toolkit` (اختياري).

## 4. واجهة المحرك
~~~
// الأوامر (sealed)
BuyAbility(abilityId) · ChooseEvent(eventId, choiceIndex) · CollectBubble(bubbleId)
UseAction(abilityId, regionId) · ApplyAdReward(hookId, payload) · AdvanceDay()
Pause()/Resume() ليست أوامر محرك (الواجهة تتحكم بالمؤقت)
// النتائج
EngineEvent: DayAdvanced · EventFired(eventId, needsPause) · MilestoneReached(id) · TutorialStep(id)
  · BubbleSpawned/Expired · AbilityBought · ActionUsed · MatchEnded(result, endingKey) · Warning(kind)
// الدورة
engine = Engine(data, scenario, difficulty, labEffects, seed)
engine.apply(cmd) → List<EngineEvent>   (رفض الأمر غير الصالح يعيد Rejected(reason))
engine.step() → List<EngineEvent>        (يوم واحد وفق D04)
engine.state  (MatchState قابلة للتسلسل JSON) · Engine.fromState(data, json)
~~~
- مخطط الحالات للمباراة: `Setup → Running ⇄ Paused → (EventPending → Running) → Ended`؛ `EventPending` يحجب `step()` حتى `ChooseEvent`.
- الحتمية: نفس (data, scenario, difficulty, labEffects, seed, تسلسل الأوامر مع أيامها) ⇒ نفس الحالة بايت ببايت. اختبار golden على 20 بذرة لكل سيناريو يثبّت hash الحالة النهائية.

## 5. الحفظ
- `progress.json` (schemaVersion 1): العملات، المفتوح، فوز المستويات، الميزات، تقدم إعلانات المختبر، lastMatchDoubled، التحدي اليومي، عدادات الإعلانات (التاريخ + العدد + آخر وقت رتيب)، الإعدادات، `rewardedMatchIds` (آخر 50). يُكتب ذرّياً (ملف مؤقت ثم rename) مع `hmac` في الذيل.
- `match_autosave.json`: الحالة الكاملة + الأوامر منذ آخر حفظ؛ يُكتب كل 10 أيام لعبة وعند الإيقاف/الخلفية. عند الاستئناف: إن فشل التحقق → يُتجاهل مع رسالة.
- الترقية: `migrations/v{n}_to_v{n+1}.dart`، لا يُحذف حقل قديم قبل نسختين.

## 6. الاختبارات
- محرك: قواعد الانتشار (أعداد يدوية)، تأثيرات add/mul/set/duration (كل حالات D03)، ترتيب اليوم، الأحداث (scripted بالضبط، random بالوزن/cooldown/once)، النهايات الأربع، الفعل الموجَّه، الحتمية، التسلسل round-trip.
- مدقّق البيانات: كل قاعدة في DATA_SPEC اختبار؛ يشمل hash scenarios.json الثابت.
- محاكاة: `tool/sim` تمرّ على أهداف BALANCE_PLAN (اختبار بطيء، يُشغَّل في G5 وقبل كل release).
- واجهة: widget tests للشاشات، golden لثلاث لغات (RTL) على 1080×1920 و720×1280، اختبار أن كل مفتاح ui_strings مستعمل أو موثَّق.
- إعلانات: نقل test/ads/* كاملاً + ad_security_test.dart؛ اختبارات الاستغلال في BALANCE_PLAN §5 بالخدمة الوهمية.

## 7. الأداء
- رسم الخريطة بـ `CustomPainter` واحد (42 سداسياً + روابط + فقاعات)؛ إعادة الرسم فقط عند تغيّر الحالة أو الحركة (RepaintBoundary). لا كائنات Flame لكل بلاطة.
- Flame تُستعمل للحلقة الزمنية والفقاعات النابضة فقط. الهدف: 60fps على جهاز 2GB، ذاكرة < 150MB، حجم AAB < 60MB (لا صور خريطة، خطوط ≤ 1.5MB، أصوات OGG ≤ 2MB).
- المحرك خطوة اليوم < 2ms؛ التسلسل < 20ms.

## 8. سكربتات البناء والفحص
- `tool/build_release.ps1 -Mode test|live -VersionCode N`: ينظّف، يولّد ARB، يشغّل المدقّق، يبني **release** (لا debug)، ثم يستدعي `verify_apk_ads.py` على الناتج ويفشل عند أي خرق. يرفض `-Mode live` ما لم تُضبط البيئة `ADS_MODE=live` و`ALLOW_LIVE=YES`.
- `verify_apk_ads.py`: يفك AAB/APK (unzip + strings) ويبحث النمط `ca-app-pub-<LIVE_PUB_ID في tool/ads_guard.json>/[0-9]{10}` و`~` للتطبيق؛ في test يفشل عند أي تطابق؛ في live يتحقق من وجود معرّف التطبيق الحي في Manifest فقط؛ يطبع تقريراً.
- `tool/gen_arb.dart` ويُشغَّل قبل كل بناء؛ `flutter analyze` بلا تحذيرات؛ `dart test` و`flutter test`.
- PowerShell 5.1: بلا `&&`؛ استعمال `;` و`if ($LASTEXITCODE -ne 0) { exit 1 }` بعد كل خطوة.

## 9. أمن الإعلانات
- الوضع من `--dart-define=ADS_MODE` (off/test/live، الافتراضي test) ومن `ALLOW_LIVE`. في test: معرّفات Google التجريبية فقط من ads_config.json؛ المعرّفات الحية لا تُكتب في المستودع أبداً (تأتي من `ads_live.local.json` خارج git ولا يُقرأ إلا في live).
- `AdPolicy` (منقول) هو الحَكَم الوحيد: يحمل العدادات والتبريد (ساعة رتيبة)، يرفض أي عرض يخالف السقوف، ويسجّل كل قرار في EconomyLog.
- جهاز المالك يُسجَّل test device عند أول تشغيل (الـ ID يُقرأ من سجل AdMob ويُوضع في `ads_live.local.json`). لا يوجد زر «افتح الإعلانات الحية» في التطبيق.
- UMP: طلب الموافقة قبل أول إعلان، زر خيارات الخصوصية في الإعدادات، لا إعلان قبل اكتمال الموافقة.

## 10. النقل من game-classic (نسخ وتكييف)
| المصدر | الوجهة | التكييف |
|---|---|---|
| lib/ads/* | lib/ads/ | تغيير مفاتيح الحدود إلى ads_config.json، إضافة hooks الأربعة والمستشار والفرصة الثانية |
| test/ads/* + ad_security_test.dart | test/ads/ | تحديث الحدود 8/16/45 |
| tool/build_release.ps1 | tool/ | اسم الحزمة والمفتاح وتمرير ADS_MODE |
| tool/verify_apk_ads.py | tool/ | نفس رقم الناشر |
| docs/ads-compliance.md | docs/ | تحديث قائمة المواضع |
| صفحة الخصوصية (GitHub Pages) | صفحة جديدة بنفس القالب | اسم التطبيق والحزمة والبريد |
القاعدة: يُقرأ الملف الأصلي، يُنسخ، ثم يُعدَّل؛ لا إعادة كتابة من الذاكرة.

## 11. الإصدارات والتوقيع
- `versionCode` يبدأ 1 ويزيد 1 مع كل بناء يُرفع؛ `versionName` 0.1.0 (G4) → 0.5.0 (G7) → 1.0.0 (الإصدار).
- مفتاح رفع جديد: `keytool` يولّده في `%USERPROFILE%\keys\lastsignal-upload.jks`، كلمة المرور في `android/key.properties` (خارج git، في .gitignore) ولا تُطبع في أي رد أو ملف وثائق. Play App Signing مفعّل.
- Tags: `g0-setup` … `g8-store`؛ كل tag بعد نجاح `build_release.ps1 -Mode test`.
- بناء test يحمل لاحقة `-test` في versionName ويُظهر شريط «TEST ADS» أعلى الشاشة.
