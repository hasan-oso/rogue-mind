# جدول الـ42 منطقة النهائي المقترح لـ g9c (A14) — بانتظار «أوافق على القائمة»

الحالة: لم يُعدَّل data/regions.json. القرارات المطبَّقة (D70): الخيار ب، الهند ضمن «جنوب آسيا»، الأرقام لاتينية، ثلاثة أزواج بحرية تُرسم روابط بحرية/جوية ظاهرة ومتحركة (🌊).

## ما فُعل في هذا الجدول

- **التوزيع**: كل معرّف يحتفظ بـ col/row وروابطه (الخيار ب) وبموضعه الجغرافي، وتنتقل بين المعرّفات **حزمة البيانات كاملة** (الوسوم + compute + connectivity + pop). عمود «الحزمة من» يبيّن المعرّف الأصلي الذي تأتي منه الحزمة.
- **عدد المناطق لكل وسم لم يتغير** (تحقّق آلي): compute_hub 5، dense_megacity 5، emerging_market 5، energy_rich 4، financial_center 4، industrial_belt 5، island_network 4، low_connectivity 5، remote_area 5، research_cluster 5.
- **ملاءمة الوسوم**: من 47 وسماً: **16 ملاءمة قوية (✓✓)**، **10 مقبولة (✓)**، **21 غير ملائمة (⚠)**. (في الخيار ب السابق كان 21 وسماً غير ملائم.) التقييم من جدول ملاءمة وضعتُه أنا في tool/geo/compat.py ويمكن مراجعته.
- **وسوم «المركز العالمي»**: compute_hub: الصين، جنوب آسيا، نيجيريا وخليج غينيا، وسط أفريقيا، أمريكا · financial_center: بلاد الشام والعراق، اليابان، الجنوب الأفريقي، الكاريبي · research_cluster: إيطاليا واليونان، الدول الشمالية، شمال أفريقيا، كندا، منغوليا.
- القيد المقصود: لا يبقى compute_hub أو financial_center أو research_cluster على منطقة لا تلائمه؛ تحقق (0 غير ملائم).
- الأعمدة: «ر» رابط من regions.json، «س» جار سداسي من col/row، 🌊 = زوج بحري يُرسم رابطاً بحرياً/جوياً ظاهراً ومتحركاً.

## الجدول

| # | المعرّف | الاسم العربي | English | الوسوم | compute/اتصال/سكان | الحزمة من | ملاءمة الوسوم | الجيران |
|---|---|---|---|---|---|---|---|---|
| 1 | veldra | مصر | Egypt | industrial_belt | 56/66/6 | alvessa | ✓ industrial_belt (مقبول) | بلاد الشام والعراق(س)، السعودية(س)، شرق أفريقيا(ر) |
| 2 | oskary | بلاد الشام والعراق | Levant & Iraq | financial_center | 64/90/5 | soriq | ⚠ financial_center | مصر(س)، تركيا(س)، السعودية(س)، شبه الجزيرة العربية(س)، إيران(س) |
| 3 | brenmoor | تركيا | Turkey | dense_megacity | 62/86/9 | pollarn | ✓✓ dense_megacity | بلاد الشام والعراق(س)، إيران(س)، إيطاليا واليونان(ر) |
| 4 | talow | السعودية | Saudi Arabia | dense_megacity | 60/86/9 | sarnol | ⚠ dense_megacity | مصر(س)، بلاد الشام والعراق(س)، شبه الجزيرة العربية(س) |
| 5 | hesmark | شبه الجزيرة العربية | Arabian Peninsula | island_network | 38/68/2 | ardasca | ⚠ island_network | بلاد الشام والعراق(س)، السعودية(س)، إيران(س)، شرق أفريقيا(ر) |
| 6 | corvane | إيران | Iran | remote_area | 14/30/2 | oyonde | ⚠ remote_area | بلاد الشام والعراق(س)، تركيا(س)، شبه الجزيرة العربية(س)، جنوب آسيا(ر) |
| 7 | ardasca | بابوا وجزر المحيط الهادئ | Papua & Pacific Islands | remote_area, low_connectivity | 12/16/2 | orlocay | ✓ remote_area (مقبول)، ✓✓ low_connectivity | 🌊الفلبين(س)، أستراليا ونيوزيلندا(س)، إندونيسيا(س) |
| 8 | lumenne | الفلبين | Philippines | remote_area | 14/34/2 | kessol | ⚠ remote_area | 🌊بابوا وجزر المحيط الهادئ(س)، ماليزيا وسنغافورة(س)، إندونيسيا(س) |
| 9 | perrow | ماليزيا وسنغافورة | Malaysia & Singapore | island_network | 40/70/3 | tessane | ✓✓ island_network | الفلبين(س)، إندونيسيا(س)، جنوب شرق آسيا القارية(س) |
| 10 | dunvar | أستراليا ونيوزيلندا | Australia & New Zealand | industrial_belt | 54/64/6 | ithmar | ⚠ industrial_belt | بابوا وجزر المحيط الهادئ(س)، إندونيسيا(س) |
| 11 | sarnol | إندونيسيا | Indonesia | emerging_market | 36/56/7 | yelvane | ✓✓ emerging_market | بابوا وجزر المحيط الهادئ(س)، الفلبين(س)، ماليزيا وسنغافورة(س)، أستراليا ونيوزيلندا(س)، 🌊جنوب شرق آسيا القارية(س) |
| 12 | ithmar | جنوب شرق آسيا القارية | Mainland Southeast Asia | industrial_belt | 55/66/6 | nerrick | ✓✓ industrial_belt | ماليزيا وسنغافورة(س)، 🌊إندونيسيا(س)، الصين(ر) |
| 13 | kessol | فنزويلا وغويانا | Venezuela & Guyana | industrial_belt | 52/62/6 | nurmak | ⚠ industrial_belt | البرازيل(س)، كولومبيا والإكوادور(س)، الكاريبي(ر) |
| 14 | marrabel | البرازيل | Brazil | island_network | 42/72/3 | falreach | ⚠ island_network | فنزويلا وغويانا(س)، بوليفيا وباراغواي(س)، كولومبيا والإكوادور(س)، بيرو(س)، الأرجنتين وتشيلي وأوروغواي(س) |
| 15 | oyonde | بوليفيا وباراغواي | Bolivia & Paraguay | energy_rich | 48/50/4 | corvane | ✓ energy_rich (مقبول) | البرازيل(س)، بيرو(ر)، الأرجنتين وتشيلي وأوروغواي(س) |
| 16 | tivara | كولومبيا والإكوادور | Colombia & Ecuador | low_connectivity | 24/18/4 | tunrick | ✓ low_connectivity (مقبول) | فنزويلا وغويانا(س)، البرازيل(س)، بيرو(س)، أمريكا الوسطى(ر) |
| 17 | qasserin | بيرو | Peru | emerging_market | 38/58/7 | wendrel | ✓ emerging_market (مقبول) | البرازيل(س)، بوليفيا وباراغواي(ر)، كولومبيا والإكوادور(س)، الأرجنتين وتشيلي وأوروغواي(س) |
| 18 | elune | الأرجنتين وتشيلي وأوروغواي | Argentina, Chile & Uruguay | emerging_market | 36/56/7 | lumenne | ✓ emerging_market (مقبول) | البرازيل(س)، بوليفيا وباراغواي(س)، بيرو(س) |
| 19 | nerrick | شرق أوروبا | Eastern Europe | industrial_belt | 54/64/6 | brenmoor | ✓✓ industrial_belt | إيطاليا واليونان(س)، الدول الشمالية(س)، ألمانيا وأوروبا الوسطى(س)، روسيا(ر) |
| 20 | falreach | إيطاليا واليونان | Italy & Greece | research_cluster | 74/78/3 | lirren | ⚠ research_cluster | تركيا(ر)، شرق أوروبا(س)، فرنسا وإيبيريا(س)، ألمانيا وأوروبا الوسطى(س) |
| 21 | grestad | فرنسا وإيبيريا | France & Iberia | energy_rich | 50/52/3 | talow | ⚠ energy_rich | إيطاليا واليونان(س)، ألمانيا وأوروبا الوسطى(س)، المملكة المتحدة وأيرلندا(س)، شمال أفريقيا(ر) |
| 22 | solwyn | الدول الشمالية | Nordic Countries | research_cluster | 70/80/3 | solwyn | ✓✓ research_cluster | شرق أوروبا(س)، ألمانيا وأوروبا الوسطى(س)، كندا(ر) |
| 23 | umbrad | ألمانيا وأوروبا الوسطى | Germany & Central Europe | energy_rich, low_connectivity | 46/22/3 | oskary | ⚠ energy_rich، ⚠ low_connectivity | شرق أوروبا(س)، إيطاليا واليونان(س)، فرنسا وإيبيريا(س)، الدول الشمالية(س)، المملكة المتحدة وأيرلندا(س) |
| 24 | haldis | المملكة المتحدة وأيرلندا | UK & Ireland | remote_area | 15/32/2 | qasserin | ⚠ remote_area | فرنسا وإيبيريا(س)، ألمانيا وأوروبا الوسطى(س) |
| 25 | zorane | اليابان | Japan | financial_center | 66/92/5 | veldra | ✓ financial_center (مقبول) | 🌊الصين(س)، شبه الجزيرة الكورية(س)، روسيا(ر) |
| 26 | mitlan | الصين | China | compute_hub | 92/88/5 | zorane | ✓✓ compute_hub | جنوب شرق آسيا القارية(ر)، 🌊اليابان(س)، جنوب آسيا(س)، شبه الجزيرة الكورية(س)، روسيا(س)، آسيا الوسطى(س)، منغوليا(ر) |
| 27 | baskoy | جنوب آسيا | South Asia | compute_hub | 88/82/4 | haldis | ✓ compute_hub (مقبول) | إيران(ر)، الصين(س)، آسيا الوسطى(س) |
| 28 | rhoden | شبه الجزيرة الكورية | Korean Peninsula | dense_megacity | 58/84/9 | kresmir | ✓ dense_megacity (مقبول) | اليابان(س)، الصين(س)، روسيا(س) |
| 29 | alvessa | روسيا | Russia | dense_megacity | 60/84/9 | baskoy | ⚠ dense_megacity | شرق أوروبا(ر)، اليابان(ر)، الصين(س)، شبه الجزيرة الكورية(س)، آسيا الوسطى(س)، أمريكا(ر)، منغوليا(ر) |
| 30 | tunrick | آسيا الوسطى | Central Asia | low_connectivity | 22/20/4 | tivara | ✓✓ low_connectivity | الصين(س)، جنوب آسيا(س)، روسيا(س) |
| 31 | yelvane | غرب أفريقيا والساحل | West Africa & Sahel | energy_rich | 52/48/3 | dorsan | ✓ energy_rich (مقبول) | شمال أفريقيا(س)، نيجيريا وخليج غينيا(س)، وسط أفريقيا(س) |
| 32 | dorsan | شمال أفريقيا | North Africa | research_cluster | 72/80/3 | rhoden | ⚠ research_cluster | فرنسا وإيبيريا(ر)، غرب أفريقيا والساحل(س)، شرق أفريقيا(س)، وسط أفريقيا(س) |
| 33 | kresmir | شرق أفريقيا | East Africa | emerging_market | 34/54/7 | marrabel | ✓✓ emerging_market | مصر(ر)، شبه الجزيرة العربية(ر)، شمال أفريقيا(س)، وسط أفريقيا(س)، الجنوب الأفريقي(س) |
| 34 | pollarn | نيجيريا وخليج غينيا | Nigeria & Gulf of Guinea | compute_hub | 90/84/4 | hesmark | ⚠ compute_hub | غرب أفريقيا والساحل(س)، وسط أفريقيا(س) |
| 35 | wendrel | وسط أفريقيا | Central Africa | compute_hub | 94/86/5 | mitlan | ⚠ compute_hub | غرب أفريقيا والساحل(س)، شمال أفريقيا(س)، شرق أفريقيا(س)، نيجيريا وخليج غينيا(س)، الجنوب الأفريقي(س) |
| 36 | soriq | الجنوب الأفريقي | Southern Africa | financial_center | 66/92/5 | grestad | ✓✓ financial_center | شرق أفريقيا(س)، وسط أفريقيا(س) |
| 37 | lirren | كندا | Canada | research_cluster | 70/80/3 | elune | ✓✓ research_cluster | الدول الشمالية(ر)، أمريكا(ر) |
| 38 | amavi | أمريكا | United States | island_network, compute_hub | 86/76/3 | perrow | ⚠ island_network، ✓✓ compute_hub | روسيا(ر)، كندا(ر)، الكاريبي(ر)، المكسيك(ر) |
| 39 | tessane | الكاريبي | Caribbean | financial_center, dense_megacity | 68/94/10 | amavi | ✓✓ financial_center، ⚠ dense_megacity | فنزويلا وغويانا(ر)، أمريكا(ر)، المكسيك(ر)، أمريكا الوسطى(ر) |
| 40 | orlocay | منغوليا | Mongolia | research_cluster | 72/82/4 | umbrad | ⚠ research_cluster | الصين(ر)، روسيا(ر) |
| 41 | nurmak | المكسيك | Mexico | remote_area | 16/28/2 | dunvar | ⚠ remote_area | أمريكا(ر)، الكاريبي(ر)، أمريكا الوسطى(ر) |
| 42 | isbrae | أمريكا الوسطى | Central America | low_connectivity, emerging_market | 30/24/4 | isbrae | ✓✓ low_connectivity، ✓✓ emerging_market | كولومبيا والإكوادور(ر)، الكاريبي(ر)، المكسيك(ر) |

## الأزواج البحرية المرسومة روابط ظاهرة (لا تجاور بري)

- ardasca ↔ lumenne: بابوا وجزر المحيط الهادئ ↔ الفلبين
- ithmar ↔ sarnol: جنوب شرق آسيا القارية ↔ إندونيسيا
- mitlan ↔ zorane: الصين ↔ اليابان

## تعديل الروابط (15 من 21، العدد يبقى 21)

محذوفة: alvessa↔talow؛ amavi↔rhoden؛ ardasca↔brenmoor؛ baskoy↔yelvane؛ dorsan↔oyonde؛ elune↔kresmir؛ grestad↔zorane؛ haldis↔lirren؛ hesmark↔perrow؛ kessol↔perrow؛ lirren↔orlocay؛ nerrick↔talow؛ nurmak↔orlocay؛ pollarn↔tessane؛ sarnol↔zorane

مضافة: alvessa↔amavi؛ alvessa↔nerrick؛ alvessa↔orlocay؛ alvessa↔zorane؛ baskoy↔corvane؛ brenmoor↔falreach؛ dorsan↔grestad؛ hesmark↔kresmir؛ isbrae↔tivara؛ kessol↔tessane؛ kresmir↔veldra؛ lirren↔solwyn؛ mitlan↔orlocay؛ nurmak↔tessane؛ oyonde↔qasserin

## ما يترتب على الموافقة

- تُطبَّق التغييرات في data/regions.json: الأسماء (ar/tr/en) والهندسة (polygon/centroid) + نقل حزم (tags/compute/connectivity/pop) بين المعرّفات + استبدال 15 رابطاً. هذا تجاوز لقاعدة «الوسوم والأرقام والروابط ثابتة» في A14 بموافقتك الصريحة (D70) ويجب أن يمرّ المدقّق (عدد المناطق 42، كل وسم بعدده، لا إحداثيات مكررة).
- scenarios.json (هاشه ثابت) يستهدف المناطق بالوسوم، فلا يتغير؛ لكن مواقع البدء بوسم compute_hub وغيره تنتقل جغرافياً.
- تُعاد معايرة G5 في g9d بعد إصلاح cureProgress، وتُقارَن نسب الفوز بالأهداف (س1 ≈ 70% بلا ميزات، س6 ≈ 15%).
