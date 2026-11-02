# فهرس التخطيط — لعبة «الإشارة الأخيرة» (اسم عمل مؤقت، الاسم النهائي في STORE_KIT)

## ترتيب القراءة للوكيل
1. docs/00_INDEX.md (هذا الملف) — القاموس والقرارات.
2. docs/GAME_DESIGN.md — القواعد والصيغ والشاشات.
3. docs/DATA_SPEC.md — مخططات JSON وقواعد التحقق.
4. data/*.json — البيانات الفعلية (scenarios.json ثابت ولا يُعدَّل).
5. docs/BALANCE_PLAN.md — المحاكاة والأهداف الرقمية.
6. (المرحلة B) docs/TECH_PLAN.md ← docs/ASSETS.md ← docs/STORE_KIT.md ← docs/RISKS_AND_TIMELINE.md ← docs/AGENT_MASTER_PROMPT.md.

## قاموس المعرّفات المستخرج فعلياً من data/scenarios.json (لا تخترع غيرها)
- السيناريوهات: s1_first_signal (rescuer, free, tier1) · s2_open_weights (rogue_ai, 8, tier2) · s3_brownout (rescuer, 12, tier3) · s4_silent_partner (rogue_ai, 16, tier4) · s5_broken_trust (rescuer, 20, tier5) · s6_the_leap (rogue_ai, 24, tier6).
- متغيرات عامة مستعملة: loss_of_control, public_trust, oversight_global, ai_capability, ai_stealth, attention, containment_progress, autonomy_progress, countermeasure_progress, points.
- متغيرات منطقة مستعملة في التأثيرات: ai_presence, oversight, trust (compute وconnectivity ثابتان، لا تأثير يمسّهما).
- الوسوم المستعملة (كلها العشرة): compute_hub, research_cluster, industrial_belt, emerging_market, island_network, remote_area, financial_center, dense_megacity, energy_rich, low_connectivity.
- وسوم startRegions: compute_hub (×3 عبر السيناريوهات), research_cluster, emerging_market, energy_rich, financial_center, dense_megacity.
- الاستهداف المستعمل: "global" و {"tag":...} فقط. لا استهداف {"region":id} في أي سيناريو (المحرك يدعمه لكنه غير مستعمل).
- العمليات: add (282 مرة)، mul (14)، set (مرة واحدة: s6_e_leap يضبط attention=85). durationDays المستعملة: 40, 45, 60, 90, 120.
- أنواع الأحداث: news, crisis, opportunity, decision. المشغّلات: scripted{day} و random{weight,minDay,maxDay,conditions[],cooldownDays,once}. عوامل الشروط: ">=" و"<=".
- adHook المستعملة: intel_report, research_boost, quick_response, delay_opponent (6 مرات لكل واحدة). event_reroll غير مستعمل في أي سيناريو.
- معاملات الخصم للمنقذ: ai_growth_rate, ai_spread_rate, ai_stealth_base, ai_adaptation. للذكاء: human_response_rate, detection_sensitivity, regulation_speed, public_alarm_decay.
- فئات القدرات في categoryCostMultipliers: research, governance, infrastructure, society, response | replication, stealth, capability, influence, resilience.
- adaptiveDifficulty: perOwnedFeaturePct 1.5/2.0/2.5/3.0/3.5/4.0 وcapPct 15/20/25/30/35/40.
- startPoints: 15/12/12/10/10/8. visibilityPct: 60/100/45/100/50/100. adHooksStartDay: 30/35/35/40/40/40. durationDays=240 في الكل.
- شروط النهاية: containment_target 100 byDay 240 + loss_of_control_max 80 (المنقذ)؛ autonomy_target 100 + countermeasure_complete 100 (الذكاء).
- tutorialSteps (s1 فقط): when إما {"day":n} وإما {"var","op","value"}.
- النهايات: win, narrowWin, lose, narrowLose.

## سجل القرارات (Decisions)
- D01 الخريطة: 42 منطقة خيالية في 7 قارات خيالية، بلاطات سداسية مسطحة القمة تُرسم إجرائياً (بلا صورة خريطة)، الروابط = تجاور + روابط بحرية/جوية مصرّح بها في regions.json.
- D02 نبضة المحرك = يوم لعبة واحد. يوم = 3.0 ثانية بسرعة ×1؛ السرعات: إيقاف، ×1، ×2، ×4. 240 يوماً = 12 دقيقة بسرعة ×1.
- D03 دلالة mul: بلا durationDays من modifier = مضاعف معدل دائم للمباراة؛ بلا durationDays من حدث/خيار/معلم = ضرب فوري للقيمة مرة واحدة؛ مع durationDays = مضاعف معدل مؤقت. add بلا مدة = دائم؛ add مع مدة = يُعكس بعد انتهائها. set = تعيين مقيَّد.
- D04 ترتيب اليوم: أحداث scripted ← معالم ← حدث random (واحد كحد أقصى يومياً) ← أوامر اللاعب ← الخصم ← خطوة المحاكاة ← التقييد 0–100 (points 0–999).
- D05 visibilityPct = نسبة المناطق المكشوفة بقيمها الحقيقية عند البداية؛ الباقي ضبابي يعرض نطاقاً (منخفض/متوسط/مرتفع) حتى يكشفه البحث.
- D06 narrowWin: فوز مع loss_of_control ≥ 65 أو بعد اليوم 220 (المنقذ)، أو countermeasure ≥ 80 (الذكاء). narrowLose: خسارة مع containment/autonomy ≥ 70. انتهاء الأيام بلا فوز = خسارة.
- D07 القدرات لها حقل rates (إسهام يومي) إضافة إلى effects بالصيغة الثابتة؛ لأن الصيغة الثابتة لا تعبّر عن معدلات مستمرة.
- D08 الخصم في وضع المنقذ سكربت قواعد (لا بحث): ينمو، يتخفى بالتكيف، وينتشر إلى الجار الأعلى compute والأدنى oversight.
- D09 الأيقونات من خط Material Icons المدمج في Flutter (ترخيص Apache 2.0، بلا أصول إضافية)، ملوّنة بألوان الفئات. لا flutter_svg.
- D10 الخطوط: Noto Sans Arabic + Noto Sans (OFL)؛ التحقق في المرحلة B.
- D11 آلية المختبر: علم lastMatchDoubled يُستهلك عند أول فتح؛ تقدم الإعلانات لكل ميزة على حدة بسقف 2، لا يبدأ إلا والرصيد كافٍ، وينتهي بعد 24 ساعة.
- D12 المكافآت ثابتة: فوز 2 ملفات/3 أبحاث، خسارة 1/1؛ المضاعفة ×2؛ Hard +1/+1 وExpert +2/+2 (زيادات ثابتة لا نسب).
- D13 التحدي اليومي يستعمل s1 (أيام زوجية) أو s2 (فردية) ببذرة يومية ومعدِّل يومي عشوائي من قائمة ثابتة، متاح حتى لو كان s2 مقفلاً (لعب فقط).
- D14 حدث random واحد يومياً باحتمال أساسي 0.12 يرتفع إلى 0.20 إن مرّ 12 يوماً بلا حدث.
- D15 adaptiveDifficulty يضرب كل معاملات الخصم بـ (1 + min(capPct, n×perOwnedFeaturePct)/100).
- D16 مستويات الصعوبة داخل السيناريو: Normal ×1.0، Hard ×1.15، Expert ×1.3 على معاملات الخصم؛ تُفتح بالفوز بالمستوى السابق.
- D17 event_reroll معرَّف في ads_config لكنه معطّل (enabled=false) لأن السيناريوهات لا تستعمله.
- D18 الحزمة com.zirave.lastsignal (اسم عمل)؛ إن تغيّر الاسم في STORE_KIT يبقى معرّف الحزمة.
- D19 أُضيف data/balance.json لثوابت الصيغ (كل رقم خارج الكود).
- D20 سقف points 999؛ الفقاعات: نقاط 3–6، عمرها 8 أيام، تظهر على مناطق مكشوفة فقط.
- D21 الأحداث decision وcrisis توقف اللعبة تلقائياً؛ news تظهر شريطاً 4 ثوانٍ بلا إيقاف؛ opportunity توقف إن كان لها choices.
- D22 فرصة ثانية (إعلان) عند الخسارة: تعيد المتغير الحاسم إلى 70 (loss_of_control) أو تخصم 20 من countermeasure، مرة واحدة في المباراة.
- D23 بطاقة المشاركة PNG تُرسم من RepaintBoundary وتُشارك بـ share_plus بلا خادم.
- D24 كل المباريات تُحفظ تلقائياً كل 10 أيام لعبة وعند الإيقاف؛ حفظ واحد مؤقت + ملف دائم للتقدم.
- D25 الحالة الضبابية لا تمنع استهداف الاستجابة، لكنها تعرض التأثير بوصفه «تقديري».
- D26 السيناريوهات ثابتة؛ أي تعارض يُحسم لصالحها (مثال: mul بلا مدة على ai_presence في modifiers = مضاعف نمو، لا ضرب فوري).

## الافتراضات
- اللاعب العادي = يشتري قدرة كلما توافرت نقاط، يلتقط 60% من الفقاعات، يختار الخيار الأول في القرارات بنسبة 50%.
- الإعلانات التجريبية تكتمل خلال 5–30 ثانية؛ التوقيت الحقيقي يُقاس في الاختبار المغلق.
- جهاز الهدف الأدنى: أندرويد 8.0، 2GB RAM، 720p.
