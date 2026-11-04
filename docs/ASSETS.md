# الأصول — ما يُنزَّل، وما يُرسم، وكيف يُتحقق من الترخيص

قاعدة ملزمة: لا يُستعمل أصل قبل أن يفتح الوكيل صفحة التنزيل الفعلية، يقرأ الترخيص، ويسجّل في `data/assets_manifest.json` الحقول: اسم الأصل، الرابط الفعلي، الترخيص كما ورد في الصفحة، تاريخ التحقق، هل يلزم إسناد. إن كان الترخيص غير CC0/ملك عام/OFL ولم يوجد بديل → CC BY مع إدراج الإسناد في شاشة «الشكر والتراخيص». أي أصل تعذّر التحقق منه لا يُحزَّم.

درجات الثقة: عالية = أعرف الرابط والترخيص جيداً؛ متوسطة = أعرف المصدر والترخيص لكن الرابط قد يختلف؛ منخفضة = عبارة بحث فقط.

## 1. الخطوط (OFL 1.1 — نشر تجاري بلا إسناد في الواجهة)
| الأصل | الرابط / البحث | الترخيص | الثقة | يتحقق الوكيل من | المسار | البديل |
|---|---|---|---|---|---|---|
| Noto Sans Arabic | https://fonts.google.com/noto/specimen/Noto+Sans+Arabic | OFL 1.1 | عالية | زر Download family؛ وجود OFL.txt في الحزمة؛ أوزان Regular/Bold | assets-src/fonts/NotoSansArabic-{Regular,Bold}.ttf | Cairo |
| Noto Sans (Latin + Turkish) | https://fonts.google.com/noto/specimen/Noto+Sans | OFL 1.1 | عالية | يغطي ş ğ İ ı ç ö ü؛ OFL.txt | assets-src/fonts/NotoSans-{Regular,Bold}.ttf | Inter (OFL) |
| Cairo (بديل عربي/لاتيني) | https://fonts.google.com/specimen/Cairo | OFL 1.1 | عالية | تغطية الحروف التركية قبل اعتماده | assets-src/fonts/Cairo-*.ttf | — |
- يُحزَّم وزنان فقط لكل خط (Regular, Bold) لتقليل الحجم؛ `flutter build` يضغطها. نسخة OFL تُدرج في شاشة التراخيص (مطلوب بموجب OFL عند التوزيع).

## 2. الأيقونات
| الأصل | المصدر | الترخيص | الثقة | التحقق | ملاحظة |
|---|---|---|---|---|---|
| Material Icons (خط مدمج في Flutter) | حزمة Flutter نفسها (`Icons.*`) | Apache 2.0 | عالية | ملف LICENSE في flutter SDK | لا تنزيل؛ قائمة الأسماء في GAME_DESIGN §14 |
- أيقونات اللعبة (الفئات العشر، الأحداث، الأدوار، العملات) كلها Material Icons بألوان الفئات. لا حزمة أيقونات خارجية. إن احتيج شكل خاص (شعار التطبيق) فيُرسم بـ CustomPainter/SVG داخلي من تأليف الوكيل (ملكية المالك).

## 3. الأصوات
| الأصل | الرابط / البحث | الترخيص | الثقة | التحقق | المسار | البديل |
|---|---|---|---|---|---|---|
| Kenney — Interface Sounds (نقر، تأكيد، خطأ) | https://kenney.nl/assets/interface-sounds | CC0 | متوسطة | صفحة الأصل تذكر CC0؛ ملف License.txt داخل الحزمة | assets-src/sfx/kenney-interface/ | Kenney UI Audio |
| Kenney — UI Audio | عبارة بحث: "kenney ui audio cc0" | CC0 | متوسطة | نفس الأعلى | assets-src/sfx/kenney-ui-audio/ | — |
| موسيقى محيطة هادئة (مسار واحد 2–3 دقائق، حلقة) | عبارة بحث: "opengameart ambient loop cc0" (فلتر الترخيص CC0 في OpenGameArt) | CC0 | منخفضة | صفحة المسار تعرض CC0 صراحةً؛ لا عيّنات غير مرخصة داخله | assets-src/music/ambient_loop.ogg | إن لم يوجد CC0 مناسب: مسار CC BY من OpenGameArt مع إسناد، أو بلا موسيقى في الإصدار الأول |
- التحويل: كل الأصوات إلى OGG Vorbis 44.1kHz mono (sfx) / stereo (موسيقى) بسكربت ffmpeg محلي؛ الهدف ≤ 2MB إجمالاً. أسماء الملفات: ui_tap, ui_buy, ui_event, ui_bubble, ui_win, ui_lose, music_ambient.

## 4. الخريطة
- الخريطة (A14/D66، تحلّ محل السداسية): مضلعات 42 منطقة مشتقة من **Natural Earth** (admin-0 countries، مقياس 1:110m، **ملك عام**). المصدر: https://www.naturalearthdata.com (نُزِّل الملف `ne_110m_admin_0_countries.geojson`، ≈ 820 KB، من المستودع الرسمي nvkelso/natural-earth-vector). لا يُضمَّن الملف الأصلي في git (`tool/geo/ne/` مُتجاهَل)؛ المُشتق المبسّط فقط في data/regions.json (polygon وcentroid) وفي tool/geo/world_regions.json (≈ 50 KB). التوليد: `python -I tool/geo/build_world.py` ثم `python -I tool/geo/apply_regions.py`. تُدمج الدول بالاتحاد الهندسي (لا خط داخلي في المنطقة المدمجة)، وتُبسَّط بـ coverage_simplify (0.45°) فتبقى الحدود المشتركة متطابقة. تايوان لا تُرسم ولا تُسمّى. لا أعلام ولا رموز؛ الاسم فقط.
- اللون: خلفية بحر #0F1B2D، قارات بألوان regions.json، حضور الذكاء بنفسجي #8E6CF6 متدرج، الرقابة أزرق #4CC3FF، الضباب نقش #FFFFFF بشفافية 12%، الفقاعة #FFD166، التنبيه #FF6B6B.
- الهوية البصرية: أساسي #4CC3FF، ثانوي #8E6CF6، تحذير #FF6B6B، نجاح #5CDB95، نص #EAF2FF، سطح #16243A. الأيقونات 24dp/32dp.

## 5. رسوم المتجر (تُولَّد محلياً)
- `tool/gen_store_graphics.py` (Pillow) يرسم: أيقونة 512×512 (شعار «إشارة» هندسية: دائرة بثلاث موجات + سداسي)، رسمة مميزة 1024×500، وخلفيات اللقطات. كلها من تأليف الوكيل → ملكية المالك. لا صور من الإنترنت.

## 6. ما يُنزَّل يدوياً (المالك)
1. الخطوط (3 حزم) → `assets-src/fonts/`.
2. حزمتا Kenney → `assets-src/sfx/`.
3. مسار موسيقى واحد (اختياري) → `assets-src/music/`.
بعدها يكتب المالك «الأصول موضوعة» ويشغّل الوكيل `tool/process_assets.ps1` (تحويل ونسخ إلى assets/ وتحديث assets_manifest.json وشاشة التراخيص).

## 7. أصول G11 (نُزِّلت في G11b بإذن المالك D91؛ كلها محقَّقة في 2026-11-05)

| الأصل | المصدر | الترخيص كما يُرى | المسار | ملاحظة |
|---|---|---|---|---|
| **صورة الأرض** NASA Blue Marble: Next Generation with Topography and Bathymetry (أبريل، 5400×2700) | https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/base-topography-bathymetry/ ← `world.topo.bathy.200404.3x5400x2700.jpg` على assets.science.nasa.gov | **NASA Images and Media Usage Guidelines**: «NASA content … generally are not subject to copyright in the United States»، مع «NASA should be acknowledged as the source». لا استعمال لشعار NASA. صفحة الصورة لا تحمل علامة طرف ثالث | `assets/map/blue_marble.jpg` (3600×1410، قص خط العرض 84°…−57° الموافق لـ`WorldGeometry`، JPEG جودة 80، 609 KB) | المصدر الأصلي 2.4 MB لا يُضمَّن. الشكر: «Earth imagery: NASA Earth Observatory, Blue Marble: Next Generation (Reto Stöckli)» في الإعدادات |
| **الأيقونات** (79) game-icons.net | https://game-icons.net — مستودع https://github.com/game-icons/icons (ملف `license.txt` نُسخ إلى `assets/icons/LICENSE.txt`) | **CC BY 3.0** (ويستثني CC0 لمساهمَين لا نستعمل منهما شيئاً)؛ نصه: «Please, include a mention "Icons made by {author}"» | `assets/icons/<id>.svg` و`assets/icons/CREDITS.json` (لكل أيقونة: المصدر، المؤلف، الترخيص، الرابط) | 7 مؤلفين: Delapouite (45) وLorc (27) وSkoll (3) وPriorBlue وGuard13007 وLord Berandas وSbed (1). سكربت التنزيل `tool/fetch_icons.py` (تُرسم بالكود من مسارات SVG؛ لا حزمة SVG). شاشة الشكر في الإعدادات تعدّ المؤلفين |
| **موسيقى هادئة** «Deep Humidity» | https://opengameart.org/content/deep-humidity (ملف deep-humidity.ogg، 473 KB) | صفحة العنصر: **License(s): CC0** (المرفِع TinyWorlds؛ ملاحظة المؤلف: روابط مواردها، لا شرط ترخيصي) | `assets/music/calm.ogg` (131 ث، أحادي 44.1 kHz) | حلقة هادئة |
| **موسيقى متوترة** «EmptyCity: Background Music» | https://opengameart.org/content/emptycity-background-music (ملف EmptyCity.ogg، 2.0 MB) | صفحة العنصر: **License(s): CC0** (المرفِع yd؛ مشروع OTS/OGA-Jam-2018) | `assets/music/tense.ogg` (100 ث، استريو 44.1 kHz) | طبقة التوتر، يمازجها المحرك الصوتي بحسب الخطر |
- مرفوض لحجمه: «Cold Silence» (CC0، 5.1 MB). حجم الموسيقى الإجمالي 2.4 MB (ضمن 4 MB). الموسيقى CC0 فلا يلزم شكر، ويُذكر المصدر في شاشة الشكر تطوعاً.
- اسم اللعبة وأي نص ظاهر لا يُؤخذ من هذه الأصول؛ لا أسماء ولا رسوم ولا ألوان من اللعبة المرجعية.
