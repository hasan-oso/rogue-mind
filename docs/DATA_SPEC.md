=== FILE: docs/DATA_SPEC.md ===
# مواصفة البيانات — كل ملفات data/*.json

قواعد عامة: UTF-8، JSON صالح، بلا تعليقات. كل نص مرئي كائن `{ar,tr,en}` بثلاث مفاتيح غير فارغة. كل `id` حروف لاتينية صغيرة وأرقام و`_` وفريد عبر الملف (ومعرّفات القدرات والميزات فريدة عبر الملفين). المدقّق (G2 في البرومت) يفشل البناء عند أي خرق. الحدود الحرفية تُحسب بـ `String.length` في Dart (وحدات UTF-16).

## 0. الصيغ المشتركة
~~~
Text3   = { "ar": string, "tr": string, "en": string }
Target  = "global" | { "tag": Tag } | { "region": RegionId }
Effect  = { "target": Target, "var": Var, "op": "add"|"mul"|"set", "value": number, "durationDays"?: int ≥ 1 }
Cond    = { "var": Var, "op": ">="|"<=", "value": number }
Var(global)  = loss_of_control|public_trust|oversight_global|ai_capability|ai_stealth|attention|containment_progress|autonomy_progress|countermeasure_progress|points
Var(region)  = ai_presence|oversight|trust
Tag = compute_hub|research_cluster|industrial_belt|emerging_market|island_network|remote_area|financial_center|dense_megacity|energy_rich|low_connectivity
~~~
قواعد التحقق: target "global" ⇒ var عام؛ target tag/region ⇒ var منطقة. set على points مسموح. mul value > 0. durationDays غير مسموح مع set.

## 1. data/scenarios.json (ثابت — المرجع هو الملف الموجود)
~~~
{ "schemaVersion": 1,
  "glossary": [ { "id": string, "ar","tr","en" } ],   // 16 مصطلحاً
  "scenarios": [ Scenario ] }                           // 6، order 1..6 متصاعد
Scenario = {
  id, order:int, role:"rescuer"|"rogue_ai", free:bool, unlockCostFiles:int, difficultyTier:1..6,
  name:Text3(≤24), tagline:Text3(≤60), briefing:Text3(≤280),
  durationDays:int, estimatedMinutes:int, adHooksStartDay:int(≥30),
  startConditions: { startRegions:[{tag:Tag,count:int,ai_presence:number}], startPoints:int, visibilityPct:0..100,
                     globalStart:{ [Var global]: number } },
  winCondition:  {type:"containment_target",value,byDay} | {type:"autonomy_target",value},
  loseCondition: {type:"loss_of_control_max",value} | {type:"countermeasure_complete",value},
  opponent: rescuer⇒{ai_growth_rate,ai_spread_rate,ai_stealth_base,ai_adaptation} | rogue_ai⇒{human_response_rate,detection_sensitivity,regulation_speed,public_alarm_decay}  (0.5..3.0),
  categoryCostMultipliers: { [فئات الدور الخمس]: number },
  adaptiveDifficulty: { perOwnedFeaturePct:number, capPct:number },
  modifiers:  [ { id, name:Text3, description:Text3, effects:[Effect] } ],
  milestones: [ { id, when:Cond, text:Text3(≤90), effects:[Effect] } ],
  events:     [ Event ],
  endings:    { win,narrowWin,lose,narrowLose : Text3(≤200) },
  tutorialSteps: [ { id, when: {day:int} | Cond, text:Text3 } ],
  designNotes: string }
Event = { id, kind:"news"|"crisis"|"opportunity"|"decision",
  trigger: {type:"scripted",day:int} | {type:"random",weight:number,minDay:int,maxDay:int,conditions:[Cond],cooldownDays:int,once:bool},
  text:Text3(≤110), effects:[Effect],
  choices?: [ { label:Text3(≤40), costPoints:int, effects:[Effect] } ],   // 2..3
  adHook?: "research_boost"|"delay_opponent"|"intel_report"|"event_reroll"|"quick_response",
  adHookOffer?: Text3(≤40) }   // مطلوب إن وُجد adHook؛ ويوم الحدث ≥ adHooksStartDay
~~~
دلالات التنفيذ: راجع GAME_DESIGN §9 وD03/D04. المدقّق يتحقق من كل ما سبق ومن أن الملف لم يتغيّر (hash مسجَّل في CLAUDE.md).

## 2. data/balance.json
كائن مسطح `{ "schemaVersion":1, "constants": { name: number|array } }`. المفاتيح الإلزامية هي القائمة في GAME_DESIGN §17 حرفياً. المحرك يرفض التشغيل إن نقص مفتاح (لا قيم افتراضية في الكود).

## 3. data/regions.json
~~~
{ "schemaVersion":1, "hexLayout":"odd-q", "continents":[ { "id", "name":Text3, "color":"#RRGGBB" } ],
  "regions":[ Region ], "links":[ { "a":RegionId, "b":RegionId, "w": 0.3..1.0 } ] }
Region = { "id", "name":Text3(≤16), "continent":ContinentId, "tags":[Tag] (1..2),
           "compute":0..100, "connectivity":0..100, "pop":1..10, "col":int, "row":int }
~~~
- التجاور يُشتق من (col,row) بقواعد odd-q: عمود زوجي ⇒ الجيران (c±1,r−1),(c±1,r),(c,r±1)؛ عمود فردي ⇒ (c±1,r),(c±1,r+1),(c,r±1). وزن رابط التجاور = 1.0. `links` روابط إضافية غير متجاورة، غير موجّهة، لا تكرار.
- الوزن السكاني `w_i = pop_i / Σpop`. التحقق: 36..48 منطقة، كل Tag في ≥ 3 مناطق، كل منطقة لها ≥ رابط واحد (تجاور أو link)، الرسم البياني متصل، ألوان القارات فريدة، لا منطقتين بنفس (col,row).

## 4. data/abilities_rescuer.json و data/abilities_rogue.json
~~~
{ "schemaVersion":1, "role":"rescuer"|"rogue_ai",
  "abilities":[ { "id", "category":Category(role), "tier":1..3, "name":Text3(≤24), "description":Text3(≤80),
                  "baseCost":int, "requires":[AbilityId], "conflicts":[AbilityId],
                  "effects":[Effect], "rates":{ RateKey: number } } ] }
RateKey(rescuer) = containment_progress | reveal | points_pct | loc_reduce_pct | spread_cut_pct | trust_regen | oversight_regen
RateKey(rogue)   = autonomy | capability_pct | stealth_pct | points_pct | cm_reduce_pct | growth_pct | attention_decay_pct
~~~
- الدلالة: `containment_progress`/`autonomy` تُجمع في R_cont/R_aut (قيمة/يوم). `*_pct` تُجمع كنسب مئوية وتُطبَّق كمضاعف (1+Σ/100) على المعدل المسمى: points_pct على دخل النقاط، loc_reduce_pct يخفض locBase، spread_cut_pct يخفض spreadBase، cm_reduce_pct يخفض cmBase، growth_pct يرفع growthBase، capability_pct على capBaseR، stealth_pct على stealthRegen، attention_decay_pct على alarmDecayBase. `reveal` تُجمع في R_reveal وتكشف أيضاً `ceil(value)` منطقة ضبابية فور الشراء. `trust_regen`/`oversight_regen` تُضاف يومياً إلى public_trust/oversight_global.
- التحقق: 26..30 قدرة، كل فئة 5..6، كل tier موجود في كل فئة، requires تشير إلى قدرات أدنى tier من الفئة نفسها أو أي فئة، لا دورات، conflicts متبادلة (إن أ تعارض ب فب تعارض أ)، baseCost متصاعد مع tier (tier1 8..14، tier2 16..26، tier3 28..40)، مجموع كل RateKey عبر الدور ≤ الحد في balance.json (`rateCaps`).

## 5. data/lab_features.json
~~~
{ "schemaVersion":1, "branches":[ { "id", "name":Text3, "description":Text3 } ],   // 4
  "features":[ { "id", "branch":BranchId, "tier":1..3, "name":Text3(≤24), "description":Text3(≤80),
                 "costResearch":int, "requires":[FeatureId], "powerPct":number,
                 "effect": { "kind":Kind, "value":number, "var"?:Var, "role"?:"rescuer"|"rogue_ai" } } ] }
Kind = start_points_add | points_pct | bubble_chance_pct | bubble_value_add | visibility_pct_add | ability_cost_pct
     | opponent_speed_pct | start_var_add | reveal_on_start | event_warning_days | second_chance_strength
     | advisor_duration_sec | reward_files_add | reward_research_add | progress_rate_pct | stealth_floor | trust_floor
~~~
- `powerPct` = التقدير المعتمد لقوة الميزة (نسبة تسهيل)؛ التحقق: Σ powerPct لكل دور (الميزات العامة تُحسب للدورين) ≤ 25.0، 20..24 ميزة، costResearch تصاعدي داخل الفرع، requires داخل الفرع نفسه بطبقة أدنى، `role` يقيّد الميزة بدور وإلا فهي للدورين، `start_var_add` يتطلب var عاماً، كل قيمة سالبة فقط لـ ability_cost_pct وopponent_speed_pct.

## 6. data/economy.json
~~~
{ "schemaVersion":1,
  "currencies": { "files": {"max":999}, "research": {"max":9999} },
  "matchRewards": { "win":{"files":2,"research":3}, "lose":{"files":1,"research":1},
                    "quitBeforeDay":60, "quit":{"files":0,"research":0},
                    "difficultyBonus": { "normal":{"files":0,"research":0}, "hard":{"files":1,"research":1}, "expert":{"files":2,"research":2} },
                    "doubleWithAd":true },
  "scenarioUnlock": { "s2_open_weights":8, "s3_brownout":12, "s4_silent_partner":16, "s5_broken_trust":20, "s6_the_leap":24 },
  "labUnlock": { "adsRequiredDefault":2, "adsRequiredIfLastMatchDoubled":1, "lastMatchDoubledConsumedOnUse":true,
                 "perFeatureProgressMax":2, "perFeatureProgressExpiryHours":24, "requireFullResearchBeforeAds":true,
                 "pendingDiscountCap":1, "refundOnPurchaseFail":false },
  "dailyChallenge": { "reward":{"files":1,"research":2}, "streakBonusEvery":7, "streakBonus":{"files":0,"research":2}, "doubleWithAd":true,
                      "scenarioByDayParity": {"even":"s1_first_signal","odd":"s2_open_weights"} },
  "difficultyUnlock": { "hard":"win_normal", "expert":"win_hard" } }
~~~
التحقق: scenarioUnlock يطابق unlockCostFiles في scenarios.json حرفياً (ومجموعه 80)؛ كل سعر > مكافأة الفوز المضاعفة (4)؛ أصغر سعر ميزة في المختبر > 6.

## 7. data/ads_config.json
~~~
{ "schemaVersion":1,
  "mode": { "default":"test", "allowed":["off","test","live"], "liveRequires":{"ADS_MODE":"live","ALLOW_LIVE":"YES"} },
  "testIds": { "appId":"ca-app-pub-3940256099942544~3347511713", "rewarded":string, "interstitial":string, "rewardedInterstitial":string },
  "livePublisherId": "<PUBLISHER_ID>",   // للفحص فقط (نمط المنع)، لا وحدات حية في الملف
  "caps": { "rewardedPerMatch":8, "rewardedPerDay":16, "globalCooldownSec":45, "oneAtATime":true, "fullscreenGapSec":240 },
  "rewarded": { HookId: { "enabled":bool, "label":UiKey, "minDay":int|null, "cooldownSec":int, "oncePerMatch":bool,
                          "effect": { "kind":string, "value":number, "durationSec"?:int }, "condition"?:string } },
  "endOfMatch": { "doubleReward": {...}, "secondChance": {...} },
  "interstitial": { "placement":"after_result_only", "minGapSec":240, "alternate":["standard","rewarded_interstitial"],
                    "rewardedInterstitialDeclineFallbackAfter":2, "neverOn":["app_open","in_match","back_button","exit"] },
  "consent": { "umpBeforeFirstAd":true, "privacyOptionsButton":true } }
~~~
التحقق: لا سلسلة تطابق `ca-app-pub-\d{16}/\d{10}` في أي ملف بيانات؛ كل hook في scenarios له تعريف هنا؛ rewardedPerMatch ≤ 8 وrewardedPerDay ≤ 16 وglobalCooldownSec ≥ 45؛ كل effect.value ≤ 15% من المورد (موثّق في BALANCE_PLAN).

## 8. data/ui_strings.json
~~~
{ "schemaVersion":1, "keys": { Key: Text3 } }
~~~
المفاتيح بصيغة `screen.element` (مثل `home.play`). الأزرار (المفاتيح المنتهية بـ `.btn` أو المبدوءة بـ `btn.`) ≤ 20 حرفاً، العناوين ≤ 32، الأوصاف ≤ 120. يُولَّد منها ملفات ARB (app_ar.arb, app_tr.arb, app_en.arb) بسكربت في G3؛ المدقّق يفشل إن وُجد مفتاح يُستعمل في الكود ولم يُعرَّف.

## 9. ملفات الحفظ (مرجع سريع؛ التفصيل في TECH_PLAN)
- `progress.json` (schemaVersion, currencies, unlockedScenarios, difficultyWins{scenario:[normal,hard,expert]}, ownedFeatures, labAdProgress{featureId:{count,expiresAt}}, lastMatchDoubled, daily{lastDate,streak,bestByDate}, adCounters{date,count}, settings).
- `match_autosave.json` (schemaVersion, scenarioId, difficulty, seed, day, state كامل، activeEffects، firedEvents، cooldowns، bubbles، adsUsedThisMatch).

## 10. أمثلة قصيرة
~~~
// منطقة
{ "id":"veldra", "name":{"ar":"فيلدرا","tr":"Veldra","en":"Veldra"}, "continent":"africa", "tags":["compute_hub"], "compute":92, "connectivity":88, "pop":5, "col":0, "row":0 }
// قدرة
{ "id":"r_research_1", "category":"research", "tier":1, "name":{...}, "description":{...}, "baseCost":10, "requires":[], "conflicts":[],
  "effects":[ {"target":"global","var":"ai_stealth","op":"add","value":-3} ], "rates":{ "containment_progress":0.25, "reveal":2 } }
// ميزة مختبر
{ "id":"lab_insight_1", "branch":"insight", "tier":1, "name":{...}, "description":{...}, "costResearch":8, "requires":[], "powerPct":1.5,
  "effect":{ "kind":"visibility_pct_add", "value":10, "role":"rescuer" } }
~~~
=== END FILE ===