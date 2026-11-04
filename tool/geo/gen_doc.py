import json, sys, collections
sys.path.insert(0, 'tool/geo')
exec(open('tool/geo/report.py', encoding='utf-8').read())
import geo_graph0 as g0, geo_graph3 as g3
P3AR = dict(brazil='البرازيل', venz='فنزويلا وغويانا', colec='كولومبيا والإكوادور', peru='بيرو', bolpar='بوليفيا وباراغواي', sc='الأرجنتين وتشيلي وأوروغواي',
 ger='ألمانيا وأوروبا الوسطى', uk='المملكة المتحدة وأيرلندا', weur='فرنسا وإيبيريا', seur='إيطاليا واليونان', eeur='شرق أوروبا', nordic='الدول الشمالية',
 mashriq='بلاد الشام والعراق', turkey='تركيا والقوقاز', iran='إيران', gulf='شبه الجزيرة العربية', saudi='السعودية', egypt='مصر',
 china='الصين', korea='شبه الجزيرة الكورية', russia='روسيا', casia='آسيا الوسطى', sasia='جنوب آسيا', mainsea='جنوب شرق آسيا القارية',
 cafr='وسط أفريقيا', ggui='نيجيريا وخليج غينيا', sahel='غرب أفريقيا والساحل', nafr='شمال أفريقيا', eafr='شرق أفريقيا', safr='الجنوب الأفريقي',
 usa='أمريكا', canada='كندا', mexico='المكسيك', centam='أمريكا الوسطى', carib='الكاريبي', japan='اليابان', mongolia='منغوليا',
 malsg='ماليزيا وسنغافورة', indo='إندونيسيا', phil='الفلبين', aunz='أستراليا ونيوزيلندا', pacific='بابوا وجزر المحيط الهادئ')
P3EN = dict(brazil='Brazil', venz='Venezuela & Guyana', colec='Colombia & Ecuador', peru='Peru', bolpar='Bolivia & Paraguay', sc='Argentina, Chile & Uruguay',
 ger='Germany & Central Europe', uk='UK & Ireland', weur='France & Iberia', seur='Italy & Greece', eeur='Eastern Europe', nordic='Nordic Countries',
 mashriq='Levant & Iraq', turkey='Turkey & Caucasus', iran='Iran', gulf='Arabian Peninsula', saudi='Saudi Arabia', egypt='Egypt',
 china='China', korea='Korean Peninsula', russia='Russia', casia='Central Asia', sasia='South Asia', mainsea='Mainland Southeast Asia',
 cafr='Central Africa', ggui='Nigeria & Gulf of Guinea', sahel='West Africa & Sahel', nafr='North Africa', eafr='East Africa', safr='Southern Africa',
 usa='United States', canada='Canada', mexico='Mexico', centam='Central America', carib='Caribbean', japan='Japan', mongolia='Mongolia',
 malsg='Malaysia & Singapore', indo='Indonesia', phil='Philippines', aunz='Australia & New Zealand', pacific='Papua & Pacific Islands')
order = [r['id'] for r in rg['regions']]
def nb_map(h, l):
    adj = collections.defaultdict(set)
    for a, b in list(h) + list(l): adj[a].add(b); adj[b].add(a)
    return adj
def table(m, A, ar, en, hexE, linkE, with_nb=True):
    adj = nb_map(hexE, linkE)
    lines = ['| # | المعرّف | الاسم العربي | English | الوسوم | الجيران (⚠ = لا يتجاور جغرافياً) |', '|---|---|---|---|---|---|']
    for n, i in enumerate(order, 1):
        nbs = []
        for j in sorted(adj[i], key=lambda x: order.index(x)):
            ok = frozenset((m[i], m[j])) in A
            kind = 'ر' if frozenset((i, j)) in {frozenset(e) for e in linkE} else 'س'
            nbs.append(('' if ok else '⚠') + ar[m[j]] + f'({kind})')
        lines.append(f"| {n} | {i} | {ar[m[i]]} | {en[m[i]]} | {', '.join(tags[i])} | {'، '.join(nbs)} |")
    return '\n'.join(lines)
def violations(m, A, ar, hexE, linkE):
    bh = [(a, b) for a, b in hexE if frozenset((m[a], m[b])) not in A]
    bl = [(a, b) for a, b in linkE if frozenset((m[a], m[b])) not in A]
    return bh, bl
def repair_links(m, Akinds, hexE, linkE):
    A = {e for e, k in Akinds.items() if k in ('L', 'S')}
    bh = {frozenset(e) for e in hexE}; cur = [tuple(e) for e in linkE]
    bad = [e for e in cur if frozenset((m[e[0]], m[e[1]])) not in A]
    good = [e for e in cur if e not in bad]
    used = {frozenset(e) for e in good} | bh
    deg = collections.Counter()
    for a, b in list(hexE) + good: deg[a] += 1; deg[b] += 1
    edits = []
    ids = sorted(m)
    for a, b in bad:
        cands = []
        for x in ids:
            for y in ids:
                if x >= y or frozenset((x, y)) in used: continue
                if frozenset((m[x], m[y])) not in A: continue
                share = len({x, y} & {a, b})
                kind = Akinds[frozenset((m[x], m[y]))]
                cands.append((-share, 0 if kind == 'L' else 1, deg[x] + deg[y], x, y))
        cands.sort()
        _, _, _, x, y = cands[0]
        used.add(frozenset((x, y))); deg[x] += 1; deg[y] += 1
        edits.append(((a, b), (x, y)))
    return edits, good
if __name__ == '__main__':
    pass
