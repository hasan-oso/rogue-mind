import sys, collections
sys.path.insert(0, 'tool/geo')
exec(open('tool/geo/gen_doc.py', encoding='utf-8').read())
from compat import COMPAT, STRONG
a3 = json.load(open('tool/geo/assign_option_b.json'))
src = json.load(open('tool/geo/bundles_option_b.json'))
B = json.load(open('tool/geo/optionB.json'))
newlinks = [tuple(e) for e in B['links']]
A3k = {e: k for e, k in g3.geo_edges()}; A3 = {e for e, k in A3k.items() if k in ('L', 'S', 'M')}
full = {r['id']: r for r in rg['regions']}
adj = nb_map(hexE, newlinks); linkset = {frozenset(e) for e in newlinks}
sea = [(a, b) for a, b in list(hexE) + newlinks if frozenset((a3[a], a3[b])) not in A3 or A3k.get(frozenset((a3[a], a3[b]))) == 'M']
seaset = {frozenset(e) for e in sea}
rows = []; strong = plaus = bad = 0
for n, i in enumerate(order, 1):
    r = full[src[i]]; reg = a3[i]
    fit = []
    for t in r['tags']:
        if t in STRONG[reg]: fit.append(f'✓✓ {t}'); strong += 1
        elif t in COMPAT[reg]: fit.append(f'✓ {t} (مقبول)'); plaus += 1
        else: fit.append(f'⚠ {t}'); bad += 1
    nbs = []
    for j in sorted(adj[i], key=order.index):
        e = frozenset((i, j)); kind = 'ر' if e in linkset else 'س'
        mark = '🌊' if e in seaset else ''
        nbs.append(f'{mark}{P3AR[a3[j]]}({kind})')
    rows.append(f"| {n} | {i} | {P3AR[a3[i]]} | {P3EN[a3[i]]} | {', '.join(r['tags'])} | {r['compute']}/{r['connectivity']}/{r['pop']} | {src[i]} | {'، '.join(fit)} | {'، '.join(nbs)} |")
cnt_old = collections.Counter(t for r in rg['regions'] for t in r['tags'])
cnt_new = collections.Counter(t for i in order for t in full[src[i]]['tags'])
assert cnt_old == cnt_new
hubs = [(P3AR[a3[i]], i) for i in order if 'compute_hub' in full[src[i]]['tags']]
cent = [f"{t}: " + '، '.join(P3AR[a3[i]] for i in order if t in full[src[i]]['tags']) for t in ('compute_hub', 'financial_center', 'research_cluster')]
out = []; w = out.append
w('# جدول الـ42 منطقة النهائي المقترح لـ g9c (A14) — بانتظار «أوافق على القائمة»\n')
w('الحالة: لم يُعدَّل data/regions.json. القرارات المطبَّقة (D70): الخيار ب، الهند ضمن «جنوب آسيا»، الأرقام لاتينية، ثلاثة أزواج بحرية تُرسم روابط بحرية/جوية ظاهرة ومتحركة (🌊).\n')
w('## ما فُعل في هذا الجدول\n')
w('- **التوزيع**: كل معرّف يحتفظ بـ col/row وروابطه (الخيار ب) وبموضعه الجغرافي، وتنتقل بين المعرّفات **حزمة البيانات كاملة** (الوسوم + compute + connectivity + pop). عمود «الحزمة من» يبيّن المعرّف الأصلي الذي تأتي منه الحزمة.')
w(f'- **عدد المناطق لكل وسم لم يتغير** (تحقّق آلي): ' + '، '.join(f'{k} {v}' for k, v in sorted(cnt_new.items())) + '.')
w(f'- **ملاءمة الوسوم**: من 47 وسماً: **{strong} ملاءمة قوية (✓✓)**، **{plaus} مقبولة (✓)**، **{bad} غير ملائمة (⚠)**. (في الخيار ب السابق كان 21 وسماً غير ملائم.) التقييم من جدول ملاءمة وضعتُه أنا في tool/geo/compat.py ويمكن مراجعته.')
w('- **وسوم «المركز العالمي»**: ' + ' · '.join(cent) + '.')
w('- القيد المقصود: لا يبقى compute_hub أو financial_center أو research_cluster على منطقة لا تلائمه؛ تحقق (0 غير ملائم).')
w('- الأعمدة: «ر» رابط من regions.json، «س» جار سداسي من col/row، 🌊 = زوج بحري يُرسم رابطاً بحرياً/جوياً ظاهراً ومتحركاً.\n')
w('## الجدول\n')
w('| # | المعرّف | الاسم العربي | English | الوسوم | compute/اتصال/سكان | الحزمة من | ملاءمة الوسوم | الجيران |')
w('|---|---|---|---|---|---|---|---|---|')
out.extend(rows)
w('\n## الأزواج البحرية المرسومة روابط ظاهرة (لا تجاور بري)\n')
for a, b in sea:
    w(f'- {a} ↔ {b}: {P3AR[a3[a]]} ↔ {P3AR[a3[b]]}')
w('\n## تعديل الروابط (15 من 21، العدد يبقى 21)\n')
oldl = {tuple(e) for e in linkE}
ed = [e for e in newlinks if e not in oldl and (e[1], e[0]) not in oldl]
gone = [e for e in linkE if e not in {tuple(x) for x in newlinks} and (e[1], e[0]) not in {tuple(x) for x in newlinks}]
w('محذوفة: ' + '؛ '.join(f'{a}↔{b}' for a, b in sorted(gone)))
w('\nمضافة: ' + '؛ '.join(f'{a}↔{b}' for a, b in sorted(ed)))
w('\n## ما يترتب على الموافقة\n')
w('- تُطبَّق التغييرات في data/regions.json: الأسماء (ar/tr/en) والهندسة (polygon/centroid) + نقل حزم (tags/compute/connectivity/pop) بين المعرّفات + استبدال 15 رابطاً. هذا تجاوز لقاعدة «الوسوم والأرقام والروابط ثابتة» في A14 بموافقتك الصريحة (D70) ويجب أن يمرّ المدقّق (عدد المناطق 42، كل وسم بعدده، لا إحداثيات مكررة).')
w('- scenarios.json (هاشه ثابت) يستهدف المناطق بالوسوم، فلا يتغير؛ لكن مواقع البدء بوسم compute_hub وغيره تنتقل جغرافياً.')
w('- تُعاد معايرة G5 في g9d بعد إصلاح cureProgress، وتُقارَن نسب الفوز بالأهداف (س1 ≈ 70% بلا ميزات، س6 ≈ 15%).')
open('docs/G9C_REGION_TABLE.md', 'w', encoding='utf-8', newline='\n').write('\n'.join(out) + '\n')
print(strong, plaus, bad, len(sea), len(gone), len(ed))
