# Rogue Mind · عقل متمرد · Asi Zihin

[English](#english) · [العربية](#العربية)

## English

**Rogue Mind** is an offline strategy game on a real world map (Flutter + Flame, Android). An AI has slipped its leash and spreads from country to country. Play the **Rescuer** and contain it (investigate, isolate, keep authority up and panic down), or play the **Rogue AI** and win your autonomy before containment completes. Two roles, six AI types, three difficulties, six hand-written scenarios, a permanent lab, a daily challenge, and two interactive lessons. English, Arabic (RTL) and Turkish. No account, no server; the only network traffic is Google AdMob (test ads in every build of this repository).

### Structure
| Path | What |
|---|---|
| `packages/engine/` | Pure-Dart simulation engine (rules, commands, validator). No Flutter. |
| `lib/` | The app: UI, map, services, ads, l10n, lessons. |
| `data/` | Every balance number, price, ad limit and text table (JSON, the single source). `scenarios.json` is frozen (SHA-256 in `CLAUDE.md`). |
| `tool/` | Build script, data validator, l10n generator, balance simulator (`tool/sim/`), store-graphics scripts. |
| `test/`, `packages/engine/test/` | Flutter and engine tests. |
| `docs/` | Design, decisions log (`DECISIONS_LOG.md`), calibration reports, store and closed-test guides. |
| `store/`, `docs/store/`, `site/` | Store graphics and the privacy page. |

### Build (no keys needed to run or test)
```bash
flutter pub get
dart run tool/gen_arb.dart && flutter gen-l10n      # generate the localizations
dart run packages/engine/bin/validate.dart data     # validate the data
(cd packages/engine && dart test)                   # engine tests
flutter test                                        # app tests
flutter run                                         # debug run (test ads)
```
A signed release needs your own upload key: copy nothing from this repo, create `android/key.properties` (git-ignored) pointing at your `.jks`, then
```powershell
powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Mode test
```
`-Mode test` (the default) builds with Google's **test** ad units only and verifies the APK/AAB contains no live ad unit (`tool/verify_apk_ads.py`). Live ads need explicit flags and a private `ads_live.local.json` that is never committed.

### Documentation
Start with `docs/00_INDEX.md`; design in `docs/GAME_DESIGN.md`; decisions in `docs/DECISIONS_LOG.md`; where the project stands in `docs/resume-from-here.md`; store and testing guides in `docs/PLAY_CONSOLE_FILL.md` and `docs/INTERNAL_TEST.md`.

## العربية

**عقل متمرد** لعبة استراتيجية تعمل دون إنترنت على خريطة حقيقية للعالم (Flutter + Flame، أندرويد). ذكاء اصطناعي أفلت من قيوده وينتشر من بلد إلى بلد. العب **المنقذ** واحتوِه (تحقيق وعزل وحفاظ على السلطة وخفض الذعر)، أو العب **الذكاء المتمرد** واكسب استقلالك قبل اكتمال الاحتواء. دوران، ستة أنواع من الذكاء، ثلاث صعوبات، ستة سيناريوهات مكتوبة، مختبر دائم، تحدٍّ يومي، ودرسان تفاعليان. العربية (من اليمين إلى اليسار) والإنجليزية والتركية. بلا حساب ولا خادم؛ الاتصال الوحيد عبر Google AdMob (إعلانات تجريبية في كل بناء من هذا المستودع).

### البنية
| المسار | المحتوى |
|---|---|
| `packages/engine/` | محرك المحاكاة بـDart خالص (القواعد والأوامر والمدقّق) بلا Flutter. |
| `lib/` | التطبيق: الواجهة والخريطة والخدمات والإعلانات والترجمة والدروس. |
| `data/` | كل أرقام التوازن والأسعار وحدود الإعلانات والنصوص (JSON، المصدر الوحيد). `scenarios.json` مجمَّد (SHA-256 في `CLAUDE.md`). |
| `tool/` | سكربت البناء والمدقّق ومولّد الترجمة ومحاكي التوازن (`tool/sim/`) وسكربتات رسومات المتجر. |
| `test/` و`packages/engine/test/` | اختبارات التطبيق والمحرك. |
| `docs/` | التصميم وسجل القرارات (`DECISIONS_LOG.md`) وتقارير المعايرة وأدلة المتجر والاختبار المغلق. |
| `store/` و`docs/store/` و`site/` | رسومات المتجر وصفحة الخصوصية. |

### البناء (لا حاجة لأي مفتاح للتشغيل والاختبار)
```bash
flutter pub get
dart run tool/gen_arb.dart && flutter gen-l10n      # توليد الترجمات
dart run packages/engine/bin/validate.dart data     # فحص البيانات
(cd packages/engine && dart test)                   # اختبارات المحرك
flutter test                                        # اختبارات التطبيق
flutter run                                         # تشغيل تجريبي (إعلانات تجريبية)
```
البناء الموقَّع يحتاج مفتاح رفعك أنت: أنشئ `android/key.properties` (مستثنى من git) يشير إلى ملف `.jks` الخاص بك، ثم:
```powershell
powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Mode test
```
الوضع `test` (الافتراضي) يبني بوحدات Google **التجريبية** فقط ويتحقق أن الحزمة لا تحوي أي وحدة إعلان حية (`tool/verify_apk_ads.py`). الإعلانات الحية تحتاج أعلاماً صريحة وملف `ads_live.local.json` خاصاً لا يُرفع أبداً.

### الوثائق
ابدأ من `docs/00_INDEX.md`؛ التصميم في `docs/GAME_DESIGN.md`؛ القرارات في `docs/DECISIONS_LOG.md`؛ حالة المشروع في `docs/resume-from-here.md`؛ أدلة المتجر والاختبار في `docs/PLAY_CONSOLE_FILL.md` و`docs/INTERNAL_TEST.md`.
