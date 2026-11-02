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
- لا أصل خارجي: الخريطة سداسية تُرسم إجرائياً من data/regions.json (D01). لا بيانات جغرافية حقيقية، فلا خطر أسماء أو حدود.
- اللون: خلفية بحر #0F1B2D، قارات بألوان regions.json، حضور الذكاء بنفسجي #8E6CF6 متدرج، الرقابة أزرق #4CC3FF، الضباب نقش #FFFFFF بشفافية 12%، الفقاعة #FFD166، التنبيه #FF6B6B.
- الهوية البصرية: أساسي #4CC3FF، ثانوي #8E6CF6، تحذير #FF6B6B، نجاح #5CDB95، نص #EAF2FF، سطح #16243A. الأيقونات 24dp/32dp.

## 5. رسوم المتجر (تُولَّد محلياً)
- `tool/gen_store_graphics.py` (Pillow) يرسم: أيقونة 512×512 (شعار «إشارة» هندسية: دائرة بثلاث موجات + سداسي)، رسمة مميزة 1024×500، وخلفيات اللقطات. كلها من تأليف الوكيل → ملكية المالك. لا صور من الإنترنت.

## 6. ما يُنزَّل يدوياً (المالك)
1. الخطوط (3 حزم) → `assets-src/fonts/`.
2. حزمتا Kenney → `assets-src/sfx/`.
3. مسار موسيقى واحد (اختياري) → `assets-src/music/`.
بعدها يكتب المالك «الأصول موضوعة» ويشغّل الوكيل `tool/process_assets.ps1` (تحويل ونسخ إلى assets/ وتحديث assets_manifest.json وشاشة التراخيص).
