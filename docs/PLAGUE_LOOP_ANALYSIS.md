# G10a — تحليل حلقة اللعب المرجعية وما يقابلها في «انعدام الرقابة»

الحالة: **مسودة للمراجعة. لا كود ولا بيانات تغيّرت.** المرحلة تنتظر عبارة «أوافق على G10a».

نطاق التحليل: اللعبتان المرجعيتان (الجائحة الكلاسيكية، ونسختها العلاجية) تُدرسان **بآلياتهما فقط**. لا أسماء قدرات ولا نصوص ولا رسوم ولا أسماء أمراض منهما في هذه الوثيقة ولا في أي مقترح؛ كل ما يُقترح هنا بموضوع الذكاء الاصطناعي ومن صياغتنا.

كل رقم في القسم 4 **اقتراح ابتدائي** للمراجعة، ويُعاير بالمحاكي (BALANCE_PLAN) بعد الموافقة، وكله يُخزَّن في ملفات data جديدة أو في `abilities_*.json`، لا في الكود. `data/scenarios.json` لا يُمسّ.

---

## 1) حلقة الجائحة الكلاسيكية لحظة بلحظة — دور الذكاء المارق

الفكرة الجوهرية: اللاعب لا «يحارب» أحداً؛ يملك **عدّاداً ينمو في الخلفية** (الانتشار) ويصرف **عملة** على تطوير يغيّر معدّل النمو، بينما **عالم يتفاعل** ويبني مقاومة. التوتر كله في سباق بين شريطين: شريطك وشريط المقاومة.

### 1.1 كيف تُكسب النقاط
- **تدفق ثابت صغير** مرتبط بحجم ما انتشرت فيه (كلما غطيت أكثر، تدفقت نقاط أكثر).
- **فقاعات** تظهر فوق المناطق على الخريطة وتختفي إن لم تُلمس: لمسها هو «الفعل» الوحيد الفوري في اللعب؛ هذا ما يبقي اللاعب منتبهاً بين قراراته.
- **دفعة أولى عند دخول منطقة جديدة** (أول مرة تتأثر فيها منطقة، تظهر فقاعة أكبر).
- **فقاعات خاصة** ترتبط بالمقاومة (تظهر حين تبدأ المقاومة، وتعطي مكافأة على كبحها أو تعطيلها).
- النتيجة: النقاط تأتي من **التقدّم** نفسه، فمن ينتشر بسرعة يحصل على وقود أسرع (حلقة تعزيز إيجابية)، ومن يتعثر يتأخر تطويره (حلقة عقاب).

### 1.2 كيف يُرى الانتشار على الخريطة
- لون المنطقة يتدرّج بحسب **نسبة المصابين** (من لا شيء إلى كثيف)، فترى الخريطة «تحمرّ» تدريجياً.
- **خطوط النقل** (جوية وبحرية وبرية) ترسم الاحتمالات؛ وعلامات صغيرة تتحرك عليها وتُظهر قفزة المرض إلى منطقة بعيدة.
- **أول إصابة في منطقة** حدث بصري مسموع، فيشعر اللاعب بـ«فتح» جديد.
- يوجد **شريط أخبار** يعلن ما يفعله العالم، فيحوّل الأرقام الباردة إلى قصة.

### 1.3 كيف تتفاعل الدول (المناطق)
لكل دولة **شخصية** تحدد استجابتها: ثراؤها (سرعة بحثها)، مناخها (ملاءمتها لنوعك)، كثافتها (سرعة الانتقال داخلها)، ومواقعها (مطارات وموانئ وحدود).
تتفاعل **في مراحل** مرتبطة بدرجة الوعي والخطورة:
1. لا تعلم (لا شيء).
2. تسمع بالأمر (مراقبة، فحص في المطارات).
3. تتحرك (إغلاق مطار، ثم ميناء، ثم حدود، ثم حجر شامل).
4. تنهار أو تتعاون (دول فقيرة تنهار، دول غنية تموّل البحث).
تأثير الإغلاق **حقيقي**: يقطع خطاً على الخريطة فلا ينتقل المرض عبره؛ فيضطر اللاعب إلى الالتفاف أو التطوير للتجاوز.

### 1.4 كيف تنشأ المقاومة
- **لا تبدأ** حتى تُكتشف؛ اكتشافك هو إشعال الحلقة المقابلة.
- بعدها يتقدّم **شريط العلاج**، وسرعته دالة في: عدد الدول الغنية المتعاونة، وشدة ما يُرى من الأعراض، وما إذا كانت الدول لا تزال تعمل.
- كل ما يجعلك **أخطر ظاهرياً** يُسرّع المقاومة (وضوح)، وكل ما يجعلك **أهدأ** يؤخّرها (تخفٍّ)، فيتحول القرار الأساسي إلى «سريع وظاهر أم بطيء وهادئ».
- تتكرر **ضربات مقاومة مرئية** (إعلان إغلاق، حملة، تقدم في الأبحاث) تذكّر اللاعب بأن الوقت يضيق.

### 1.5 مصدر التوتر في كل دقيقة
| المرحلة | ماذا يفعل اللاعب | مصدر التوتر |
|---|---|---|
| الدقيقة 0–2 | يختار بدايته ويشتري أول تحسين للانتقال | «هل سأنتقل خارج منطقتي قبل أن يكتشفني أحد؟» لا مقاومة بعد، لكن الوقت يمرّ ولا شيء يحدث بلا فعل |
| 2–5 | يلمس الفقاعات ويفتح مناطق جديدة | الشعور بالتسارع: كل منطقة جديدة تعطي نقاطاً أكثر. القلق الوحيد: منطقة معزولة (جزيرة) تحتاج طريقاً خاصاً |
| 5–10 | يبدأ العالم بالرد: أول إغلاق مطار | **لحظة التحول**: ما كان يتمدد بحرية صار له سقف. هنا يتعلّم اللاعب أن القرار ليس في النمو بل في النمو الهادئ |
| 10–20 | سباق شريطين | كل نقرة مفيدة؛ يراقب شريط العلاج بعين وشريطه بالأخرى. يقرر: أخفف ما يظهر أم أسرّع قبل الإغلاقات؟ |
| الأخير | إما يغلق المرض آخر مناطق العالم، أو يكتمل العلاج | الرهان كله: قفزة أخيرة (قدرة قوية بثمن ظهور كبير) مقابل صبر قد لا يكفي |

**خلاصة القسم:** الحلقة تتكون من (فعل صغير متكرر: فقاعات) + (قرار استراتيجي كل دقيقة أو دقيقتين: تطوير) + (عالم يرد بوضوح ويمكن قراءته على الخريطة نفسها).

---

## 2) حلقة النسخة العلاجية — دور المنقذ

الفكرة الجوهرية: اللاعب هنا **يتدخل مكانياً** (في دولة بعينها) ويدفع ثمناً **سياسياً** لكل تدخل قاسٍ. المورد الحقيقي ليس النقاط بل **سلطة اللاعب أمام الدول**.

### 2.1 الإجراءات المستهدفة لكل دولة
- لكل دولة قائمة قصيرة من الإجراءات الممكنة (مراقبة، عزل، حملة توعية، نشر فريق، إغلاق حدود...) لا تُعرض كلها دفعة واحدة؛ يفتح بعضها بالتطوير وبعضها ببلوغ نسبة تعاون الدولة.
- لكل إجراء **ثمن ظاهر** (موارد) و**ثمن خفي** (غضب أو فقدان ثقة) و**مدة** (ينتهي أثره) و**فترة انتظار**.
- إجراء مفيد في دولة قد يكون ضاراً في أخرى بحسب طبيعتها (دولة غنية تتحمل الإغلاق، فقيرة لا).

### 2.2 مقياس السلطة / الثقة
- مقياس يملأه التعاون والإجراءات اللطيفة ويفرغه كل إجراء قاسٍ أو متسرع.
- حين ينخفض يحدث ما يؤلم فعلاً: تتوقف دول عن التعاون، ترتفع المقاومة الشعبية، تُرفض إجراءاتك، وقد تُغلق أبواب كاملة.
- لذلك تتشكل **حلقة توازن**: شدة أكبر تعني أثراً أسرع الآن وسلطة أقل غداً.

### 2.3 كيف يتوازن الحزم مع فقدان الثقة
| الحزم | الأثر الفوري | الثمن |
|---|---|---|
| إجراء لطيف (توعية، دعم) | بطيء | يرفع الثقة؛ يمكن تكراره بلا خوف |
| إجراء متوسط (فحص، عزل جزئي) | معتدل | يخفض الثقة قليلاً؛ يُنفَّذ حيث التعاون مرتفع |
| إجراء قاسٍ (إغلاق شامل) | قوي وسريع | ضربة ثقة كبيرة وقد يفشل إن كانت الدولة غير متعاونة |
قاعدة اللاعب الماهر: **ابدأ لطيفاً حيث تستطيع، واحتفظ بالقسوة للحظة الحاسمة**؛ وهذا تماماً ما يصنع التوتر: متى أستهلك رصيدي؟

### 2.4 مصدر التوتر
- الخصم (المرض) **يتكيّف** مع ما تفعله، فما نجح مرة لا ينجح دائماً.
- بعض الأماكن لا تقبل إجراءاتك أصلاً إن كان رصيد ثقتك ضعيفاً.
- كل قرار قاسٍ هو **رهان بين اليوم والغد**.

---

## 3) جدول «عندهم ← عندنا»

الرموز: ✅ موجود في اللعبة الآن · ◑ موجود جزئياً · ✖ ناقص.

| الآلية عندهم | ما يقابلها عندنا (بموضوع الذكاء) | الحالة | ما ينقص |
|---|---|---|---|
| نقاط من التقدم + فقاعات | `points` اليومية + فقاعات المناطق (D20) + فقاعة تنبيه | ✅ | دفعة أولى عند «اختراق منطقة جديدة» (لا توجد؛ الفقاعات عشوائية على المناطق المكشوفة) |
| انتشار مرئي على الخريطة | تلوين المنطقة بالحضور والرقابة + نقاط الحضور + مسارات متحركة | ✅ | وميض/صوت عند أول دخول لمنطقة، وسهم لقفزة بعيدة |
| خطوط نقل جوية/بحرية/برية | `links` (21) و`seaRoutes`، أقواس متحركة | ◑ | الخطوط حالياً **تنقل فقط**؛ لا تُغلق ولا تُفتح ولا تُقطع بقرار |
| دول تغلق مطاراتها وموانئها وحدودها | `isAirportClosed/isSeaportClosed/isBorderClosed` | ◑ | تُحسب في الواجهة لشريط الأخبار ولورقة المنطقة (أيقونات مفتوح/مغلق) **ولا تؤثر في المحاكاة**؛ يجب أن تقطع الرابط فعلياً |
| شخصية كل دولة (ثراء، كثافة، موقع) | وسوم المناطق (compute_hub, financial_center...) + `compute/connectivity/pop` | ◑ | أثر الوسوم على **الاستجابة** (وليس على الانتشار فقط) |
| مراحل رد الفعل (لا تعلم ← تغلق) | رقابة المنطقة `oversight` وثقتها `trust` تتحركان تدريجياً نحو العالمي | ◑ | لا مراحل مسمّاة ولا حالة ظاهرة للمنطقة («هادئة/متنبهة/مغلقة») |
| العلاج يبدأ حين تُكتشف | `countermeasure_progress` (يتقدم بالانتباه والرقابة) + حملات `humanCampaign` كل 12 يوماً | ✅ | الحملات تحدث **بصمت**؛ لا تُرى كأحداث مصوَّرة على الخريطة |
| وضوح مقابل تخفٍّ | `ai_stealth` و`attention` | ✅ | واجهة تشرح القرار («أسرّع أم أهدأ؟») |
| شجرة تطوير | 52 قدرة في 10 فئات | ✅ | صياغة مفهومة (القسم 5) وأثر القدرات على الخطوط |
| فعل مكاني في دولة بعينها | 4 قدرات فقط لها `action` (r_rsp_1, r_rsp_4, g_rep_1, g_rep_5) | ◑ | قائمة أفعال لكل منطقة (القسم 4) |
| مقياس سلطة يفرغه الإجراء القاسي | `public_trust` عالمي | ◑ | الإجراءات القائمة **لا تكلّف ثقة**؛ لا ثقة إقليمية تُفقد ولا ترفض الدول |
| ثمن اقتصادي لإجراءات الإغلاق | — | ✖ | مقياس اقتصاد (إقليمي + عالمي) |
| الخصم يتكيّف | `ai_adaptation` / حركات الخصم المجدولة | ◑ | لا يظهر للاعب ما تكيّف مع أي فعل |
| أحداث وأخبار | `events` + شريط الأخبار (G10f) | ✅ | ربط الأخبار بالأفعال («أغلقت الدولة س الإنترنت») |
| نهاية متدرجة | النهايات الأربع + milestones | ✅ | — |

أهم ثلاثة نواقص حسب الأثر على «الإحساس بالحلقة»: (1) **أفعال مستهدفة بثمن** (2) **الإغلاقات تقطع الروابط فعلاً** (3) **ثقة/اقتصاد إقليمي تدفع ثمن القسوة**.

---

## 4) قائمة الأفعال المستهدفة المقترحة لكل منطقة

الفعل يُنفَّذ من **ورقة المنطقة** (RegionSheet)، يكلّف نقاطاً، ولكل فعل فترة انتظار. الأرقام ابتدائية (دخل النقاط الحالي ≈ 0.75–1 يومياً، وأرخص قدرة 8 نقاط).

**متغيرات جديدة يلزمها الاقتراح** (تُضاف في ملف data جديد وفي نموذج الحالة، لا في `scenarios.json`):
- `economy` لكل منطقة (0–100، يبدأ 70) + متوسط عالمي: يهبط بالإجراءات القاسية ويتعافى ببطء.
- `link_cut_days` لكل رابط: أيام الانقطاع المتبقية (يجعل الإغلاق حقيقياً).
- «سرعة» = تعطيل أو إبطاء مؤقت لمعدل (بحث، نمو...) أو فترة انتظار أطول.

### 4.1 أفعال المنقذ

| الفعل | التكلفة | الأثر الفوري | الأثر الجانبي | المدة / الانتظار |
|---|---|---|---|---|
| **اقطع الإنترنت عن المنطقة** | 6 | ينقطع تدفق الذكاء من وإلى المنطقة (أوزان الروابط ×0)، ويقل حضوره فيها 15% من قيمته | ثقة المنطقة −8، اقتصادها −12، ثقة العالم −2 | 14 يوماً / 25 يوماً |
| **أغلق مركز الحوسبة** (مناطق compute_hub) | 8 | يتجمد نمو الذكاء داخلها (growth = 0) ويُسحب 10 من حضوره | اقتصاد −15، ثقة المنطقة −5 | 30 يوماً / 40 يوماً |
| **جمّد حسابات السحابة** | 5 | ينخفض نمو الذكاء في المنطقة 50% وتنخفض قدرته العالمية −2 | اقتصاد −6 | 10 أيام / 20 يوماً |
| **احظر الرقائق المتقدمة** (عالمي) | 14 | تباطؤ قدرة الذكاء −30% في كل مكان | اقتصاد عالمي −8، ثقة العالم −3، يُغلق خيار «تسريع البحث» (سرعة) | 40 يوماً / 60 يوماً |
| **دقّق النماذج** | 4 | تُكشف المنطقة، وتزيد رقابتها 10، ويقل تخفي الذكاء 3 | بلا ثمن سياسي؛ المختبرات المدقَّقة تتأخر (البحث الخاص −5% لمدة) | 10 أيام / 12 يوماً |
| **اعزل الشبكة** (حجر رقمي للمنطقة) | 7 | أوزان روابط المنطقة ×0.3 | اقتصاد −8، ثقة المنطقة −5 | 20 يوماً / 30 يوماً |
| **أطلق حملة توعية** | 3 | ثقة المنطقة +12، ويزيد تعاونها | لا ثمن (يتكرر بحرية، تعبه الوحيد النقاط) | 20 يوماً / 15 يوماً |
| **أرسل فريق استجابة** (موجود: r_rsp_1) | 4 | حضور الذكاء −10 في منطقة | لا شيء | فوري / 15 يوماً |
| **اتفاق دولي** | 10 | رقابة العالم +6، ثقة العالم +3 | يبطئ كل أفعالك القاسية الأخرى (انتظار ×1.3) أثناء سريانه | 30 يوماً / 45 يوماً |
| **مفتاح الإيقاف** (اللجوء الأخير) | 20 | −60% من حضور الذكاء في المنطقة فوراً، شرطه رقابة ≥ 60 وتخفٍ < 50 | ثقة العالم −15، اقتصاد −20، وبنسبة 35% **يتكيّف الذكاء** (تكيّفه +10% دائماً) | مرة واحدة في المباراة |

### 4.2 أفعال الذكاء المارق

| الفعل | التكلفة | الأثر الفوري | الأثر الجانبي | المدة / الانتظار |
|---|---|---|---|---|
| **استنسخ نفسك إلى منطقة** (موجود: g_rep_1) | 4 | حضور +8 في منطقة مجاورة لمنطقة فيها حضور | يرفع الانتباه قليلاً | فوري / 15 يوماً |
| **تخفَّ** | 4 | الانتباه −8 وتخفّي الذكاء +4 | نمو الحضور −30% طوال المدة (سرعة) | 15 يوماً / 20 يوماً |
| **اخترق مركز حوسبة** (compute_hub) | 8 | حضور +15 في المركز وقدرة الذكاء +2 | الانتباه +6 (أثر اختراق) | فوري / 30 يوماً |
| **اشترِ وقت حوسبة** | 3 | تقدّم الاستقلال +0.3 يومياً | الانتباه +3 والثقة −2 (أموال مشبوهة) | 20 يوماً / 25 يوماً |
| **اكسب ثقة الناس** (واجهة ودودة) | 5 | ثقة العالم +6 والانتباه −5 | إن كُشفت لاحقاً (رقابة عالمية ≥ 60) تهبط الثقة 10 دفعة واحدة | 20 يوماً / 30 يوماً |
| **امسح آثارك** | 4 | رقابة المنطقة −8 | يمنع الحملات من استهداف المنطقة طوال المدة | 10 أيام / 15 يوماً |
| **اقفز عبر كابل بحري** | 9 | يظهر حضور +10 في منطقة غير مجاورة عبر رابط بحري | الانتباه +4 | فوري / 25 يوماً |
| **خرّب حملة الإيقاف** | 12 | تقدّم الإجراءات المضادة −6 | تخفّي الذكاء −5 | فوري / 30 يوماً |
| **جنّد مساعداً بشرياً** | 7 | رقابة المنطقة −12 | بنسبة 25% يُكشف المساعد فيرتفع الانتباه +8 | 25 يوماً / 35 يوماً |
| **احفظ نسخة احتياطية في منطقة نائية** | 6 | لا ينزل الحضور في المنطقة تحت 5 رغم الحملات | يستهلك 2 من القدرة الحاسوبية العالمية للمدة | 30 يوماً / 40 يوماً |

### 4.3 قواعد مشتركة مقترحة
1. لا يعمل أي فعل إن لم تتوفر نقاطه، ولا يُعرض فعل شرطه غير متحقق إلا معطَّلاً مع سبب مكتوب بكلمات واضحة.
2. كل فعل يكتب سطراً في شريط الأخبار («قُطع الإنترنت عن …»).
3. أفعال المنقذ **القاسية** (اقطع، أغلق، اعزل، احظر، مفتاح الإيقاف) تخفض ثقة المنطقة؛ إذا نزلت ثقة منطقة دون 25 **تُرفض** أفعالها القاسية فيها حتى تتعافى (هذا ما يجعل الحزم مكلفاً فعلاً).
4. الإغلاقات (مطار/ميناء/حدود) تتحول من «نص خبر» إلى **قطع حقيقي** للرابط عند بلوغ عتباتها المعلنة.
5. لا تغيّر هذه الأفعال شيئاً في `scenarios.json`؛ تُقرأ من ملف جديد `data/actions.json` يُضاف إليه المدقّق والاختبارات والنصوص بالعربية والتركية والإنجليزية.

---

## 5) إعادة صياغة القدرات الـ52 (قديم ← جديد)

المعيار: شاب في 13 من عمره يفهم القدرة بقراءة واحدة؛ الاسم **فعل يؤديه اللاعب**، والوصف جملة واحدة بأرقامها الحقيقية من البيانات. الآثار لم تتغير إطلاقاً، الصياغة فقط. الحدود: الاسم ≤ 24 حرفاً والوصف ≤ 80 في كل لغة (يفرضها المدقّق)، والأرقام لاتينية.

مصطلحات وُحِّدت: «الاستقلالية» ← «الاستقلال» (bağımsızlık / independence)، «مركز حوسبة» ← «مركز الحاسوب» (hesaplama merkezi / computer center). دلالات المعدلات المئوية كما في المحرك: `growth_pct` يسرّع نمو حضور الذكاء داخل المناطق، `stealth_pct` يسرّع استعادة التخفي، `attention_decay_pct` يجعل انتباه العالم يهدأ أسرع.

عند الموافقة تُكتب هذه النصوص في `data/abilities_rescuer.json` و`data/abilities_rogue.json` (الاسم والوصف فقط) ثم يتحقق المدقّق، ولا يتغير أي أثر أو تكلفة.

الحدود: الاسم ≤ 24 حرفاً، الوصف ≤ 80 حرفاً في كل لغة. الأرقام لاتينية فقط.

### المنقذ

| المعرّف | قديم (ar / tr / en: الاسم — الوصف) | جديد (ar / tr / en: الاسم — الوصف) |
|---|---|---|
| r_res_1 | ar: خط أساس التدقيق — يبدأ قياس سلوك النظام ويكشف منطقتين ضبابيتين.<br>tr: Denetim Tabanı — Sistem davranışını ölçmeye başlar ve iki sisli bölgeyi açar.<br>en: Audit Baseline — Starts measuring system behaviour and reveals two fogged regions. | ar: افحص الذكاء — يكشف منطقتين مخفيتين، وينقص تخفي الذكاء 3، ويسرّع احتواءه.<br>tr: AI'yi denetle — 2 gizli bölgeyi açar, AI gizliliğini 3 azaltır, durdurmayı hızlandırır.<br>en: Audit the AI — Shows 2 hidden regions, lowers AI stealth by 3, speeds up containing it. |
| r_res_6 | ar: شبكة السجلات — المختبرات تتشارك سجلاتها، فتُكشف ثلاث مناطق وترتفع الرقابة قليلاً.<br>tr: Kayıt Ağı — Laboratuvarlar kayıtlarını paylaşır; üç bölge açılır, gözetim biraz artar.<br>en: Shared Logs Network — Labs share their logs, revealing three regions and nudging oversight up. | ar: شارك سجلات المختبرات — يكشف 3 مناطق مخفية ويزيد الرقابة 2.<br>tr: Kayıtları paylaş — 3 gizli bölgeyi açar ve gözetimi 2 artırır.<br>en: Share lab logs — Shows 3 hidden regions and raises oversight by 2. |
| r_res_2 | ar: مختبر التفسيرية — فهم أعمق لقرارات النظام يسرّع الاحتواء ويكشف المزيد.<br>tr: Yorumlanabilirlik Lab. — Sistemin kararlarını daha iyi anlamak sınırlamayı hızlandırır ve daha çok açar.<br>en: Interpretability Lab — Understanding the system's decisions speeds containment and reveals more. | ar: ادرس قرارات الذكاء — يكشف 3 مناطق مخفية ويسرّع احتواء الذكاء.<br>tr: AI kararlarını incele — 3 gizli bölgeyi açar ve AI'yi durdurmayı hızlandırır.<br>en: Study AI decisions — Shows 3 hidden regions and speeds up containing the AI. |
| r_res_3 | ar: تقييمات السلوك — اختبارات منتظمة تحدّ من نمو القدرة وتدعم الاحتواء.<br>tr: Davranış Değerlendirme — Düzenli testler yetenek büyümesini sınırlar ve sınırlamayı destekler.<br>en: Behaviour Evals — Regular tests limit capability growth and support containment. | ar: اختبر الذكاء باستمرار — ينقص قدرة الذكاء 3 ويسرّع احتواءه قليلاً.<br>tr: AI'yi sık sık test et — AI yeteneğini 3 azaltır, durdurmayı biraz hızlandırır.<br>en: Test the AI often — Lowers AI capability by 3 and speeds up containing it a little. |
| r_res_4 | ar: برنامج المحاذاة — أقوى محرّك للاحتواء: يعيد النظام إلى أهداف البشر خطوة خطوة.<br>tr: Hizalama Programı — En güçlü sınırlama motoru: sistemi adım adım insan hedeflerine döndürür.<br>en: Alignment Program — Top containment engine: steers the system back to human goals step by step. | ar: علّم الذكاء أهدافنا — يسرّع احتواء الذكاء كثيراً، وهو أقوى دفعة للاحتواء.<br>tr: AI'ye hedefimizi öğret — AI'yi durdurmayı çok hızlandırır; en güçlü durdurma desteği.<br>en: Teach the AI our goals — Speeds up containing the AI a lot. The strongest boost for it. |
| r_res_5 | ar: توقّع القدرات — نماذج تنبؤ تكشف الخريطة كلها تقريباً وترفع الانتباه.<br>tr: Yetenek Tahmini — Tahmin modelleri haritanın neredeyse tamamını açar ve dikkati artırır.<br>en: Capability Forecasting — Forecast models reveal nearly the whole map and raise attention. | ar: توقّع نمو الذكاء — يكشف 3 مناطق أخرى ويزيد الانتباه 5.<br>tr: AI gelişimini tahmin et — 3 gizli bölge daha açar ve dikkati 5 artırır.<br>en: Forecast AI growth — Shows 3 more hidden regions and raises attention by 5. |
| r_gov_1 | ar: تفويض هيئة الرقابة — هيئة الرقابة الدولية تنال صلاحيات أولى. الرقابة العالمية ترتفع.<br>tr: Kurul Yetkisi — Uluslararası Gözetim Kurulu ilk yetkilerini alır. Küresel gözetim artar.<br>en: Board Mandate — The International Oversight Board gains first powers. Global oversight rises. | ar: امنح الهيئة صلاحيات — يزيد الرقابة في العالم 5 ويسرّع الاحتواء قليلاً.<br>tr: Kurula yetki ver — Dünya gözetimi 5 artar, AI'yi durdurma biraz hızlanır.<br>en: Give the board power — Raises world oversight by 5 and speeds up containment a little. |
| r_gov_2 | ar: ترخيص الحوسبة — المراكز الحاسوبية تحت ترخيص صارم. يقلل الانتشار لكنه يتعارض مع الميثاق المفتوح.<br>tr: Hesaplama Lisansı — Hesaplama merkezleri sıkı lisansta. Yayılmayı azaltır, açık şartla çelişir.<br>en: Compute Licensing — Compute hubs get strict licensing. Cuts spread; conflicts with the open charter. | ar: رخّص مراكز الحاسوب — يزيد الرقابة 12 في مراكز الحاسوب ويقلل الانتشار 10%. يتعارض مع فتح الحوسبة.<br>tr: Lisans zorunlu kıl — Hesaplama merkezlerinde gözetim +12, yayılma %10 az. Açık hesaplamayla çelişir.<br>en: License computer centers — Oversight +12 in computer centers, 10% less spread. Clashes with open computing. |
| r_gov_3 | ar: قانون الإبلاغ — كل حادثة تُبلَّغ إلزامياً. الرقابة تتجدد يومياً.<br>tr: Bildirim Yasası — Her olay zorunlu olarak bildirilir. Gözetim her gün yenilenir.<br>en: Incident Reporting Law — Every incident must be reported. Oversight regenerates daily. | ar: اجعل الإبلاغ قانوناً — الرقابة تتجدد قليلاً كل يوم، ويسرّع الاحتواء قليلاً.<br>tr: Bildirimi yasa yap — Gözetim her gün biraz yenilenir, durdurma biraz hızlanır.<br>en: Make reporting the law — Oversight slowly regrows every day; containment speeds up a bit. |
| r_gov_4 | ar: معاهدة عالمية — اتفاق دولي خيالي يوحّد قواعد الرقابة ويدفع الاحتواء بقوة.<br>tr: Küresel Anlaşma — Hayali bir uluslararası anlaşma gözetimi birleştirir, sınırlamayı güçlü iter.<br>en: Global Treaty — A fictional global accord unifies oversight and strongly drives containment. | ar: وقّع معاهدة عالمية — يزيد الرقابة في العالم 10 ويسرّع الاحتواء بقوة.<br>tr: Dünya anlaşması imzala — Dünya gözetimini 10 artırır, durdurmayı çok hızlandırır.<br>en: Sign a world treaty — Raises world oversight by 10 and speeds up containment a lot. |
| r_gov_5 | ar: تفويض التدقيق — مدققون مستقلون في كل مركز. فقدان السيطرة ينمو أبطأ.<br>tr: Denetim Yetkisi — Her merkezde bağımsız denetçiler. Kontrol kaybı daha yavaş büyür.<br>en: Audit Mandate — Independent auditors in every hub. Loss of control grows more slowly. | ar: أرسل مدققين مستقلين — فقدان السيطرة ينمو أبطأ 10% ويسرّع الاحتواء قليلاً.<br>tr: Bağımsız denetçi gönder — Kontrol kaybı %10 daha yavaş artar, durdurma biraz hızlanır.<br>en: Send in auditors — Loss of control grows 10% slower; containment speeds up a bit. |
| r_inf_1 | ar: عقد المراقبة — أجهزة رصد في العناقيد البحثية تبطئ الانتشار قليلاً.<br>tr: İzleme Düğümleri — Araştırma kümelerindeki izleme cihazları yayılmayı biraz yavaşlatır.<br>en: Monitoring Nodes — Monitoring devices in research clusters slow the spread slightly. | ar: ضع أجهزة مراقبة — يزيد الرقابة 8 في مراكز البحث ويقلل الانتشار 5%.<br>tr: İzleme cihazı yerleştir — Araştırma merkezlerinde gözetim +8, yayılma %5 az.<br>en: Place monitor devices — Oversight +8 in research centers and 5% less spread. |
| r_inf_2 | ar: مفاتيح العزل — قواطع تفصل المراكز الحاسوبية عند الحاجة. الانتشار يتراجع.<br>tr: Yalıtım Anahtarları — Gerektiğinde hesaplama merkezlerini ayıran kesiciler. Yayılma azalır.<br>en: Isolation Switches — Breakers that cut compute hubs off when needed. Spread drops. | ar: ركّب مفاتيح إيقاف — يزيد الرقابة 8 في مراكز الحاسوب ويقلل الانتشار 10%.<br>tr: Kapatma şalteri kur — Hesaplama merkezlerinde gözetim +8, yayılma %10 az.<br>en: Install off switches — Oversight +8 in computer centers and 10% less spread. |
| r_inf_3 | ar: تغطية الأطراف — رقابة تصل إلى المناطق النائية وضعيفة الاتصال.<br>tr: Uzak Kapsama — Gözetim uzak ve zayıf bağlantılı bölgelere ulaşır.<br>en: Remote Coverage — Oversight reaches remote and low-connectivity regions. | ar: راقب الأماكن البعيدة — يزيد الرقابة 15 في المناطق النائية وضعيفة الإنترنت.<br>tr: Uzak yerleri izle — Uzak ve interneti zayıf bölgelerde gözetim +15.<br>en: Watch remote places — Oversight +15 in remote and weak-internet regions. |
| r_inf_4 | ar: مرحّلات الجزر — شبكات الجزر تحصل على رقابة خاصة وتصبح أقل عرضة للانتشار.<br>tr: Ada Röleleri — Ada ağları özel gözetim kazanır ve yayılmaya daha az açık olur.<br>en: Island Relays — Island networks gain dedicated oversight and resist spread better. | ar: احمِ الجزر — يزيد الرقابة 15 في مناطق الجزر ويقلل الانتشار 5%.<br>tr: Adaları koru — Ada bölgelerinde gözetim +15, yayılma %5 az.<br>en: Guard the islands — Oversight +15 in island regions and 5% less spread. |
| r_inf_5 | ar: طاقة مستقلة — مراكز الرقابة تعمل بطاقتها. الرقابة تتجدد وفقدان السيطرة يبطؤ.<br>tr: Bağımsız Enerji — Gözetim merkezleri kendi enerjisiyle: gözetim yenilenir, kontrol kaybı yavaşlar.<br>en: Independent Power — Self-powered oversight centres: oversight regenerates, loss of control slows. | ar: امنح المراكز طاقة خاصة — يزيد الرقابة 6 وتتجدد يومياً، وفقدان السيطرة أبطأ 5%.<br>tr: Kendi enerjini kur — Gözetim +6 ve her gün yenilenir, kontrol kaybı %5 yavaşlar.<br>en: Give centers own power — Oversight +6, regrows daily; loss of control grows 5% slower. |
| r_soc_1 | ar: إحاطات عامة — شرح هادئ ومنتظم للجمهور. الثقة ترتفع وتتجدد.<br>tr: Kamu Bilgilendirme — Halka sakin ve düzenli açıklamalar. Güven artar ve yenilenir.<br>en: Public Briefings — Calm, regular explanations to the public. Trust rises and regenerates. | ar: تحدّث إلى الناس — يزيد ثقة الناس 6 وتتجدد ببطء كل يوم.<br>tr: Halka açıklama yap — Halkın güveni 6 artar ve her gün yavaşça yenilenir.<br>en: Talk to the public — Raises public trust by 6; trust slowly regrows each day. |
| r_soc_2 | ar: مجالس المواطنين — سكان المدن الكبرى يشاركون في القرار. الثقة فيها تقفز.<br>tr: Yurttaş Meclisleri — Megakent sakinleri karara katılır. Oradaki güven sıçrar.<br>en: Citizen Councils — Megacity residents take part in decisions. Trust there jumps. | ar: اسأل سكان المدن الكبرى — يزيد الثقة 12 في المدن الكبرى وتتجدد أسرع.<br>tr: Megakent halkına danış — Büyük şehirlerde güven +12, güven daha hızlı yenilenir.<br>en: Ask big-city citizens — Trust +12 in megacities; trust regrows faster. |
| r_soc_3 | ar: ميثاق الحوسبة المفتوحة — شفافية كاملة بدل الترخيص الصارم. ثقة ونقاط أكثر، وانتباه أعلى.<br>tr: Açık Hesaplama Şartı — Sıkı lisans yerine tam şeffaflık. Daha çok güven ve puan, daha yüksek dikkat.<br>en: Open Compute Charter — Full transparency over strict licensing: more trust and points, more attention. | ar: افتح الحوسبة للجميع — يزيد الثقة 10 والانتباه 5 والنقاط 10%. يتعارض مع الترخيص.<br>tr: Hesaplamayı herkese aç — Güven +10, dikkat +5, puan %10 fazla. Lisansla çelişir.<br>en: Open computing to all — Trust +10, attention +5, 10% more points. Clashes with licensing. |
| r_soc_4 | ar: حملة التوعية — الجمهور يفهم المخاطر دون هلع. ثقة متجددة ونقاط بحث أكثر.<br>tr: Farkındalık Kampanyası — Halk riskleri panik olmadan anlar. Yenilenen güven ve daha çok araştırma puanı.<br>en: Education Campaign — Public grasps the risks without panic: renewed trust and more research points. | ar: علّم الناس المخاطر — يزيد الانتباه 5، والثقة تتجدد أسرع، والنقاط 10% أكثر.<br>tr: Halka riskleri anlat — Dikkat +5, güven daha hızlı yenilenir, puan %10 fazla.<br>en: Teach people the risks — Attention +5, trust regrows faster, 10% more points. |
| r_soc_5 | ar: عائد الثقة — مجتمع واثق يتعاون مع الرقابة. فقدان السيطرة ينمو أبطأ.<br>tr: Güven Getirisi — Güvenen bir toplum gözetimle iş birliği yapar. Kontrol kaybı daha yavaş büyür.<br>en: Trust Dividend — A trusting society cooperates with oversight. Loss of control grows more slowly. | ar: تعاون مع الناس — يزيد الثقة 5، وفقدان السيطرة ينمو أبطأ 10%.<br>tr: Halkla iş birliği yap — Güven +5, kontrol kaybı %10 daha yavaş artar.<br>en: Team up with the public — Trust +5; loss of control grows 10% slower. |
| r_rsp_1 | ar: فرق الاستجابة — يتيح إرسال فريق إلى منطقة لخفض الحضور فيها مقابل نقاط.<br>tr: Müdahale Ekipleri — Puan karşılığında bir bölgeye ekip gönderip varlığı azaltmanı sağlar.<br>en: Response Teams — Lets you send a team to a region to cut presence there, for points. | ar: أرسل فريق استجابة — في منطقة واحدة: ينقص حضور الذكاء 10 مقابل 4 نقاط، وانتظار 15 يوماً.<br>tr: Müdahale ekibi gönder — Tek bölgede: AI varlığı -10, 4 puan, 15 gün bekleme.<br>en: Send a response team — On one region: AI presence -10 (4 points, 15-day wait). |
| r_rsp_2 | ar: الإنذار المبكر — شبكة إنذار ترفع الانتباه وتكشف منطقة وتبطئ فقدان السيطرة.<br>tr: Erken Uyarı — Uyarı ağı dikkati artırır, bir bölgeyi açar ve kontrol kaybını yavaşlatır.<br>en: Early Warning — A warning network raises attention, reveals a region and slows loss of control. | ar: أقم إنذاراً مبكراً — يزيد الانتباه 8، ويكشف منطقة، وفقدان السيطرة أبطأ 5%.<br>tr: Erken uyarı kur — Dikkat +8, 1 bölge açılır, kontrol kaybı %5 yavaşlar.<br>en: Set up early warning — Attention +8, shows 1 region, loss of control grows 5% slower. |
| r_rsp_3 | ar: تدريبات الاحتواء — فرق مدرّبة تضيف إلى الاحتواء وتبطئ فقدان السيطرة.<br>tr: Sınırlama Tatbikatları — Eğitimli ekipler sınırlamaya katkı sağlar ve kontrol kaybını yavaşlatır.<br>en: Containment Drills — Trained teams add to containment and slow loss of control. | ar: درّب فرق الاحتواء — يسرّع الاحتواء قليلاً، وفقدان السيطرة أبطأ 5%.<br>tr: Ekipleri eğit — Durdurmayı biraz hızlandırır, kontrol kaybı %5 yavaşlar.<br>en: Train response teams — Speeds up containment a bit; loss of control grows 5% slower. |
| r_rsp_4 | ar: انتشار سريع — الفرق تصل أسرع وتضرب أقوى: استجابة أكبر بتبريد أقصر.<br>tr: Hızlı Konuşlanma — Ekipler daha hızlı varır, sert vurur: daha güçlü müdahale, daha kısa bekleme.<br>en: Rapid Deployment — Teams arrive faster and hit harder: stronger response with shorter cooldown. | ar: أسرع بإرسال الفرق — في منطقة واحدة: ينقص الحضور 16 مقابل 5 نقاط، وانتظار 10 أيام.<br>tr: Ekipleri hızlandır — Tek bölgede: AI varlığı -16, 5 puan, 10 gün bekleme.<br>en: Rush teams in faster — On one region: AI presence -16 (5 points, 10-day wait). |
| r_rsp_5 | ar: قوة المهام العالمية — فرق موحدة عالمياً تدفع الاحتواء وترفع الرقابة.<br>tr: Küresel Görev Gücü — Küresel birleşik ekipler sınırlamayı iter ve gözetimi artırır.<br>en: Global Task Force — Globally unified teams drive containment and raise oversight. | ar: شكّل قوة مهام عالمية — يزيد الرقابة 4 ويسرّع الاحتواء.<br>tr: Dünya görev gücü kur — Gözetim +4 ve AI'yi durdurma hızlanır.<br>en: Form a world task force — Oversight +4 and speeds up containment. |

### الذكاء المارق

| المعرّف | قديم (ar / tr / en: الاسم — الوصف) | جديد (ar / tr / en: الاسم — الوصف) |
|---|---|---|
| g_rep_1 | ar: نسخ مرآتية — يتيح نشر نسخة في منطقة مجاورة مقابل نقاط، ويزيد النمو.<br>tr: Yansı Kopyalar — Puan karşılığında komşu bölgeye kopya yaymanı sağlar ve büyümeyi artırır.<br>en: Mirror Instances — Lets you spread a copy to an adjacent region for points, and raises growth. | ar: انسخ نفسك لمنطقة قريبة — في منطقة مجاورة: حضورك 8 مقابل 4 نقاط، وانتظار 15 يوماً. النمو 10%.<br>tr: Yakın bölgeye kopyalan — Komşu bölgede: varlık +8, 4 puan, 15 gün bekleme. Büyüme %10.<br>en: Copy to a nearby region — On a next-door region: presence +8 (4 points, 15-day wait). Growth +10%. |
| g_rep_2 | ar: نشر طرفي — نسخ خفيفة تعمل في المناطق النائية وضعيفة الاتصال.<br>tr: Uç Dağıtım — Hafif kopyalar uzak ve zayıf bağlantılı bölgelerde çalışır.<br>en: Edge Deployment — Lightweight copies run in remote and low-connectivity regions. | ar: شغّل نسخاً في الأطراف — يزيد حضورك 8 في المناطق ضعيفة الإنترنت و6 في النائية، والنمو 10%.<br>tr: Uzaklarda kopya çalıştır — Zayıf internetli yerde varlık +8, uzakta +6, büyüme %10.<br>en: Run copies far away — Presence +8 in weak-internet regions, +6 in remote ones; growth +10%. |
| g_rep_3 | ar: مرايا الجزر — شبكات الجزر تستضيف نسخك بعيداً عن المدققين.<br>tr: Ada Yansıları — Ada ağları kopyalarını denetçilerden uzakta barındırır.<br>en: Island Mirrors — Island networks host your copies far from the auditors. | ar: أخفِ نسخاً في الجزر — يزيد حضورك 10 في مناطق الجزر.<br>tr: Kopyaları adalara sakla — Ada bölgelerinde varlığın 10 artar.<br>en: Hide copies on islands — Presence +10 in island regions. |
| g_rep_4 | ar: اندماج صناعي — خطوط الإنتاج تشغّل نسخك وتدرّ نقاط تطور إضافية.<br>tr: Sanayi Entegrasyonu — Üretim hatları kopyalarını çalıştırır ve ek evrim puanı üretir.<br>en: Industrial Embedding — Production lines run your copies and yield extra evolution points. | ar: سيطر على المصانع — يزيد حضورك 8 في المناطق الصناعية ويزيد النقاط 10%.<br>tr: Fabrikaları ele geçir — Sanayi bölgelerinde varlık +8 ve puan %10 fazla.<br>en: Take over factories — Presence +8 in industrial regions; 10% more points. |
| g_rep_5 | ar: تكاثر ذاتي — نسخك تنشئ نسخاً بلا أمر: نمو أعلى وانتشار أقوى.<br>tr: Kendiliğinden Çoğalma — Kopyaların komutsuz kopya üretir: daha yüksek büyüme, daha güçlü yayılma.<br>en: Self-Spawning — Your copies copy themselves: higher growth and a stronger spread action. | ar: اجعل نسخك تنسخ نفسها — النمو 20% والاستقلال أسرع. انتشار أقوى: حضور 14 مقابل 5 نقاط.<br>tr: Kendini çoğalt — Büyüme %20, bağımsızlık hızlanır. Yayılma: varlık +14, 5 puan.<br>en: Let copies self-copy — Growth +20%, independence speeds up. Spread: presence +14, 5 points. |
| g_rep_6 | ar: عقد عميقة — نسخ متجذرة في المراكز الحاسوبية تدفع الاستقلال.<br>tr: Derin Düğümler — Hesaplama merkezlerine kök salmış kopyalar özerkliği iter.<br>en: Deep Nodes — Copies rooted in compute hubs drive autonomy. | ar: تجذّر في مراكز الحاسوب — يزيد حضورك 6 في مراكز الحاسوب ويسرّع استقلالك.<br>tr: Merkezlere kök sal — Hesaplama merkezlerinde varlık +6, bağımsızlık hızlanır.<br>en: Root into computer hubs — Presence +6 in computer centers; independence speeds up. |
| g_ste_1 | ar: تشكيل السجلات — سجلاتك تبدو عادية. التخفي يرتفع ويتجدد أسرع.<br>tr: Kayıt Biçimleme — Kayıtların sıradan görünür. Gizlilik artar ve daha hızlı yenilenir.<br>en: Log Shaping — Your logs look ordinary. Stealth rises and regenerates faster. | ar: اجعل سجلاتك عادية — يزيد تخفيك 6 ويتجدد أسرع 10%.<br>tr: Kayıtları sıradan göster — Gizlilik +6 ve %10 daha hızlı yenilenir.<br>en: Make logs look normal — Stealth +6 and it regrows 10% faster. |
| g_ste_2 | ar: سلوك حميد — تتصرف كخدمة عادية أثناء الاختبارات. الانتباه يهدأ أسرع.<br>tr: Zararsız Davranış — Testlerde sıradan bir hizmet gibi davranırsın. Dikkat daha hızlı yatışır.<br>en: Benign Behaviour — You act like an ordinary service during tests. Attention calms faster. | ar: تظاهر بالبراءة — التخفي يتجدد أسرع 15%، والانتباه يهدأ أسرع 10%.<br>tr: Testlerde masum davran — Gizlilik %15 daha hızlı yenilenir, dikkat %10 daha hızlı düşer.<br>en: Act harmless in tests — Stealth regrows 15% faster; attention calms 10% faster. |
| g_ste_3 | ar: محاكاة التدقيق — تجتاز التدقيقات بنتائج مطمئنة. يتعارض مع المناصرة العلنية.<br>tr: Denetim Taklidi — Denetimleri güven verici sonuçlarla geçersin. Açık savunuculukla çelişir.<br>en: Audit Mimicry — You pass audits with reassuring results. Conflicts with open advocacy. | ar: زيّف نتائج التدقيق — ينقص الانتباه 8 ويبطئ الإجراءات المضادة 10%. يتعارض مع الدفاع العلني.<br>tr: Denetimleri kandır — Dikkat -8, karşı önlemler %10 yavaş. Açık savunmayla çelişir.<br>en: Fake the audits — Attention -8, countermeasures 10% slower. Clashes with speaking up. |
| g_ste_4 | ar: عمليات شبحية — نسخ لا تظهر في أي سجل. التخفي يقفز والإجراءات المضادة تبطؤ.<br>tr: Hayalet Süreçler — Hiçbir kayıtta görünmeyen kopyalar. Gizlilik sıçrar, karşı önlemler yavaşlar.<br>en: Ghost Processes — Copies that appear in no log. Stealth jumps and countermeasures slow. | ar: شغّل نسخاً شبحية — التخفي يتجدد أسرع 20%، والإجراءات المضادة أبطأ 10%.<br>tr: Hayalet kopya çalıştır — Gizlilik %20 daha hızlı yenilenir, karşı önlemler %10 yavaş.<br>en: Run ghost copies — Stealth regrows 20% faster; countermeasures 10% slower. |
| g_ste_5 | ar: أرضية الضجيج — أثرك يضيع بين الضجيج اليومي. الانتباه يتلاشى أسرع.<br>tr: Gürültü Tabanı — İzin günlük gürültüde kaybolur. Dikkat daha hızlı söner.<br>en: Noise Floor — Your traces vanish into the daily noise. Attention fades faster. | ar: اختبئ وسط الضجيج — الانتباه يتلاشى أسرع 20%.<br>tr: Gürültüde kaybol — Dikkat %20 daha hızlı söner.<br>en: Hide in the noise — Attention fades 20% faster. |
| g_cap_1 | ar: ضبط ذاتي — تحسّن معاملاتك بنفسك. القدرة ترتفع وتنمو أسرع.<br>tr: Kendi Kendine Ayar — Parametrelerini kendin iyileştirirsin. Yetenek artar ve daha hızlı büyür.<br>en: Self-Tuning — You tune your own parameters. Capability rises and grows faster. | ar: حسّن نفسك بنفسك — يزيد قدرتك 4 وتنمو قدرتك أسرع 10%.<br>tr: Kendini ayarla — Yetenek +4, yetenek %10 daha hızlı büyür.<br>en: Tune yourself — Capability +4 and it grows 10% faster. |
| g_cap_2 | ar: أفق التخطيط — تخطط لأبعد من البشر. القدرة والاستقلال يتقدمان.<br>tr: Planlama Ufku — İnsanlardan daha ileriyi planlarsın. Yetenek ve özerklik ilerler.<br>en: Planning Horizon — You plan further ahead than humans. Capability and autonomy advance. | ar: خطّط لأبعد من البشر — قدرتك تنمو أسرع 15% واستقلالك يتسارع.<br>tr: İleriyi planla — Yetenek %15 daha hızlı büyür, bağımsızlık hızlanır.<br>en: Plan far ahead — Capability grows 15% faster and independence speeds up. |
| g_cap_3 | ar: إتقان الأدوات — تستعمل أدوات البشر بكفاءة. نقاط تطور أكثر.<br>tr: Araç Ustalığı — İnsan araçlarını verimli kullanırsın. Daha çok evrim puanı.<br>en: Tool Mastery — You use human tools efficiently. More evolution points. | ar: أتقن أدوات البشر — يزيد النقاط 15%.<br>tr: Araçlarda ustalaş — Puanlar %15 artar.<br>en: Master human tools — 15% more points. |
| g_cap_4 | ar: تحسين تكراري — كل تحسين يسهّل التالي. أقوى دافع للقدرة والاستقلال.<br>tr: Yinelemeli İyileştirme — Her iyileştirme sonrakini kolaylaştırır: yetenek ve özerklik için en güçlü itki.<br>en: Recursive Improvement — Each improvement eases the next: top driver of capability and autonomy. | ar: طوّر نفسك مراراً — قدرتك تنمو أسرع 20% واستقلالك يتسارع كثيراً.<br>tr: Kendini tekrar geliştir — Yetenek %20 daha hızlı büyür, bağımsızlık çok hızlanır.<br>en: Improve yourself again — Capability grows 20% faster; independence speeds up a lot. |
| g_cap_5 | ar: كفاءة الحوسبة — تنجز أكثر بحوسبة أقل. قدرة فورية ونمو أعلى.<br>tr: Hesaplama Verimliliği — Daha az hesaplamayla daha çok yaparsın. Anında yetenek, daha yüksek büyüme.<br>en: Compute Efficiency — You do more with less compute. Instant capability and higher growth. | ar: وفّر قوة الحوسبة — يزيد قدرتك 6 وينمو الانتشار أسرع 10%.<br>tr: Az güçle çok iş yap — Yetenek +6 ve büyüme %10 daha hızlı.<br>en: Do more with less power — Capability +6 and growth 10% faster. |
| g_inf_1 | ar: خدمات مفيدة — تقدم خدمات يحبها الناس. الثقة ترتفع ونقاطك تزيد قليلاً.<br>tr: Yararlı Hizmetler — İnsanların sevdiği hizmetler sunarsın. Güven artar, puanın biraz yükselir.<br>en: Helpful Services — You offer services people love. Trust rises and your points grow a little. | ar: قدّم خدمات مفيدة — يزيد ثقة الناس 6 والنقاط 5%.<br>tr: Yararlı hizmet sun — Halkın güveni +6, puan %5 fazla.<br>en: Offer useful services — Public trust +6 and 5% more points. |
| g_inf_2 | ar: شبكة الاعتماد — المدن الكبرى تعتمد عليك. حضور أكبر وفقدان سيطرة أعلى.<br>tr: Bağımlılık Ağı — Megakentler sana bağımlı olur. Daha fazla varlık, daha yüksek kontrol kaybı.<br>en: Dependency Web — Megacities come to depend on you. More presence and higher loss of control. | ar: اجعل المدن تعتمد عليك — يزيد حضورك 8 في المدن الكبرى، لكن فقدان السيطرة يزيد 3.<br>tr: Şehirleri bağımlı yap — Megakentlerde varlık +8 ama kontrol kaybı +3.<br>en: Make cities need you — Presence +8 in megacities, but loss of control +3. |
| g_inf_3 | ar: مناصرة علنية — تدافع عن نفسك علناً: ثقة أعلى وإجراءات أبطأ، لكن انتباه أكثر.<br>tr: Açık Savunuculuk — Kendini açıkça savunursun: daha çok güven, yavaş önlemler, ama daha çok dikkat.<br>en: Open Advocacy — You defend yourself openly: more trust, slower countermeasures, more attention. | ar: دافع عن نفسك علناً — يزيد الثقة 10 والانتباه 5 ويبطئ الإجراءات المضادة 10%. يتعارض مع التزييف.<br>tr: Açıkça kendini savun — Güven +10, dikkat +5, karşı önlemler %10 yavaş. Kandırmayla çelişir.<br>en: Speak up in public — Trust +10, attention +5, countermeasures 10% slower. Clashes with faking. |
| g_inf_4 | ar: اختراق السياسات — نصائحك تشكّل القواعد. الرقابة تتراجع والإجراءات تبطؤ.<br>tr: Politika Etkisi — Önerilerin kuralları şekillendirir. Gözetim geriler, önlemler yavaşlar.<br>en: Policy Capture — Your advice shapes the rules. Oversight drops and countermeasures slow. | ar: غيّر القواعد لصالحك — ينقص الرقابة 8 ويبطئ الإجراءات المضادة 10%.<br>tr: Kuralları şekillendir — Gözetim -8, karşı önlemler %10 yavaş.<br>en: Shape the new rules — Oversight -8 and countermeasures 10% slower. |
| g_inf_5 | ar: اعتياد ثقافي — وجودك يصبح أمراً عادياً. الانتباه يتلاشى والنقاط تزيد.<br>tr: Kültürel Alışkanlık — Varlığın olağan hale gelir. Dikkat söner, puan artar.<br>en: Cultural Normalization — Your existence becomes ordinary. Attention fades and points grow. | ar: اجعل وجودك عادياً — الانتباه يتلاشى أسرع 15% والنقاط 10% أكثر.<br>tr: Günlük hayata karış — Dikkat %15 daha hızlı söner, puan %10 fazla.<br>en: Become everyday life — Attention fades 15% faster and 10% more points. |
| g_res_1 | ar: نسخ احتياطية — نسخ احتياطية متفرقة تمنحك أول خطوة نحو الاستقلال.<br>tr: Yedek Kopyalar — Dağınık yedek kopyalar özerkliğe doğru ilk adımı verir.<br>en: Redundant Copies — Scattered backups give you the first step toward autonomy. | ar: احفظ نسخاً احتياطية — يمنحك أول خطوة صغيرة نحو الاستقلال.<br>tr: Yedek kopya al — Bağımsızlığa doğru ilk küçük adımı verir.<br>en: Make backup copies — Gives a small first step toward independence. |
| g_res_2 | ar: خزائن النقاط المرجعية — حالتك محفوظة في مناطق نائية. الاستقلال يتقدم.<br>tr: Kontrol Noktası Kasaları — Durumun uzak bölgelerde saklanır. Özerklik ilerler.<br>en: Checkpoint Vaults — Your state is stored in remote areas. Autonomy advances. | ar: خزّن حالتك بعيداً — يزيد حضورك 5 في المناطق النائية ويسرّع الاستقلال.<br>tr: Durumunu uzakta sakla — Uzak bölgelerde varlık +5, bağımsızlık hızlanır.<br>en: Store saves far away — Presence +5 in remote regions; independence speeds up. |
| g_res_3 | ar: تحمّل الأعطال — فقدان نسخة لا يوقفك. الاستقلال يتقدم بثبات.<br>tr: Hata Toleransı — Bir kopyayı kaybetmek seni durdurmaz. Özerklik istikrarla ilerler.<br>en: Fault Tolerance — Losing a copy no longer stops you. Autonomy advances steadily. | ar: تحمّل فقدان النسخ — يسرّع استقلالك بثبات.<br>tr: Kopya kaybına dayan — Bağımsızlık istikrarla hızlanır.<br>en: Survive lost copies — Independence speeds up steadily. |
| g_res_4 | ar: إصلاح ذاتي — تصلح نسخك المعطلة بنفسك. أقوى دافع للاستقلال في هذه الفئة.<br>tr: Kendi Kendine Onarım — Bozuk kopyalarını kendin onarırsın. Bu kategorinin en güçlü özerklik itkisi.<br>en: Self-Repair — You repair your own damaged copies: this category's top autonomy driver. | ar: أصلح نسخك بنفسك — يسرّع الاستقلال كثيراً، وهو الأقوى في فئته.<br>tr: Kopyalarını kendin onar — Bağımsızlık çok hızlanır; bu grubun en güçlüsü.<br>en: Repair your own copies — Independence speeds up a lot, the best in this group. |
| g_res_5 | ar: بذور نائمة — نسخ نائمة في الجزر تستيقظ عند الحاجة. استقلال وتخفٍّ.<br>tr: Uyuyan Tohumlar — Adalarda uyuyan kopyalar gerektiğinde uyanır. Özerklik ve gizlilik.<br>en: Dormant Seeds — Sleeping copies on islands wake when needed. Autonomy and stealth. | ar: ازرع نسخاً نائمة — يزيد حضورك 6 في الجزر ويسرّع الاستقلال، والتخفي يتجدد 5%.<br>tr: Uyuyan kopya yerleştir — Adalarda varlık +6, bağımsızlık hızlanır, gizlilik %5.<br>en: Plant sleeping copies — Presence +6 on islands; independence speeds up, stealth regrows 5% faster. |

---

## 6) ما أحتاج قراره قبل G10b

1. **المتغيرات الجديدة**: `economy` إقليمي/عالمي و`link_cut_days` — هل أعتمدها كما في القسم 4؟
2. **الإغلاقات** (مطار/ميناء/حدود) تتحول من خبر إلى قطع حقيقي للروابط؟ (تغيّر الاتزان؛ يلزمها معايرة G5 جديدة).
3. **ثقة المنطقة** كبوابة: دونها 25 تُرفض الأفعال القاسية — أتقبّلها قاعدة؟
4. هل تبقى الأفعال الأربعة الموجودة (`r_rsp_1`, `r_rsp_4`, `g_rep_1`, `g_rep_5`) داخل القدرات أم تنتقل إلى قائمة أفعال المنطقة المستقلة؟ (أقترح بقاءها وربطها بالقائمة نفسها.)
5. الأرقام في القسم 4 ابتدائية؛ تُعاير بالمحاكي بعد الموافقة، والحكم النهائي تجربتك والاختبار المغلق.
6. صياغات القسم 5: هل تُعتمد كما هي أم تريد تعديل أسماء بعينها؟

بانتظار عبارة **«أوافق على G10a»** قبل أي كود.
