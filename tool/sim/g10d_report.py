"""G10d: builds docs/G10D_CALIBRATION.md from the simulator CSV (5 bots x 6 scenarios x 3 difficulties) and
data/balance.json. Usage: python -I tool/sim/g10d_report.py <csv> <matches>"""
import json, sys

csv_path, matches = sys.argv[1], int(sys.argv[2])
BAND = {'s1': (65, 75), 's2': (55, 65), 's3': (50, 60), 's4': (40, 50), 's5': (25, 35), 's6': (12, 18)}
HARD = (10, 15)
EXPERT = (20, 28)
BOTS = ['bot_idle', 'bot_none', 'bot_none20', 'bot_smart', 'bot_greedy']
WIP = {  # the g9f first-pass values (commit 101df55), before the actions/breach bubbles/closures of G10b
    's1': (1.0, 1.0, 0.557), 's2': (1.0, 1.0, 1.01), 's3': (1.0, 1.0, 0.59), 's4': (1.0, 1.0, 1.6),
    's5': (1.0, 1.0, 1.0), 's6': (0.5, 2.0, 0.5),
}
res = {}
for line in open(csv_path, encoding='utf-8'):
    if 'bot_' not in line or line.count(',') != 7:
        continue
    b, sc, d, w, days, wd, pk, pts = line[line.index('bot_'):].strip().split(',')
    res[(b, sc[:2], d)] = float(w)

bal = json.load(open('data/balance.json', encoding='utf-8'))
ids = {'s1': 's1_first_signal', 's2': 's2_open_weights', 's3': 's3_brownout', 's4': 's4_silent_partner',
       's5': 's5_broken_trust', 's6': 's6_the_leap'}
L = []
w = L.append
w('# معايرة G10d (استئناف g9f بعد الأفعال والإغلاقات الحقيقية وفقاعة أول اختراق)\n')
w(f'مصدر الأرقام: المحاكي بلا واجهة، {matches} مباراة لكل خلية، 5 روبوتات × 6 سيناريوهات × 3 صعوبات. الثوابت العامة في balance.json لم تتغير في G10d؛ المعايرة في `scenarioOverrides` و`difficultyScope` فقط، و`scenarios.json` لم يُمس. المعايرة الآلية مرجع أولي والحكم النهائي تجربة المالك والاختبار المغلق.\n')
w('## 1) تجاوزات السيناريوهات: الافتراضي ← g9f المؤقت ← النهائي\n')
w('| السيناريو | opponentPowerMult | locMult | cmMult |\n|---|---|---|---|')
for k, sid in ids.items():
    o = bal['scenarioOverrides'][sid]
    p = WIP[k]
    w(f'| {k} | 1.0 ← {p[0]} ← **{o["opponentPowerMult"]}** | 1.0 ← {p[1]} ← **{o["locMult"]}** | 1.0 ← {p[2]} ← **{o["cmMult"]}** |')
w('\nالدلالة: `opponentPowerMult` قوة الخصم؛ `locMult` سرعة تقدّم الذكاء (فقدان السيطرة عند المنقذ، الاستقلال عند المارق)؛ `cmMult` سرعة تقدّم البشر (الاحتواء عند المنقذ، الإجراءات المضادة عند المارق).\n')
w('نطاق تطبيق مضاعفات الصعوبة (×1.15 Hard و×1.3 Expert لمعاملات الخصم): `difficultyScope` = ' + json.dumps(bal['difficultyScope'], ensure_ascii=False) + f'؛ `difficultyCostMult` = {bal["constants"]["difficultyCostMult"]} (قرار المالك D74).\n')
w('الدافع لإعادة المعايرة: G10b أدخلت فقاعة أول اختراق (قيمتها `breachBubbleValue` في data/actions.json) فرفعت نسب الفوز بشدة (نقطة واحدة لكل فقاعة ترفع s3 من 55% إلى 96%) واقتصاداً يؤثر في دخل المنقذ وإغلاقات حقيقية؛ أُبقيت القيمة 1 وعُوِّض الفرق بـcmMult لكل سيناريو.\n')

def verdict(s, n, h, e):
    lo, hi = BAND[s]
    out = []
    out.append('Normal ✓' if lo <= n <= hi else f'Normal ✗ ({n:.0f}% خارج {lo}–{hi})')
    dh, de = n - h, n - e
    hmax = min(HARD[1], n)
    emax = min(EXPERT[1], n)
    hmin = min(HARD[0], n)
    emin = min(EXPERT[0], n)
    out.append('Hard ✓' if hmin - 3 <= dh <= hmax + 3 else f'Hard ✗ ({dh:.0f})')
    out.append('Expert ✓' if emin - 3 <= de <= emax + 3 else f'Expert ✗ ({de:.0f})')
    return ' · '.join(out)

w('## 2) bot_none مقابل الأهداف (Normal: النطاق؛ Hard: هبوط 10–15؛ Expert: هبوط 20–28، مع هامش 3 نقاط وسقف الصفر)\n')
w('| سيناريو | Normal | Hard | Expert | هدف Normal | الحكم |\n|---|---|---|---|---|---|')
for s in ('s1', 's2', 's3', 's4', 's5', 's6'):
    n, h, e = (res[('bot_none', s, d)] for d in ('normal', 'hard', 'expert'))
    w(f'| {s} | {n:.1f} | {h:.1f} (−{n-h:.1f}) | {e:.1f} (−{n-e:.1f}) | {BAND[s][0]}–{BAND[s][1]} | {verdict(s, n, h, e)} |')

w('\n## 3) المصفوفة الكاملة (نسبة الفوز %)\n')
w('| سيناريو | صعوبة | ' + ' | '.join(BOTS) + ' |\n|---|---|' + '---|' * len(BOTS))
for s in ('s1', 's2', 's3', 's4', 's5', 's6'):
    for d in ('normal', 'hard', 'expert'):
        w(f'| {s} | {d} | ' + ' | '.join(f'{res[(b, s, d)]:.1f}' for b in BOTS) + ' |')

w('\n## 4) الشروط الأخرى\n')
idle_max = max(res[('bot_idle', s, d)] for s in BAND for d in ('normal', 'hard', 'expert'))
w(f'- bot_idle يخسر ≥ 97%: أعلى فوز له {idle_max:.1f}% → ' + ('✓' if idle_max <= 3 else '✗'))
bad = [s for s in BAND if res[('bot_smart', s, 'normal')] <= res[('bot_none', s, 'normal')]]
w('- bot_smart يتفوق على bot_none في Normal في كل سيناريو: ' + ('✓' if not bad else '✗ ' + ','.join(bad)))
gaps = ', '.join(f'{s} +{res[("bot_smart", s, "normal")] - res[("bot_none", s, "normal")]:.0f}' for s in BAND)
w(f'- فرق bot_smart − bot_none (Normal): {gaps}. الفرق كبير لأن الروبوت الذكي يجمع كل الفقاعات ويشتري بأفضل نسبة تقدّم/تكلفة؛ لا يستعمل الأفعال المستهدفة بعد (يدخل في G10d لاحقاً).')
w('- Expert: فرق bot_smart الضئيل أُهمل بقرار المالك.')
open('docs/G10D_CALIBRATION.md', 'w', encoding='utf-8', newline='\n').write('\n'.join(L) + '\n')
print('written')
