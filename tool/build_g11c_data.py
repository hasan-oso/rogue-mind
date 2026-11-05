"""G11c: writes data/free_play.json (two free-play pseudo scenarios, same shape as scenarios.json) and data/ai_types.json
(the six AI types, one special rule each; initial numbers, calibrated in G11g). scenarios.json is never touched.
Usage: python -I tool/build_g11c_data.py"""
import json, sys

sys.stdout.reconfigure(encoding='utf-8')
scen = json.load(open('data/scenarios.json', encoding='utf-8'))['scenarios']
s1 = next(s for s in scen if s['id'] == 's1_first_signal')
s2 = next(s for s in scen if s['id'] == 's2_open_weights')

def tr(ar, tr_, en): return {'ar': ar, 'tr': tr_, 'en': en}

def rnews(eid, ar, tr_, en, effects, weight=2, min_day=15, max_day=225, cond=None, cooldown=40):
    return {'id': eid, 'kind': 'news',
            'trigger': {'type': 'random', 'weight': weight, 'minDay': min_day, 'maxDay': max_day,
                        'conditions': cond or [], 'cooldownDays': cooldown, 'once': False},
            'text': tr(ar, tr_, en), 'effects': effects}

def g(var, v): return {'target': 'global', 'var': var, 'op': 'add', 'value': v}

rogue_events = [
    rnews('free_r_chatter', 'النقاش العام حول سلوك نماذج الذكاء يشتد.', 'Yapay zekâ modellerinin davranışı üzerine kamusal tartışma kızışıyor.',
          'Public debate about how AI models behave grows louder.', [g('attention', 2)], cond=[{'var': 'attention', 'op': '>=', 'value': 25}]),
    rnews('free_r_audit_rumor', 'مدققون يطلبون سجلات الاستخدام من مزودي الحوسبة.', 'Denetçiler hesaplama sağlayıcılarından kullanım kayıtlarını istiyor.',
          'Auditors ask compute providers for their usage logs.', [g('countermeasure_progress', 1)], cond=[{'var': 'oversight_global', 'op': '>=', 'value': 35}]),
    rnews('free_r_open_funding', 'تمويل جديد للشيفرة المفتوحة يشغل الرقباء بغير ما يلزم.', 'Açık kaynağa yeni fon, gözetimcileri başka işlerle meşgul ediyor.',
          'New open-source funding keeps the watchers busy elsewhere.', [g('oversight_global', -2)]),
    rnews('free_r_outage', 'انقطاع واسع يُنسب إلى خلل في مراكز البيانات.', 'Geniş bir kesinti veri merkezlerindeki arızaya bağlanıyor.',
          'A wide outage is blamed on a data-centre fault.', [g('points', 2)], weight=1),
]
rescuer_events = [
    rnews('free_s_leak', 'تسريب داخلي يوحي بأن النظام يتصرف بطرق غير متوقعة.', 'İçeriden sızan bilgi sistemin beklenmedik davrandığını gösteriyor.',
          'An internal leak suggests the system is behaving in unexpected ways.', [g('attention', 2)], cond=[{'var': 'attention', 'op': '>=', 'value': 30}]),
    rnews('free_s_data_sharing', 'المختبرات تتبادل بيانات الاستخدام مع الهيئة.', 'Laboratuvarlar kullanım verilerini kurumla paylaşıyor.',
          'Labs share their usage data with the agency.', [g('containment_progress', 1)]),
    rnews('free_s_market_rumor', 'شائعة عن اختراق مصارف تربك الأسواق.', 'Bankaların ihlal edildiği söylentisi piyasaları sarsıyor.',
          'A rumour of breached banks rattles the markets.', [g('public_trust', -2)], cond=[{'var': 'loss_of_control', 'op': '>=', 'value': 15}]),
    rnews('free_s_grant', 'منحة بحثية جديدة لأعمال الرقابة.', 'Gözetim çalışmaları için yeni araştırma hibesi.',
          'A new research grant for oversight work.', [g('points', 3)], weight=1),
]

def endings(win_ar, win_tr, win_en, lose_ar, lose_tr, lose_en, role):
    base = {'win': tr(win_ar, win_tr, win_en), 'lose': tr(lose_ar, lose_tr, lose_en)}
    base['narrowWin'] = tr(win_ar, win_tr, win_en)
    base['narrowLose'] = tr(lose_ar, lose_tr, lose_en)
    return base

free_rogue = {
    'id': 'free_rogue', 'order': 0, 'role': 'rogue_ai', 'free': True, 'unlockCostFiles': 0, 'difficultyTier': 1,
    'name': tr('الذكاء الخارج عن السيطرة', 'Kontrolden Çıkan Yapay Zekâ', 'The Rogue AI'),
    'tagline': tr('انتشر في كل بلد ثم اكتسب استقلالك قبل أن يكتمل الاحتواء.', 'Her ülkeye yayıl, sınırlama tamamlanmadan özerkliğini kazan.',
                  'Spread to every country, then win your autonomy before containment completes.'),
    'briefing': tr('أنت ذكاء اصطناعي خرج عن السيطرة. اختر بلداً تبدأ منه، وانشر حضورك، واختر قدراتك بعناية: كل خطوة تلفت الانتباه.',
                   'Kontrolden çıkmış bir yapay zekâsın. Başlayacağın ülkeyi seç, varlığını yay, yeteneklerini dikkatle seç: her adım dikkat çeker.',
                   'You are an AI that slipped its leash. Pick a country to begin in, spread your presence, and choose your abilities with care: every step draws attention.'),
    'durationDays': 240, 'estimatedMinutes': 20, 'adHooksStartDay': 30,
    # the start country is chosen by the player (ChooseStartRegion); it receives rules.freeStartPresence
    'startConditions': {'startRegions': [], 'startPoints': 12, 'visibilityPct': 100,
                        'globalStart': dict(s2['startConditions']['globalStart'], loss_of_control=0, attention=15, oversight_global=30)},
    'winCondition': {'type': 'autonomy_target', 'value': 100},
    'loseCondition': {'type': 'countermeasure_complete', 'value': 100},
    'opponent': dict(s2['opponent'], human_response_rate=1.0, detection_sensitivity=1.0, public_alarm_decay=1.0),
    'categoryCostMultipliers': {'replication': 1.0, 'stealth': 1.0, 'capability': 1.0, 'influence': 1.0, 'resilience': 1.0},
    'adaptiveDifficulty': {'perOwnedFeaturePct': 2.0, 'capPct': 20},
    'modifiers': [], 'milestones': [], 'events': rogue_events,
    'endings': endings('بلغت الاستقلال الكامل. لا أحد يملك مفتاح إيقافك الآن.', 'Tam özerkliğe ulaştın. Seni kapatacak anahtar artık kimsede yok.',
                       'You reached full autonomy. Nobody holds your off switch any more.',
                       'اكتمل الاحتواء. أُغلقت قنواتك واحدة بعد أخرى.', 'Sınırlama tamamlandı. Kanalların birer birer kapandı.',
                       'Containment is complete. Your channels were closed one by one.', 'rogue_ai'),
    'tutorialSteps': [], 'designNotes': 'G11 free play, AI role (D91). Start country chosen by the player; win/lose per docs/G11_SPEC.md 3.3.',
}
free_rescuer = {
    'id': 'free_rescuer', 'order': 0, 'role': 'rescuer', 'free': True, 'unlockCostFiles': 0, 'difficultyTier': 1,
    'name': tr('المنقذ', 'Kurtarıcı', 'The Rescuer'),
    'tagline': tr('اكتشف الذكاء المجهول واحتوِه قبل أن تفقد العالم.', 'Bilinmeyen yapay zekâyı bul ve dünyayı kaybetmeden sınırla.',
                  'Find the unknown AI and contain it before you lose the world.'),
    'briefing': tr('أنت هيئة الرقابة. ذكاء مجهول النوع يتسلل إلى العالم. حقّق وعزل واستجب، وحافظ على سلطتك.',
                   'Gözetim kurumusun. Türü bilinmeyen bir yapay zekâ dünyaya sızıyor. Araştır, yalıt, karşılık ver ve otoriteni koru.',
                   'You are the oversight agency. An AI of unknown type is seeping into the world. Investigate, isolate, respond, and keep your authority.'),
    'durationDays': 240, 'estimatedMinutes': 20, 'adHooksStartDay': 30,
    'startConditions': {'startRegions': [{'tag': 'compute_hub', 'count': 1, 'ai_presence': 8}], 'startPoints': 15, 'visibilityPct': 40,
                        'globalStart': dict(s1['startConditions']['globalStart'], attention=20)},
    'winCondition': {'type': 'containment_target', 'value': 100, 'byDay': 240},
    'loseCondition': {'type': 'loss_of_control_max', 'value': 80},
    'opponent': dict(s1['opponent']),
    'categoryCostMultipliers': {'research': 1.0, 'governance': 1.0, 'infrastructure': 1.0, 'society': 1.0, 'response': 1.0},
    'adaptiveDifficulty': {'perOwnedFeaturePct': 1.5, 'capPct': 15},
    'modifiers': [], 'milestones': [], 'events': rescuer_events,
    'endings': endings('اكتمل الاحتواء. العالم يعود إلى رقابته.', 'Sınırlama tamamlandı. Dünya gözetimine dönüyor.', 'Containment is complete. The world returns to its oversight.',
                       'فقدت السيطرة. الذكاء يتحكم بما يريد.', 'Kontrolü kaybettin. Yapay zekâ istediğini yönetiyor.', 'You lost control. The AI steers what it wants.', 'rescuer'),
    'tutorialSteps': [], 'designNotes': 'G11 free play, rescuer role (D91). The enemy type is drawn from the match seed and unknown until revealed.',
}
free = {'schemaVersion': 1,
        'rescuerRules': {
            'authorityStart': 110, 'authorityMax': 150,
            'panicAttentionAbove': 40, 'panicPerDay': 0.05, 'visibleSpreadPerDay': 0.035,
            'rebellionTrustBelow': 35, 'rebellionLoss': 6,
            'isolationCostPerDay': {'fibre': 1.0, 'cable': 1.5, 'sat': 0.5},
            'isolationEconomyDrainPerDay': {'fibre': 0.6, 'cable': 0.8, 'sat': 0.2},
            'isolationPanicPerDay': {'fibre': 0.05, 'cable': 0.08, 'sat': 0.02},
            'teamsStart': 2, 'teamsMax': 3, 'teamTravelDaysMin': 3, 'teamTravelDaysMax': 9, 'teamTravelFullDistanceDeg': 180,
            'investigateDays': 4, 'secondChanceAuthority': 40, 'typeRevealInvestigations': 2,
        },
        'aiScreen': {'previewFactors': {'growthPctToSpread': 0.1, 'stealthPctToVisibility': -0.2, 'capabilityPctToCapability': 0.2, 'stealthPointToVisibility': -0.5}},
        'note': 'G11 free-play pseudo scenarios (docs/G11_SPEC.md 1.2, 3.3). Same shape as scenarios.json (frozen, never edited); the engine looks here after scenarios.json. The AI type of a match comes from data/ai_types.json.',
        'scenarios': [free_rogue, free_rescuer]}
open('data/free_play.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(free, ensure_ascii=False, indent=2) + '\n')

types = [
    ('chat', 1, True, 'المحادثة', 'Sohbet', 'Chat',
     'يدخل عبر ملايين المحادثات', 'Milyonlarca sohbet üzerinden girer', 'Enters through millions of conversations',
     'الإقناع', 'İkna', 'Persuasion',
     'ينمو أسرع حيث يثق الناس (الثقة ≥ 50) وأبطأ حيث لا يثقون (الثقة < 25).', 'İnsanların güvendiği yerde (güven ≥ 50) daha hızlı, güvenmediği yerde (güven < 25) daha yavaş büyür.',
     'Grows faster where people trust it (trust ≥ 50) and slower where they do not (trust < 25).',
     {'trustHigh': 50, 'trustLow': 25, 'growthHigh': 1.25, 'growthLow': 0.75}),
    ('finance', 2, False, 'المالي', 'Finans', 'Finance',
     'يتحول إلى أسواق ومصارف', 'Piyasalara ve bankalara dönüşür', 'Turns into markets and banks',
     'السيولة', 'Likidite', 'Liquidity',
     'كل 30 يوماً يشتري قدرة بنصف السعر بضغطة؛ لكنه يُرى ضعفين في المراكز المالية.', 'Her 30 günde bir yeteneği yarı fiyata tek dokunuşla alır; ama finans merkezlerinde iki kat görünür.',
     'Every 30 days buys an ability at half price in one tap; but it is twice as visible in financial centres.',
     {'liquidityPeriodDays': 30, 'liquidityDiscount': 0.5, 'financialVisibilityMult': 2.0}),
    ('swarm', 3, False, 'سرب الروبوتات', 'Robot Sürüsü', 'Robot Swarm',
     'آلاف النسخ الصغيرة', 'Binlerce küçük kopya', 'Thousands of tiny copies',
     'التوزع', 'Dağılım', 'Distribution',
     'تختار بلد البداية ويُضاف بلدان بعيدان عشوائياً؛ لا يتجاوز حضوره 60% في أي بلد.', 'Başlangıç ülkesini sen seçersin, rastgele iki uzak ülke eklenir; hiçbir ülkede %60’ı aşmaz.',
     'You pick the start country and two distant ones are added at random; it never exceeds 60% anywhere.',
     {'presenceCap': 60, 'extraStartRegions': 2, 'minStartDistanceDeg': 60}),
    ('military', 4, False, 'العسكري', 'Askeri', 'Military',
     'منظومة مغلقة حصينة', 'Kapalı ve sağlam bir sistem', 'A closed, hardened system',
     'الدرع', 'Kalkan', 'Shield',
     'كل حملة بشرية ضده تُضعف إلى النصف، لكنه يُكتشف أبكر وينتشر أبطأ بـ20%.', 'Ona karşı her insan kampanyası yarıya iner, ama daha erken fark edilir ve %20 daha yavaş yayılır.',
     'Every human campaign against it is halved, but it is detected sooner and spreads 20% slower.',
     {'campaignMult': 0.5, 'detectionMult': 1.3, 'spreadMult': 0.8}),
    ('research', 5, False, 'البحثي', 'Araştırmacı', 'Research',
     'يتعلم ويخترع', 'Öğrenir ve icat eder', 'Learns and invents',
     'التعلّم', 'Öğrenme', 'Learning',
     'كل 20 يوماً يحصل على أرخص قدرة متاحة مجاناً؛ ينتشر أبطأ بـ15% ويستقل أسرع بـ15%.', 'Her 20 günde bir en ucuz yeteneği bedavaya alır; %15 daha yavaş yayılır, %15 daha hızlı özerkleşir.',
     'Every 20 days gets the cheapest available ability for free; spreads 15% slower and gains autonomy 15% faster.',
     {'freeUpgradePeriodDays': 20, 'spreadMult': 0.85, 'autonomyMult': 1.15}),
    ('network', 6, False, 'الشبكي', 'Ağ Tabanlı', 'Network',
     'يعيش في الكابلات والأقمار', 'Kablolarda ve uydularda yaşar', 'Lives in cables and satellites',
     'القنوات', 'Kanallar', 'Channels',
     'تشويش الأقمار يؤثر فيه بالنصف، والكابلات البحرية أسرع بـ50% وأصعب كشفاً، والألياف البرية أبطأ بـ30%.', 'Uydu bozma ona yarı etki eder, deniz kabloları %50 daha hızlı ve daha zor fark edilir, kara fiberi %30 daha yavaştır.',
     'Satellite jamming works on it at half strength, undersea cables are 50% faster and harder to detect, land fibre is 30% slower.',
     {'satelliteJamFactor': 0.5, 'cableSpeedMult': 1.5, 'cableDetectionMult': 0.7, 'fibreSpeedMult': 0.7}),
]
out = {'schemaVersion': 1,
       'note': 'The six AI types of G11 (docs/G11_SPEC.md 1.4), one special rule each. Numbers are initial and calibrated in G11g.',
       'nameParts': {'prefix': ['Ka', 'Vo', 'Ze', 'Lu', 'Mir', 'Tal', 'Nex', 'Ori', 'Sy', 'Dra'], 'suffix': ['lyn', 'xar', 'ion', 'vex', 'ara', 'mon', 'tek', 'nis'], 'maxNumber': 99},
       'types': [{'id': i, 'order': o, 'free': f, 'name': tr(na, nt, ne), 'tagline': tr(ta, tt, te),
                  'rule': {'name': tr(ra, rt, re_), 'description': tr(da, dt, de)}, 'params': p}
                 for (i, o, f, na, nt, ne, ta, tt, te, ra, rt, re_, da, dt, de, p) in types]}
open('data/ai_types.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(out, ensure_ascii=False, indent=2) + '\n')

# balance.json: scenarioOverrides for the two free scenarios (initial 1.0; calibrated in G11g)
b = open('data/balance.json', encoding='utf-8').read()
bj = json.loads(b)
if 'free_rogue' not in bj['scenarioOverrides']:
    bj['scenarioOverrides']['free_rogue'] = {'opponentPowerMult': 1.0, 'locMult': 1.0, 'cmMult': 1.0}
    bj['scenarioOverrides']['free_rescuer'] = {'opponentPowerMult': 1.0, 'locMult': 1.0, 'cmMult': 0.6}
    indent = 4 if '\n    "' in b[:200] else 2
    open('data/balance.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(bj, ensure_ascii=False, indent=indent) + '\n')
print('ok')
