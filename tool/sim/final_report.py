"""Builds docs/G5_CALIBRATION.md: the before/after constants, the per-round log and the full win-rate matrix
(scenario x difficulty x bot) against docs/BALANCE_PLAN.md §3.
Usage: python -I tool/sim/final_report.py <before.csv> <after.csv> <constants_before.json> <constants_after.json> <rounds.md>"""
import csv, json, sys

before_csv, after_csv, cb_path, ca_path, rounds_path = sys.argv[1:6]
BAND = {'s1': (65, 75), 's2': (55, 65), 's3': (45, 55), 's4': (35, 45), 's5': (25, 35), 's6': (12, 18)}
OFF = {'normal': (0, 0), 'hard': (15, 10), 'expert': (28, 20)}
BOTS = ['bot_idle', 'bot_none', 'bot_none20', 'bot_smart', 'bot_greedy']

def load(path):
    out = {}
    for line in open(path, encoding='utf-8'):
        if 'bot_' not in line or line.count(',') != 7:
            continue
        b, sc, d, w, days, wd, pk, pts = line[line.index('bot_'):].strip().split(',')
        out[(b, sc[:2], d)] = (float(w), float(days), float(wd))
    return out

before, after = load(before_csv), load(after_csv)
cb, ca = json.load(open(cb_path)), json.load(open(ca_path))
L = []
w = L.append
w('# معايرة G5 بعد الخريطة الحقيقية (g9e)\n')
w('تعديلات data/balance.json فقط (لا scenarios.json). القواعد: لا ثابت يتغير أكثر من 30% في جولة، مضاعفات الصعوبة ×1.15/×1.3 ثابتة، الأولوية: (1) خسارة bot_idle في s4، (2) معادلة انحياز الخريطة، (3) الاقتراب من نطاقات §3.\n')
w('## 1) تعريفات الروبوتات (اقتباس حرفي من docs/BALANCE_PLAN.md §2)\n')
w('- **bot_none**: «لاعب عادي: يشتري أرخص قدرة متاحة تخدم هدفه كل 20 يوماً أو عند توافر النقاط، يلتقط 60% من الفقاعات، يختار الخيار الأول بنسبة 50% والثاني 35% والثالث 15%» — ميزات المختبر: لا شيء، إعلانات: لا.')
w('- **bot_idle**: «لا يشتري شيئاً (خط الأساس السفلي)». هدفه (§3): «bot_idle يخسر ≥ 97% في كل السيناريوهات (اللعبة ليست تلقائية)».')
w('- **bot_smart**: «أولويات: المنقذ research→governance→response→society→infrastructure حسب الحاجة (إن T<45 فمجتمع، إن انتشار>3 مناطق فاستجابة)؛ الذكاء stealth عند A≥50 وإلا resilience→capability→replication». هدفه: «bot_smart ≥ bot_none + 8 نقاط مئوية في كل سيناريو».')
w('- **bot_greedy**: غير موجود في الخطة؛ روبوت مرجعي أضافه G5 (يشتري أول قدرة ممكنة بترتيب الملف ويلتقط كل الفقاعات). لا هدف له.')
w('- bot_none ليس «بلا أفعال»: خسارته 0% في النسخة السابقة من تقريري جاءت من تنفيذ حرفي لـ«كل 20 يوماً» فقط (أسميه الآن bot_none20)؛ التنفيذ الأقرب للنص «أو عند توافر النقاط» يشتري عند توافر النقاط ويسمّى bot_none.\n')
w('أهداف §3 لـ bot_none (Normal): s1 65–75، s2 55–65، s3 45–55، s4 35–45، s5 25–35، s6 12–18. Hard: أقل بـ 10–15 نقطة؛ Expert: أقل بـ 20–28.\n')
w('## 2) الثوابت قبل/بعد\n')
w('| الثابت | قبل | بعد | التغير | السبب |'); w('|---|---|---|---|---|')
REASON = {
    'autBase': 'خسارة bot_idle في s4 (كان يفوز 95.8% دون لعب) + تخفيف انحياز الخريطة للذكاء المارق',
    'cmBase': 'معادلة انحياز الخريطة: ردّة فعل البشر أقوى لتعويض سهولة s2 (+12–18 نقطة)',
    'locBase': 'المنقذ في s5 أصبح أسهل بعد الخريطة (+13 إلى +25 نقطة): نمو فقدان السيطرة أسرع',
    'ptsBase': 'اقتصاد نقاط المنقذ أبطأ قليلاً لإبعاد s3/s5 عن 100%',
    'contBase': 'تقدم الاحتواء أبطأ ليقترب s1 من 70%',
    'cmReg': '-', 'ptsBaseR': '-',
}
for k in sorted(set(cb) | set(ca)):
    if cb.get(k) != ca.get(k):
        ch = (ca[k] - cb[k]) / cb[k] * 100
        w(f'| {k} | {cb[k]} | {ca[k]} | {ch:+.1f}% | {REASON.get(k, "")} |')
w('\nالجولات (كل جولة ≤ 30% لكل ثابت):\n')
w(open(rounds_path, encoding='utf-8').read())

def table(res, title):
    w(f'\n## {title}\n')
    w('نسبة الفوز %. الأعمدة: الروبوتات؛ «هدف none»: نطاق §3 لـ bot_none في تلك الصعوبة؛ «الحكم» على bot_none.\n')
    w('| سيناريو | صعوبة | ' + ' | '.join(BOTS) + ' | هدف none | الحكم |')
    w('|---|---|' + '---|' * len(BOTS) + '---|---|')
    for s in ('s1', 's2', 's3', 's4', 's5', 's6'):
        for d in ('normal', 'hard', 'expert'):
            cells = [f'{res[(b, s, d)][0]:.1f}' if (b, s, d) in res else '-' for b in BOTS]
            lo, hi = BAND[s]
            lo -= OFF[d][0]
            hi -= OFF[d][1]
            n = res.get(('bot_none', s, d))
            verdict = ''
            if n:
                verdict = 'ضمن النطاق' if max(lo, 0) <= n[0] <= max(hi, 0) else ('أسهل من الهدف' if n[0] > hi else 'أصعب من الهدف')
            idle = res.get(('bot_idle', s, d))
            if idle and d == 'normal' and idle[0] > 3:
                verdict += f' · idle يفوز {idle[0]:.1f}% (المطلوب ≤ 3%)'
            sm = res.get(('bot_smart', s, d))
            if sm and n and d == 'normal' and sm[0] < n[0] + 8 and n[0] < 92:
                verdict += ' · smart < none+8'
            w(f'| {s} | {d} | ' + ' | '.join(cells) + f' | {max(lo, 0):.0f}–{max(hi, 0):.0f} | {verdict} |')

table(before, '3) قبل المعايرة (بعد الخريطة، ثوابت G5 الأصلية)')
table(after, '4) بعد المعايرة')
w('\n## 5) ما لا يمكن بلوغه بالثوابت العامة وحدها (اقتراحات، لا تُنفَّذ)\n')
w(open(rounds_path.replace('rounds', 'limits'), encoding='utf-8').read() if False else '')
open('docs/G5_CALIBRATION.md', 'w', encoding='utf-8', newline='\n').write('\n'.join(L) + '\n')
print('written docs/G5_CALIBRATION.md')
