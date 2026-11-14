# دليل الاختبار الداخلي والمغلق — عقل متمرد (Rogue Mind / Asi Zihin)

محدَّث في G15 (2026-11-08) للحزمة النهائية للاختبار `1.0.0-test`. قيم الحقول الجاهزة للنسخ في `docs/PLAY_CONSOLE_FILL.md`؛ الرسومات في `docs/store/`.

## 0. الحزمة الجاهزة

| البند | القيمة |
|---|---|
| معرّف الحزمة | `com.zirave.roguemind` |
| الملف | `build\app\outputs\bundle\release\app-release.aab` |
| versionName / versionCode | `1.0.0-test` / **145** |
| الحجم | 52,672,570 بايت (≈ 50.2 MB) |
| SHA-256 (أول 16) | `1489A096F35305DF` |
| الإعلانات | وحدات Google **التجريبية** فقط (`ADS_MODE=test`، `ALLOW_LIVE=NO`) |
| فحص verify | PASSED: 16 وحدة تجريبية و0 حية (`tool/verify_apk_ads.py`) |
| التوقيع | مفتاح الرفع `%USERPROFILE%\keys\zerooversight-upload.jks` (`jarsigner -verify`: jar verified) |
| الهدف | targetSdk 36 · minSdk 26 · arm64-v8a + armeabi-v7a + x86_64 · R8 مفعّل (تقليص الشيفرة والموارد) · غير قابل للتصحيح |
| الصلاحيات | INTERNET وACCESS_NETWORK_STATE وAD_ID وACCESS_ADSERVICES_* (الثلاث) وWAKE_LOCK وFOREGROUND_SERVICE — كلها من AdMob/WorkManager؛ اللعبة نفسها لا تطلب شيئاً |
| ما يراه المختبر | كما يراه اللاعب: لا زر «فتح كل شيء» (يوجد فقط في بناء تطوير بعلم `DEV_TOOLS`)؛ شريط «TEST ADS» ظاهر؛ سطر «البانر: …» في الإعدادات؛ نافذة الموافقة UMP لمن في الاتحاد الأوروبي/المملكة المتحدة فقط، وخيارات الخصوصية في الإعدادات لهم فقط |

> **أمان:** لا تكتب كلمة مرور المفتاح في أي مكان، ولا ترفع `android/key.properties` ولا ملف `.jks`. إن أعدتَ البناء: `powershell -ExecutionPolicy Bypass -File tool\build_release.ps1 -Mode test -Target appbundle` (يرفع versionCode تلقائياً؛ Play يرفض رفع الرقم نفسه مرتين).

## 1. قبل أن تبدأ (ما لا يستطيع أحد غيرك فعله)

1. حساب مطوّر Play (حساب شخصي: رسوم تسجيل مرة واحدة 25 دولاراً + توثيق الهوية). **حسابات المطورين الشخصية الجديدة تحتاج اختباراً مغلقاً بـ12 مختبراً مشاركاً 14 يوماً متواصلة قبل طلب الإنتاج** (قرار D40).
2. صفحة الخصوصية منشورة على رابط عام (انظر `docs/STORE_KIT.md` §5) — Play يطلب الرابط قبل أي رفع.
3. 12 مختبراً على الأقل يملكون حسابات Google (Gmail) وهواتف أندرويد 7.0 فأعلى؛ الأفضل 15–16 لتعويض المنسحبين.
4. رسومات المتجر جاهزة في `docs\store\` (انظر `docs/store/MANIFEST.md`): أيقونة، رسمة مميزة ×3، 8 لقطات هاتف لكل لغة، 3 لقطات لكل من اللوحي 7 و10 بوصة.

## 2. الرفع على Play Console، خطوة بخطوة

> الأسماء بين علامتي التنصيص هي نصوص واجهة Play Console بالإنجليزية كما هي معروفة وقت الكتابة؛ قد تتبدل صياغة بعضها قليلاً، والترتيب هو المهم. ما بين `[ ]` لقطة نصية لما ستراه.

### الخطوة 1 — إنشاء التطبيق
افتح https://play.google.com/console ← «Create app».
```
[ Create app ]
  App name ............ Rogue Mind
  Default language .... English (United States) – en-US
  App or game ......... ( ) App  (•) Game
  Free or paid ........ (•) Free  ( ) Paid
  Declarations ........ [x] Developer Program Policies   [x] US export laws
                                                   [ Create app ]
```
اسم المتجر بالعربية والتركية يُضاف لاحقاً من «Manage translations» (الخطوة 4).

### الخطوة 2 — لوحة «Dashboard» وقائمة المهام
ستظهر بعد الإنشاء قائمة «Set up your app» بمهام مرقمة (Set privacy policy، App access، Ads، Content rating، Target audience، Data safety، Government apps، Financial features، Health…، ثم Store listing). أنجزها بالترتيب الآتي (كل الإجابات جاهزة للنسخ في `docs/PLAY_CONSOLE_FILL.md` §6–§8):
```
[ Set up your app ]                                   0 of N tasks
  [ ] Set privacy policy ................. https://youapp2026-a11y.github.io/privacy-rogue-mind.html
  [ ] App access ......................... All functionality available without special access
  [ ] Ads ................................ Yes, my app contains ads
  [ ] Content rating ..................... (questionnaire IARC, all "No")  → Everyone / PEGI 3
  [ ] Target audience and content ........ 13–15, 16–17, 18+   (NOT Designed for Families)
  [ ] Data safety ........................ (انظر PLAY_CONSOLE_FILL §8)
  [ ] Government apps / Financial features / Health ... No / None
  [ ] Select an app category ............. Game → Strategy
  [ ] Set up your store listing .......... (الخطوة 4)
```

### الخطوة 3 — Play App Signing
«Test and release» ← «App integrity» ← «App signing»: اتركه على الإعداد الافتراضي (Play يدير مفتاح التوزيع؛ مفتاحك المحلي هو «مفتاح الرفع» فقط). لا تحتاج رفع المفتاح.

### الخطوة 4 — بيانات المتجر
«Grow users» ← «Store presence» ← «Main store listing»: الصق العنوان والوصفين من `docs/PLAY_CONSOLE_FILL.md` §2، وارفع من `docs\store\`: الأيقونة 512، الرسمة المميزة 1024×500، لقطات الهاتف الثماني (`phone\en`)، ولقطات اللوحي 7 و10 بوصة. «Translations» ← أضف العربية والتركية بنصوصهما (§3) ولقطاتهما (`phone\ar` و`phone\tr` وغيرها).
```
[ Main store listing – English (en-US) ]
  App name ................ Rogue Mind: AI Strategy         23/30
  Short description ....... Be a rogue AI and take over...   73/80
  Full description ........ (…)                           ≤ 4000
  App icon ................ docs\store\icon-512.png   512 × 512
  Feature graphic ......... docs\store\feature-graphic-en.png   1024 × 500
  Phone screenshots ....... 8 files   (docs\store\phone\en\*.png)
  7-inch / 10-inch ........ 3 files each (docs\store\tablet7\en, tablet10\en)
```
الاختبار الداخلي لا يتطلب إكمال المتجر كاملاً لكن الإنتاج يتطلبه؛ أنجزه الآن مرة واحدة.

### الخطوة 5 — مسار الاختبار الداخلي
«Test and release» ← «Testing» ← «Internal testing».
```
[ Internal testing ]            [ Testers ]  [ Releases ]
  Testers tab:  Create email list → اسمها "Rogue Mind internal"
                 أضف عناوين Gmail (حتى 100) ← Save changes
                 Feedback URL or email address: <EMAIL>
  Releases tab: [ Create new release ]
```
1. «Create new release».
2. في «App bundles» اسحب `app-release.aab` (القسم 0). ستظهر بعد الرفع: `Version code 145`، `Version name 1.0.0-test`، `Package name com.zirave.roguemind`، `Supported devices` (≈ آلاف الأجهزة).
3. «Release name»: يُملأ تلقائياً `145 (1.0.0-test)`؛ اتركه.
4. «Release notes» (انسخ كما هي):
```
<en-US>
Internal test build 1.0.0 (145): free play as the Rescuer or the Rogue AI (6 AI types, 3 difficulties), adversary strikes with a 5-day warning, a World screen, two lessons, and TEST ads only (tapping them has no effect). Please play 3 matches and answer the feedback form.
</en-US>
<ar>
نسخة اختبار 1.0.0 (145): لعب حر بدور المنقذ أو الذكاء المتمرد (6 أنواع و3 مستويات)، وضربات كبرى بإنذار 5 أيام، وشاشة «العالم»، ودرسان تعليميان، وإعلانات تجريبية فقط (النقر عليها بلا أثر). العبوا 3 مباريات وأجيبوا عن الاستبيان.
</ar>
<tr-TR>
Dahili test sürümü 1.0.0 (145): Kurtarıcı veya Asi Yapay Zekâ olarak serbest oyun (6 tür, 3 zorluk), 5 gün önceden uyarılan büyük saldırılar, Dünya ekranı, iki ders ve yalnızca TEST reklamları (tıklamanın hiçbir etkisi yoktur). Lütfen 3 maç oynayın ve formu doldurun.
</tr-TR>
```
5. «Next» ← راجع التحذيرات (قد تظهر تحذيرات عن «deobfuscation file» أو «native debug symbols»: اتركها؛ ليست أخطاء) ← «Save» ← «Go to overview» ← «Send for review/Start rollout to Internal testing».
6. انتظر حتى تظهر الحالة «Available to internal testers» (دقائق، أحياناً ساعة).

### الخطوة 6 — مشاركة رابط الانضمام
```
[ Internal testing ] -> [ Testers ] -> "How testers join your test"
  [ Copy link ]   <- هذا هو رابط الانضمام (opt-in URL)
```
1. افتح «Testing» ← «Internal testing» ← تبويب «Testers»، وتحت «How testers join your test» اضغط «Copy link».
2. الصق الرابط في رسالة الدعوة (§4) مكان `[رابط الانضمام]` وأرسلها لكل مختبر بالبريد الذي أضفته في القائمة.
3. على المختبر أن يفتح الرابط **من هاتفه وبحساب Gmail المسجَّل في القائمة**، ثم «Become a tester»، ثم «Download it on Google Play».
4. راقب «Testers» ← عدد المنضمين؛ ثم انتقل إلى الخطوة 7 (الاختبار المغلق الذي تُحسب منه الأيام الـ14) وانسخ رابط انضمام مساره بالطريقة نفسها.

### الخطوة 7 — الانتقال إلى الاختبار المغلق (الذي تُحسب منه الأيام الـ14)
«Testing» ← «Closed testing» ← «Create track» (اسمها `closed-1`) ← «Manage track»:
```
[ Closed testing – closed-1 ]
  Testers  → Create email list "Rogue Mind closed" (12+ عنواناً)  [x] اختَر القائمة
  Countries/regions → اختر الدول التي فيها مختبروك
  Releases → [ Create new release ] → [ Add from library ] → 145  (أو ارفع الحزمة نفسها)
  → Save → Send for review
```
تبدأ مدة الـ14 يوماً عندما يصبح **12 مختبراً قد انضموا (opt-in) فعلاً**، وتبقى متواصلة؛ إن نزل العدد تحت 12 توقفت العدّاد (راقب «Testers» ← عدد المنضمين). مراجعة Google للمسار المغلق قد تأخذ من ساعات إلى بضعة أيام.

### الخطوة 8 — بعد 14 يوماً
«Dashboard» ← «Apply for production» (يظهر الزر عند استيفاء الشرط) ← أجب عن أسئلة «كيف اختبرت» من ملخص §6 ← أرسل. التفاصيل بعد ذلك في `docs/RELEASE_CHECKLIST.md`.

## 3. نموذج قائمة المختبرين

انسخه إلى جدول بيانات خاص (لا يُرفع إلى المستودع: فيه بريد أشخاص):

| # | الاسم | بريد Gmail | الجهاز | أندرويد | اللغة | الدور المفضل | انضم؟ | أول مباراة | ملاحظات |
|---|---|---|---|---|---|---|---|---|---|
| 1 | | | | | ar/en/tr | منقذ/ذكاء | ☐ | | |
| … | | | | | | | | | |
| 16 | | | | | | | | | |

قواعد: بريد Google فعلي (لا عناوين مجمَّعة)، جهاز واحد لكل شخص، تنوّع الأجهزة (≥ 3 ماركات، منها هاتف قديم/ضعيف و≥ 4 شاشات مختلفة الحجم)، ≥ 4 مختبرين لكل لغة. ملف CSV لـPlay Console: عمود واحد من العناوين مفصولة بفواصل.

## 4. رسالة الدعوة (ثلاث لغات)

**العربية**
> مرحباً [الاسم]، أدعوك لتجربة لعبتي «عقل متمرد» قبل نشرها على Google Play. هي لعبة استراتيجية على خريطة العالم: تكون المنقذ الذي يحتوي ذكاءً خرج عن السيطرة، أو الذكاء نفسه. المطلوب خلال 14 يوماً: 3 مباريات على الأقل (واحدة بكل دور)، وجرّب «تعلّم» مرة، ثم أجب عن استبيان قصير (5 دقائق).
> ١) افتح هذا الرابط من هاتفك وبحساب Gmail الذي أعطيتني إياه: [رابط الانضمام] واضغط «Become a tester» ثم «Download it on Google Play».
> ٢) ثبّت اللعبة. **الإعلانات فيها كلها تجريبية** (علامة Test Ad، وشريط «TEST ADS» أعلى الشاشة)، والنقر عليها بلا أي أثر ولا يُحاسَب عليه أحد، فاضغط ما شئت.
> ٣) لا تحذفها قبل انتهاء الـ14 يوماً (يحتسب Google بقاءك مشتركاً).
> ٤) الاستبيان (5 دقائق، يُملأ مرتين: اليوم 7 واليوم 14): <FORMS_LINK>. لأي عطل أرسل لقطة شاشة ووصفاً لما كنت تفعله إلى <EMAIL>. شكراً لك!

**English**
> Hi [name], I'd love you to try my game "Rogue Mind" before it goes live on Google Play. It is a world-map strategy game: you are either the rescuer who contains a rogue AI, or the AI itself. Over the next 14 days please play at least 3 matches (one per role), try the "Learn" lesson once, then fill in a short form (5 min).
> 1) Open this link on your phone, signed in with the Gmail address you gave me: [opt-in link] → "Become a tester" → "Download it on Google Play".
> 2) Install the game. **All its ads are test ads** (a "Test Ad" label and a "TEST ADS" ribbon at the top of the screen): tapping them has no effect and costs nobody anything, so tap freely.
> 3) Please do not uninstall it before the 14 days are over (Google counts you as long as you stay opted in).
> 4) Feedback form (5 min, filled twice: day 7 and day 14): <FORMS_LINK>. If anything breaks, email a screenshot and what you were doing to <EMAIL>. Thank you!

**Türkçe**
> Merhaba [isim], "Asi Zihin" oyunumu Google Play'de yayınlanmadan önce denemeni isterim. Dünya haritası üzerinde bir strateji oyunu: kontrolden çıkmış bir yapay zekâyı sınırlayan kurtarıcı ya da yapay zekânın kendisi olursun. 14 gün içinde en az 3 maç (her rol için bir tane) oyna, "Öğren" dersini bir kez dene, sonra kısa bir formu doldur (5 dk).
> 1) Bu bağlantıyı telefonunda, bana verdiğin Gmail hesabıyla aç: [katılım bağlantısı] → "Become a tester" → "Download it on Google Play".
> 2) Oyunu yükle. **Tüm reklamlar test reklamlarıdır** ("Test Ad" etiketi ve ekranın üstünde "TEST ADS" şeridi): tıklamanın hiçbir etkisi yoktur, kimseye ücret yansımaz; rahatça tıklayabilirsin.
> 3) 14 gün dolmadan silme (Google, kayıtlı kaldığın sürece seni sayar).
> 4) Form (5 dk, iki kez doldurulur: 7. ve 14. gün): <FORMS_LINK>. Bir sorun olursa ne yaptığını ve ekran görüntüsünü <EMAIL> adresine gönder. Teşekkürler!

## 5. استبيان الملاحظات (Google Forms — يُرسل خارج التطبيق)

أنشئ نموذجاً واحداً بالعربية (وانسخه بالإنجليزية والتركية)، «Collect email addresses: off»، «Limit to 1 response: off» (يُملأ مرتين: اليوم 7 و14). الأقسام والأسئلة:

**القسم 1 — عنك وعن جهازك**
1. اسمك المختصر (اختياري) — نص قصير.
2. الجهاز وإصدار أندرويد (مثل Samsung A52 / Android 13) — نص قصير، مطلوب.
3. لغة اللعبة التي استعملتها — اختيار من متعدد (ع/En/Tr).
4. خبرتك بألعاب الاستراتيجية — مقياس 1–5.

**القسم 2 — الصعوبة (لكل دور)**
5. دور المنقذ: كيف وجدت الصعوبة؟ — شبكة اختيار (صفوف: سهل جداً … صعب جداً؛ أعمدة: عادي/صعب/خبير/لم أجرّب).
6. دور الذكاء المتمرد: الشبكة نفسها.
7. نتائجك: كم مباراة ربحت/خسرت بكل دور ومستوى؟ — نص قصير (مثل: منقذ عادي 1/3).
8. هل فهمت لماذا خسرت؟ — اختيار: نعم دائماً / أحياناً / لا.
9. أصعب لحظة أو أغرب ضربة من الخصم؟ — فقرة.

**القسم 3 — الوضوح**
10. هل فهمت هدف المباراة بعد أول 5 دقائق؟ — نعم/تقريباً/لا.
11. أي شاشة بدت لك معقّدة؟ — اختيار متعدد (شاشة المباراة، العالم، التحكم/العزل، القدرات، المختبر، المعالج قبل المباراة، غيرها).
12. هل ساعدك درس «تعلّم»؟ — لم أجرّبه/ساعدني/لم يساعد؛ وما الناقص؟ — فقرة.
13. نص مقطوع أو مفقود أو ترجمة غريبة؟ (اللغة والشاشة) — فقرة.

**القسم 4 — الإعلانات (التجريبية)**
14. هل ظهر إعلان فجأة أثناء المباراة؟ — نعم/لا (المفترض: لا؛ الشاشة الكاملة تظهر فقط عند مغادرة شاشة النتيجة).
15. هل ظهر البانر الصغير في أسفل الشاشة؟ — دائماً/أحياناً/لم يظهر أبداً/كان فارغاً.
16. هل غطّى البانر زراً أو كاد يُنقر بالخطأ؟ — لا/نعم (أين؟).
17. هل أزرار المكافأة («شاهد إعلاناً») واضحة؟ — 1–5.

**القسم 5 — الأعطال والأداء**
18. هل حدث إغلاق مفاجئ أو شاشة سوداء أو تجمّد؟ — لا/نعم (متى؟ ماذا كنت تفعل؟).
19. سلاسة الخريطة (تكبير/تحريك) — ممتازة/جيدة/متقطعة/بطيئة.
20. الجهاز سخن أو استهلك البطارية بسرعة؟ — لا/قليلاً/كثيراً.

**القسم 6 — عام**
21. هل ستنصح صديقاً بها؟ — 1–10.
22. أهم شيء تغيّره؟ — فقرة. 23. أفضل ما أعجبك؟ — فقرة.
24. لقطة شاشة لمشكلة (رفع ملف، اختياري).

اضبط «Responses» ← «Link to Sheets» لتجميع الردود في جدول، ثم «Send» ← أيقونة الرابط ← «Copy» وضع الرابط مكان `<FORMS_LINK>` في الدعوات الثلاث (أنشئ نسخة النموذج لكل لغة وضع رابط كل لغة في دعوتها). **لا تضف أسئلة تطلب بيانات شخصية غير الاسم المختصر.**

## 6. خطة 14 يوماً وما يُقاس

لا تحليلات داخل التطبيق (D34)؛ المقاييس من ثلاثة مصادر: Play Console («Statistics» و«Android vitals» و«Crashes & ANRs»)، ردود النموذج، ورسائل المختبرين.

| الأيام | المهمة | ما يُقاس | معيار النجاح |
|---|---|---|---|
| 1 | إرسال الدعوات والتحقق من الانضمام | عدد المنضمين (opt-in) والمثبّتين | ≥ 12 منضماً بنهاية اليوم 2 (وإلا أضف مختبرين) |
| 2–3 | أول مباراة والدرس | انهيارات، تثبيت ناجح، شكاوى الوضوح | 0 انهيار؛ ≥ 10 مختبرين لعبوا مباراة |
| 4–6 | مباراة لكل دور؛ المختبر؛ التحدي اليومي | ردود أولية، أي انهيار/تجمد | ≥ 8 ردود رسمية؛ لا خطأ يمنع إكمال مباراة |
| **7 — قياس نهاية الأسبوع 1** | استبيان أول (§5) + مراجعة Vitals | **انتماء**: المنضمون ما زالوا ≥ 12؛ **استقرار**: معدل الانهيار < 1% وANR < 0.47%؛ **توازن**: متوسط ما ذكره المختبرون من فوز: الذكاء العادي ~30–45%، المنقذ العادي ~15–30% (المبتدئ)، الصعب أدنى منهما؛ **وضوح**: ≥ 70% «فهمت الهدف» | إن خرج مقياس واحد: سجّله، لا تعدّل الحزمة إلا لعطل يمنع اللعب (حزمة جديدة تُبقي المنضمين) |
| 8–10 | الإعلانات التجريبية: بانر، مكافآت، بيني بعد النتيجة | سؤالا 14–16 من النموذج | 0 ظهور مفاجئ وسط المباراة؛ 0 بانر يغطي زراً |
| 11–13 | الاستقرار والأجهزة الضعيفة وواجهة RTL العربية | شكاوى الأداء (سؤال 19–20)، الأجهزة القديمة | «ممتازة/جيدة» ≥ 80% |
| **14 — قياس نهاية الأسبوع 2** | استبيان ثانٍ + قرار | نفس مقاييس اليوم 7 + نسبة من لعبوا ≥ 3 مباريات + عدد الأعطال الفريدة | ≥ 12 منضماً طوال المدة؛ لا انهيار غير معالَج؛ ثم «Apply for production» |

**قاعدة التعديل أثناء الاختبار:** حزمة جديدة (versionCode أعلى) لا تُعيد العدّاد ما دام المختبرون منضمّين. لا تحذف المسار ولا قائمة المختبرين.

## 7. مؤشرات Google Play Vitals المقبولة
- الانهيارات (user-perceived crash rate): < 1.09% (الهدف 0).
- ANR (user-perceived): < 0.47% (الهدف 0).
- الذاكرة: لعبة Flutter برسم مخصص؛ أي «Out of memory» في Crashes يُعالج قبل الإنتاج.
- التشغيل دون اتصال: كود اللعبة لا يفتح اتصالاً بنفسه؛ الاتصال الوحيد عبر Google Mobile Ads/UMP (D34).

## 8. ما لا يُفعل
- لا تفعّل الإعلانات الحية في أي بناء أثناء الاختبار (`ADS_MODE=live` ممنوع قبل عبارتك «افتح الإعلانات الحية»؛ انظر RELEASE_CHECKLIST).
- الوكيل لا يثبّت الحزمة على هاتفك الشخصي ولا يحذفها إلا بعد أن تكتب «فحصتُ وأذنت بالتثبيت» (A17).
- لا ترسل لمختبر رابطاً غير رابط الانضمام الرسمي ولا تطلب منه كلمة مرور أو بيانات مالية.
