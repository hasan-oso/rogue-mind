# جدول الـ42 منطقة النهائي المقترح لـ g9c (A14) — بانتظار «أوافق على القائمة»

الحالة: لم يُعدَّل data/regions.json. القرارات المطبَّقة (D70): الخيار ب، الهند ضمن «جنوب آسيا»، الأرقام لاتينية، ثلاثة أزواج بحرية تُرسم روابط بحرية/جوية ظاهرة ومتحركة (🌊).

## ما فُعل في هذا الجدول

- **التوزيع**: كل معرّف يحتفظ بـ col/row وروابطه (الخيار ب) وبموضعه الجغرافي، وتنتقل بين المعرّفات **حزمة البيانات كاملة** (الوسوم + compute + connectivity + pop). عمود «الحزمة من» يبيّن المعرّف الأصلي الذي تأتي منه الحزمة.
- **عدد المناطق لكل وسم لم يتغير** (تحقّق آلي): compute_hub 5، dense_megacity 5، emerging_market 5، energy_rich 4، financial_center 4، industrial_belt 5، island_network 4، low_connectivity 5، remote_area 5، research_cluster 5.
- **ملاءمة الوسوم**: من 47 وسماً: **38 ملاءمة قوية (✓✓)**، **9 مقبولة (✓)**، **0 غير ملائمة (⚠)**. (في الخيار ب السابق كان 21 وسماً غير ملائم.) التقييم من جدول ملاءمة وضعتُه أنا في tool/geo/compat.py ويمكن مراجعته.
- **وسوم «المركز العالمي»**: compute_hub: الخليج واليمن، ماليزيا وسنغافورة، المملكة المتحدة وأيرلندا، اليابان، الصين · financial_center: مصر، فرنسا وإيبيريا، الجنوب الأفريقي، أمريكا · research_cluster: الأرجنتين وتشيلي وأوروغواي، الدول الشمالية، ألمانيا وأوروبا الوسطى، شبه الجزيرة الكورية، كندا.
- القيد المقصود: لا يبقى compute_hub أو financial_center أو research_cluster على منطقة لا تلائمه؛ تحقق (0 غير ملائم).
- الأعمدة: «ر» رابط من regions.json، «س» جار سداسي من col/row، 🌊 = زوج بحري يُرسم رابطاً بحرياً/جوياً ظاهراً ومتحركاً.

## الجدول

| # | المعرّف | الاسم العربي | English | الوسوم | compute/اتصال/سكان | الحزمة من | ملاءمة الوسوم | الجيران |
|---|---|---|---|---|---|---|---|---|
| 1 | veldra | مصر | Egypt | financial_center | 66/92/5 | alvessa | ✓ financial_center (مقبول) | بلاد الشام والعراق(س)، السعودية(س)، شرق أفريقيا(ر) |
| 2 | oskary | بلاد الشام والعراق | Levant & Iraq | energy_rich, low_connectivity | 46/22/3 | soriq | ✓ energy_rich (مقبول)، ✓✓ low_connectivity | مصر(س)، تركيا(س)، السعودية(س)، الخليج واليمن(س)، إيران(س) |
| 3 | brenmoor | تركيا | Turkey | industrial_belt | 54/64/6 | pollarn | ✓✓ industrial_belt | بلاد الشام والعراق(س)، إيران(س)، إيطاليا واليونان(ر) |
| 4 | talow | السعودية | Saudi Arabia | energy_rich | 50/52/3 | sarnol | ✓✓ energy_rich | مصر(س)، بلاد الشام والعراق(س)، الخليج واليمن(س) |
| 5 | hesmark | الخليج واليمن | Gulf States & Yemen | compute_hub | 90/84/4 | ardasca | ✓✓ compute_hub | بلاد الشام والعراق(س)، السعودية(س)، إيران(س)، شرق أفريقيا(ر) |
| 6 | corvane | إيران | Iran | energy_rich | 48/50/4 | oyonde | ✓✓ energy_rich | بلاد الشام والعراق(س)، تركيا(س)، الخليج واليمن(س)، جنوب آسيا(ر) |
| 7 | ardasca | بابوا وجزر المحيط الهادئ | Papua & Pacific Islands | island_network | 38/68/2 | orlocay | ✓✓ island_network | 🌊الفلبين(س)، أستراليا ونيوزيلندا(س)، إندونيسيا(س) |
| 8 | lumenne | الفلبين | Philippines | emerging_market | 36/56/7 | kessol | ✓✓ emerging_market | 🌊بابوا وجزر المحيط الهادئ(س)، ماليزيا وسنغافورة(س)، إندونيسيا(س) |
| 9 | perrow | ماليزيا وسنغافورة | Malaysia & Singapore | island_network, compute_hub | 86/76/3 | tessane | ✓✓ island_network، ✓✓ compute_hub | الفلبين(س)، إندونيسيا(س)، جنوب شرق آسيا القارية(س) |
| 10 | dunvar | أستراليا ونيوزيلندا | Australia & New Zealand | remote_area | 16/28/2 | ithmar | ✓✓ remote_area | بابوا وجزر المحيط الهادئ(س)، إندونيسيا(س) |
| 11 | sarnol | إندونيسيا | Indonesia | dense_megacity | 60/86/9 | yelvane | ✓✓ dense_megacity | بابوا وجزر المحيط الهادئ(س)، الفلبين(س)، ماليزيا وسنغافورة(س)، أستراليا ونيوزيلندا(س)، 🌊جنوب شرق آسيا القارية(س) |
| 12 | ithmar | جنوب شرق آسيا القارية | Mainland Southeast Asia | industrial_belt | 54/64/6 | nerrick | ✓✓ industrial_belt | ماليزيا وسنغافورة(س)، 🌊إندونيسيا(س)، الصين(ر) |
| 13 | kessol | فنزويلا وغويانا | Venezuela & Guyana | remote_area | 14/34/2 | nurmak | ✓ remote_area (مقبول) | البرازيل(س)، كولومبيا والإكوادور(س)، الكاريبي(ر) |
| 14 | marrabel | البرازيل | Brazil | emerging_market | 34/54/7 | falreach | ✓✓ emerging_market | فنزويلا وغويانا(س)، بوليفيا وباراغواي(س)، كولومبيا والإكوادور(س)، بيرو(س)، الأرجنتين وتشيلي وأوروغواي(س) |
| 15 | oyonde | بوليفيا وباراغواي | Bolivia & Paraguay | remote_area | 14/30/2 | corvane | ✓✓ remote_area | البرازيل(س)، بيرو(ر)، الأرجنتين وتشيلي وأوروغواي(س) |
| 16 | tivara | كولومبيا والإكوادور | Colombia & Ecuador | low_connectivity | 22/20/4 | tunrick | ✓ low_connectivity (مقبول) | فنزويلا وغويانا(س)، البرازيل(س)، بيرو(س)، أمريكا الوسطى(ر) |
| 17 | qasserin | بيرو | Peru | remote_area | 15/32/2 | wendrel | ✓✓ remote_area | البرازيل(س)، بوليفيا وباراغواي(ر)، كولومبيا والإكوادور(س)، الأرجنتين وتشيلي وأوروغواي(س) |
| 18 | elune | الأرجنتين وتشيلي وأوروغواي | Argentina, Chile & Uruguay | research_cluster | 70/80/3 | lumenne | ✓✓ research_cluster | البرازيل(س)، بوليفيا وباراغواي(س)، بيرو(س) |
| 19 | nerrick | شرق أوروبا | Eastern Europe | industrial_belt | 55/66/6 | brenmoor | ✓✓ industrial_belt | إيطاليا واليونان(س)، الدول الشمالية(س)، ألمانيا وأوروبا الوسطى(س)، روسيا(ر) |
| 20 | falreach | إيطاليا واليونان | Italy & Greece | island_network | 42/72/3 | lirren | ✓ island_network (مقبول) | تركيا(ر)، شرق أوروبا(س)، فرنسا وإيبيريا(س)، ألمانيا وأوروبا الوسطى(س) |
| 21 | grestad | فرنسا وإيبيريا | France & Iberia | financial_center | 66/92/5 | talow | ✓✓ financial_center | إيطاليا واليونان(س)، ألمانيا وأوروبا الوسطى(س)، المملكة المتحدة وأيرلندا(س)، شمال أفريقيا(ر) |
| 22 | solwyn | الدول الشمالية | Nordic Countries | research_cluster | 70/80/3 | solwyn | ✓✓ research_cluster | شرق أوروبا(س)، ألمانيا وأوروبا الوسطى(س)، كندا(ر) |
| 23 | umbrad | ألمانيا وأوروبا الوسطى | Germany & Central Europe | research_cluster | 72/82/4 | oskary | ✓✓ research_cluster | شرق أوروبا(س)، إيطاليا واليونان(س)، فرنسا وإيبيريا(س)، الدول الشمالية(س)، المملكة المتحدة وأيرلندا(س) |
| 24 | haldis | المملكة المتحدة وأيرلندا | UK & Ireland | compute_hub | 88/82/4 | qasserin | ✓✓ compute_hub | فرنسا وإيبيريا(س)، ألمانيا وأوروبا الوسطى(س) |
| 25 | zorane | اليابان | Japan | compute_hub | 92/88/5 | veldra | ✓✓ compute_hub | 🌊الصين(س)، شبه الجزيرة الكورية(س)، روسيا(ر) |
| 26 | mitlan | الصين | China | compute_hub | 94/86/5 | zorane | ✓✓ compute_hub | جنوب شرق آسيا القارية(ر)، 🌊اليابان(س)، جنوب آسيا(س)، شبه الجزيرة الكورية(س)، روسيا(س)، آسيا الوسطى(س)، منغوليا(ر) |
| 27 | baskoy | جنوب آسيا | South Asia | dense_megacity | 60/84/9 | haldis | ✓✓ dense_megacity | إيران(ر)، الصين(س)، آسيا الوسطى(س) |
| 28 | rhoden | شبه الجزيرة الكورية | Korean Peninsula | research_cluster | 72/80/3 | kresmir | ✓✓ research_cluster | اليابان(س)، الصين(س)، روسيا(س) |
| 29 | alvessa | روسيا | Russia | industrial_belt | 56/66/6 | baskoy | ✓ industrial_belt (مقبول) | شرق أوروبا(ر)، اليابان(ر)، الصين(س)، شبه الجزيرة الكورية(س)، آسيا الوسطى(س)، أمريكا(ر)، منغوليا(ر) |
| 30 | tunrick | آسيا الوسطى | Central Asia | low_connectivity | 24/18/4 | tivara | ✓✓ low_connectivity | الصين(س)، جنوب آسيا(س)، روسيا(س) |
| 31 | yelvane | غرب أفريقيا والساحل | West Africa & Sahel | emerging_market | 36/56/7 | dorsan | ✓ emerging_market (مقبول) | شمال أفريقيا(س)، نيجيريا وخليج غينيا(س)، وسط أفريقيا(س) |
| 32 | dorsan | شمال أفريقيا | North Africa | energy_rich | 52/48/3 | rhoden | ✓✓ energy_rich | فرنسا وإيبيريا(ر)، غرب أفريقيا والساحل(س)، شرق أفريقيا(س)، وسط أفريقيا(س) |
| 33 | kresmir | شرق أفريقيا | East Africa | dense_megacity | 58/84/9 | marrabel | ✓ dense_megacity (مقبول) | مصر(ر)، الخليج واليمن(ر)، شمال أفريقيا(س)، وسط أفريقيا(س)، الجنوب الأفريقي(س) |
| 34 | pollarn | نيجيريا وخليج غينيا | Nigeria & Gulf of Guinea | dense_megacity | 62/86/9 | hesmark | ✓✓ dense_megacity | غرب أفريقيا والساحل(س)، وسط أفريقيا(س) |
| 35 | wendrel | وسط أفريقيا | Central Africa | emerging_market | 38/58/7 | mitlan | ✓ emerging_market (مقبول) | غرب أفريقيا والساحل(س)، شمال أفريقيا(س)، شرق أفريقيا(س)، نيجيريا وخليج غينيا(س)، الجنوب الأفريقي(س) |
| 36 | soriq | الجنوب الأفريقي | Southern Africa | financial_center | 64/90/5 | grestad | ✓✓ financial_center | شرق أفريقيا(س)، وسط أفريقيا(س) |
| 37 | lirren | كندا | Canada | research_cluster | 74/78/3 | elune | ✓✓ research_cluster | الدول الشمالية(ر)، أمريكا(ر) |
| 38 | amavi | أمريكا | United States | financial_center, dense_megacity | 68/94/10 | perrow | ✓✓ financial_center، ✓✓ dense_megacity | روسيا(ر)، كندا(ر)، الكاريبي(ر)، المكسيك(ر) |
| 39 | tessane | الكاريبي | Caribbean | island_network | 40/70/3 | amavi | ✓✓ island_network | فنزويلا وغويانا(ر)، أمريكا(ر)، المكسيك(ر)، أمريكا الوسطى(ر) |
| 40 | orlocay | منغوليا | Mongolia | remote_area, low_connectivity | 12/16/2 | umbrad | ✓✓ remote_area، ✓✓ low_connectivity | الصين(ر)، روسيا(ر) |
| 41 | nurmak | المكسيك | Mexico | industrial_belt | 52/62/6 | dunvar | ✓✓ industrial_belt | أمريكا(ر)، الكاريبي(ر)، أمريكا الوسطى(ر) |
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
