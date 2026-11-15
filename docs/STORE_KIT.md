# حزمة المتجر — Google Play (عقل متمرد)

محدَّث في G12 (2026-11-06). النصوص الكاملة وإجابات Play Console في `docs/STORE_SUBMISSION.md`؛ خطوات الرفع والاختبار في `docs/INTERNAL_TEST.md`؛ ما بعد 28 نوفمبر في `docs/RELEASE_CHECKLIST.md`.

## 1. الاسم
القرار النهائي (G11h، يلغي D30): **Rogue Mind** (ar «عقل متمرد» · tr «Asi Zihin»)؛ الحزمة `com.zirave.roguemind`. المصدر الوحيد للاسم وعناوين المتجر والوصف القصير: `tool/app_name.json` (ثم `tool\gen_l10n.ps1`).
- عنوان المتجر (≤ 30): en «Rogue Mind: AI Strategy» (23) · ar «عقل متمرد: استراتيجية ذكاء» (26) · tr «Asi Zihin: Yapay Zekâ Strateji» (30).
- فحص تشابه الاسم في Play: على المالك (STORE_SUBMISSION §2).
- الكلمات المفتاحية المدمجة في النص: strategy, AI, simulation, world map, offline, Arabic / استراتيجية، ذكاء اصطناعي، محاكاة / strateji, yapay zekâ, simülasyon.

## 2. النصوص
العنوان والوصف القصير والوصف الكامل بالثلاث لغات: STORE_SUBMISSION §1 (≤ 4000 حرف لكل وصف، الأطوال مفحوصة). الفقرة عن الإعلانات صريحة: بانر صغير أسفل الشاشة + مكافأة اختيارية + بيني عند مغادرة النتيجة فقط.

## 3. الرسومات
| الأصل | المسار | المواصفة |
|---|---|---|
| الأيقونة | `docs/store/icon-512.png` (نسخة `store\icon-512.png`) | 512×512 PNG بلا شفافية ولا زوايا مدوّرة؛ الكرة الذهبية وشبكتها على الأزرق الداكن (الشعار «A»). المصدر الوحيد: `docs/store/brand/rogue-mind-icon-A.svg`، وتُولَّد كل الأحجام بـ `python tool/gen_logo.py` |
| الرسمة المميزة | `store\feature-graphic-1024x500.png` (en) و`-ar` و`-tr` | 1024×500؛ الشعار + الاسم + شعار قصير؛ بلا لقطات أجهزة |
| لقطات أفقية | `store\screenshots\<ar\|en\|tr>\landscape\NN_*.png` | **1920×1080**، 8 لكل لغة = 24؛ لقطات حقيقية للبناء الحالي (لا رسم ولا تركيب). **G15:** النسخ الجاهزة لـPlay (24-bit بلا شفافية) في `docs\store\` (`python tool\export_play_assets.py`) مع لقطات اللوحي 7/10 بوصة (`STORE_FORM=tablet7|tablet10`) |
| لقطات عمودية | `store\screenshots\<ar\|en\|tr>\portrait\NN_*.png` | **1080×1920**، 6 لكل لغة = 18؛ إطار بعنوان وعلامة الاسم حول اللقطة الأفقية نفسها (لأن اللعبة أفقية فقط) |

المشاهد الست: 01 المنقذ في مباراة جارية · 02 الذكاء المتمرد في مباراة جارية · 03 قرار/ضربة كبرى · 04 القدرات · 05 شاشة العالم · 06 لوحة المختبر في معالج المباراة (القائمة الرئيسية قائمة أزرار بلا واجهة للتحدي اليومي فلم تُصوَّر). العناوين على الإطار العمودي (en): Contain the spread before control is lost / Or play the AI and slip past oversight / Every decision has a price, every strike a warning / Two roles, ten paths, fifty-two abilities / Read the whole world at a glance / Set up your lab before every match (ar وtr في `tool/gen_store_graphics.py`).

**التوليد (من جذر المستودع):**
```powershell
$env:STORE_SHOTS='1'; flutter test test/store/store_shots_test.dart   # يكتب اللقطات الأفقية الـ18 (golden حقيقي بخط Segoe UI)
python tool/gen_store_graphics.py all                                  # الأيقونة والرسمة (3 لغات) والإطارات العمودية
```
بلا `STORE_SHOTS=1` يُتخطى الاختبار فلا يكتب شيئاً. بناء TEST: لا يظهر شريط «TEST ADS» في الاختبار (الإعلانات مزيّفة في الـgolden).

## 4. التصنيف وسلامة البيانات
IARC (إجابات «لا» كلها، النتيجة المتوقعة 3+) وData safety (مطابقة لـD35: الموقع التقريبي والتفاعل والتشخيص ومعرّف الجهاز عبر AdMob فقط) والفئة المستهدفة 13+ بلا «Designed for Families»: STORE_SUBMISSION §3–§5.

## 5. سياسة الخصوصية ونشرها على GitHub Pages
الملف `site/privacy-rogue-mind.html` (صفحة واحدة بثلاث لغات: #en #ar #tr) بالاسم الجديد، حُدِّث 2026-11-06 ليذكر البانر. الرابط المعتمد في Play: `https://youapp2026-a11y.github.io/privacy-rogue-mind.html`.

خطوات النشر (يفعلها المالك؛ لا حاجة لأي مفتاح):
1. المستودع `youapp2026-a11y.github.io` **موجود أصلاً** وفيه سياسة خصوصية للعبة أخرى (`privacy.html`): لا تنشئه ولا تستبدل ملفاً فيه؛ أضف ملفاً جديداً باسم `privacy-rogue-mind.html` فقط.
2. من جذر مشروع اللعبة:
```powershell
git clone https://github.com/youapp2026-a11y/youapp2026-a11y.github.io.git ..\pages
Copy-Item site\privacy-rogue-mind.html ..\pages\privacy-rogue-mind.html
cd ..\pages
git add privacy-rogue-mind.html
git commit -m "Rogue Mind privacy policy"
git push origin main
```
3. على GitHub: المستودع ← «Settings» ← «Pages» ← «Build and deployment» ← Source: **Deploy from a branch**، Branch: **main**، المجلد **/ (root)** ← Save. انتظر 1–10 دقائق حتى يظهر «Your site is live at …».
4. افتح الرابط في المتصفح وتحقق: العنوان «Rogue Mind — Privacy Policy»، والروابط #ar و#tr تعمل، وبريد التواصل صحيح، وسطر البانر ظاهر. ثم الصق الرابط في Play Console (App content ← Privacy policy) وفي صفحة المتجر.
5. إن كان اسم الحساب أو الرابط مختلفاً فعدّله في `docs/STORE_SUBMISSION.md` والدليلين فقط: التطبيق لا يحمل الرابط (زر «سياسة الخصوصية» في الإعدادات يعرض النص داخل نافذة)، فلا شيء يُعدَّل في `lib/` ولا حاجة لبناء جديد.
تحديث الصفحة لاحقاً: عدّل `site/privacy-rogue-mind.html`، حدّث تاريخ «آخر تحديث» في اللغات الثلاث، ثم أعد الخطوتين 2 (commit/push) فقط.

## 6. الاختبار المغلق (12 مختبراً × 14 يوماً، D40)
الخطوات والقوائم والدعوة والاستبيان والخطة: `docs/INTERNAL_TEST.md`. البناء المستعمل `test` فقط طوال الاختبار.

## 7. AdMob بعد انتهاء التعليق (بعد 28 نوفمبر 2026)
القائمة الكاملة بما يُفعل وما لا يُفعل أبداً: `docs/RELEASE_CHECKLIST.md`.
