"""G11c: writes data/lab_slots.json - the mandatory lab step of the start sequence (docs/G11_SPEC.md 5.2):
5 slots x 3 options, costs in research 6/10/14. Effects use the kinds of LabEffects (role-specific where the spec says so).
Kinds the engine does not consume yet are listed in `pendingKinds` (authority: G11d, intel report: G11e).
Usage: python -I tool/build_lab_slots.py"""
import json, sys

sys.stdout.reconfigure(encoding='utf-8')

def t(ar, tr, en): return {'ar': ar, 'tr': tr, 'en': en}
def e(kind, value, role=None, var=None):
    d = {'kind': kind, 'value': value}
    if role: d['role'] = role
    if var: d['var'] = var
    return d

slots = [
    ('launch', 'globe', t('الانطلاقة', 'Başlangıç', 'Launch'), [
        ('lab_l1', t('نقاط ابتدائية', 'Başlangıç puanı', 'Starting points'), t('تبدأ بثماني نقاط إضافية.', 'Sekiz fazladan puanla başlarsın.', 'Start with eight extra points.'), [e('start_points_add', 8)]),
        ('lab_l2', t('بداية مكشوفة', 'Açık başlangıç', 'Open start'),
         t('المنقذ يكشف ثلاثة بلدان إضافية؛ الذكاء يبدأ بحضور أقوى بأربع نقاط.', 'Kurtarıcı üç ek ülke görür; yapay zekâ dört puan daha güçlü başlar.', 'The rescuer sees three more countries; the AI starts four points stronger.'),
         [e('reveal_on_start', 3, 'rescuer'), e('start_presence_add', 4, 'rogue_ai')]),
        ('lab_l3', t('أول قدرة مجاناً', 'İlk yetenek bedava', 'First ability free'), t('أرخص قدرة متاحة تُمنح لك في اليوم الأول.', 'Mevcut en ucuz yetenek ilk gün sana verilir.', 'The cheapest available ability is yours on day one.'), [e('first_ability_free', 1)]),
    ]),
    ('economy', 'points', t('الاقتصاد', 'Ekonomi', 'Economy'), [
        ('lab_e1', t('فقاعات أكثر', 'Daha çok baloncuk', 'More bubbles'), t('احتمال ظهور الفقاعات أعلى بنسبة 20%.', 'Baloncuk çıkma olasılığı %20 artar.', 'Bubbles appear 20% more often.'), [e('bubble_chance_pct', 20)]),
        ('lab_e2', t('قدرات أرخص', 'Daha ucuz yetenekler', 'Cheaper abilities'), t('كل القدرات أرخص بنسبة 5%.', 'Tüm yetenekler %5 daha ucuz.', 'Every ability costs 5% less.'), [e('ability_cost_pct', -5)]),
        ('lab_e3', t('دخل أعلى', 'Daha çok gelir', 'Higher income'), t('دخل النقاط اليومي أعلى بنسبة 6%.', 'Günlük puan geliri %6 artar.', 'Daily points income is 6% higher.'), [e('points_pct', 6)]),
    ]),
    ('shield', 'tab_resist', t('الحماية', 'Koruma', 'Protection'), [
        ('lab_s1', t('بداية آمنة', 'Güvenli başlangıç', 'Safe start'),
         t('الذكاء يبدأ بتخفٍّ أعلى بثماني نقاط؛ المنقذ بسلطة أعلى بعشر.', 'Yapay zekâ sekiz puan daha gizli, kurtarıcı on puan daha yetkili başlar.', 'The AI starts eight points stealthier; the rescuer ten points more authoritative.'),
         [e('start_var_add', 8, 'rogue_ai', 'ai_stealth'), e('authority_start_add', 10, 'rescuer')]),
        ('lab_s2', t('أرضية الحماية', 'Koruma tabanı', 'Safety floor'),
         t('التخفي لا ينزل دون 20 للذكاء؛ السلطة لا تنزل دون 15 للمنقذ.', 'Gizlilik yapay zekâda 20’nin, otorite kurtarıcıda 15’in altına inmez.', 'Stealth never drops below 20 for the AI; authority never below 15 for the rescuer.'),
         [e('stealth_floor', 20, 'rogue_ai'), e('authority_floor', 15, 'rescuer')]),
        ('lab_s3', t('فرصة ثانية أقوى', 'Güçlü ikinci şans', 'Stronger second chance'), t('الفرصة الثانية تعيد لك عشر نقاط إضافية.', 'İkinci şans sana on puan daha fazla verir.', 'The second chance gives ten more.'), [e('second_chance_strength', 10)]),
    ]),
    ('tempo', 'fast_forward', t('الإيقاع', 'Tempo', 'Tempo'), [
        ('lab_t1', t('خصم أبطأ', 'Yavaş rakip', 'Slower opponent'), t('الخصم أبطأ بنسبة 3%.', 'Rakip %3 daha yavaş.', 'The opponent is 3% slower.'), [e('opponent_speed_pct', -3)]),
        ('lab_t2', t('تقدم أسرع', 'Hızlı ilerleme', 'Faster progress'), t('تقدم هدفك أسرع بنسبة 4%.', 'Hedefine ilerleme %4 hızlanır.', 'Progress to your goal is 4% faster.'), [e('progress_rate_pct', 4)]),
        ('lab_t3', t('تبريد أقصر', 'Kısa bekleme', 'Shorter cooldowns'), t('أوقات انتظار الأفعال أقصر بنسبة 10%.', 'Eylem bekleme süreleri %10 kısalır.', 'Action cooldowns are 10% shorter.'), [e('action_cooldown_pct', -10)]),
    ]),
    ('intel', 'intel', t('الاستخبارات', 'İstihbarat', 'Intelligence'), [
        ('lab_i1', t('إنذار مبكر', 'Erken uyarı', 'Early warning'), t('تعرف الأحداث الكبرى قبل وقوعها بثلاثة أيام.', 'Büyük olayları üç gün önceden öğrenirsin.', 'You hear of big events three days ahead.'), [e('event_warning_days', 3)]),
        ('lab_i2', t('رؤية أوسع', 'Geniş görüş', 'Wider view'), t('كشف مبدئي أوسع بنسبة 10%.', 'Başlangıç görüşü %10 genişler.', 'The first reveal is 10% wider.'), [e('visibility_pct_add', 10)]),
        ('lab_i3', t('تقرير مجاني', 'Bedava rapor', 'Free report'), t('تقرير استخباراتي واحد مجاني في المباراة.', 'Maç başına bir bedava istihbarat raporu.', 'One free intelligence report per match.'), [e('free_intel_report', 1)]),
    ]),
]
out = {
    'schemaVersion': 1,
    'note': 'The mandatory lab step (docs/G11_SPEC.md 5.2): one option per slot is chosen for each match. Costs in research per option index. Effects use the kinds of LabEffects; pendingKinds are stored but consumed by later stages.',
    'costsResearch': [6, 10, 14],
    'pendingKinds': ['authority_start_add', 'authority_floor', 'free_intel_report'],
    'slots': [{'id': sid, 'icon': icon, 'name': name,
               'options': [{'id': oid, 'index': i, 'name': on, 'description': od, 'effects': ef} for i, (oid, on, od, ef) in enumerate(opts)]}
              for (sid, icon, name, opts) in slots],
}
open('data/lab_slots.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(out, ensure_ascii=False, indent=2) + '\n')
print(sum(len(s['options']) for s in out['slots']), 'options')
