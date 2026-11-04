"""Writes data/regions.json for A14/g9c (owner-approved list, D70): new names (ar/tr/en), data bundles moved between ids,
15 replaced links, `sea` flags / `seaRoutes` for pairs that are not land-adjacent, and polygon + centroid per region.
Run: python -I tool/geo/apply_regions.py   (idempotent: reads the bundles from tool/geo/bundles_option_b.json)"""
import json, sys, re
from shapely.geometry import Polygon, MultiPolygon
sys.path.insert(0, 'tool/geo')
exec(open('tool/geo/gen_doc.py', encoding='utf-8').read())
TR = dict(brazil='Brezilya', venz='Venezuela ve Guyana', colec='Kolombiya ve Ekvador', peru='Peru', bolpar='Bolivya ve Paraguay',
 sc='Arjantin, Şili ve Uruguay', ger='Almanya ve Orta Avrupa', uk='Birleşik Krallık ve İrlanda', weur='Fransa ve İber Yarımadası',
 seur='İtalya ve Yunanistan', eeur='Doğu Avrupa', nordic='Kuzey Ülkeleri', mashriq='Levant ve Irak', turkey='Türkiye ve Kafkasya', iran='İran',
 gulf='Arap Yarımadası', saudi='Suudi Arabistan', egypt='Mısır', china='Çin', korea='Kore Yarımadası', russia='Rusya', casia='Orta Asya',
 sasia='Güney Asya', mainsea='Kıta Güneydoğu Asyası', cafr='Orta Afrika', ggui='Nijerya ve Gine Körfezi', sahel='Batı Afrika ve Sahel',
 nafr='Kuzey Afrika', eafr='Doğu Afrika', safr='Güney Afrika Bölgesi', usa='Amerika Birleşik Devletleri', canada='Kanada', mexico='Meksika',
 centam='Orta Amerika', carib='Karayipler', japan='Japonya', mongolia='Moğolistan', malsg='Malezya ve Singapur', indo='Endonezya',
 phil='Filipinler', aunz='Avustralya ve Yeni Zelanda', pacific='Papua ve Pasifik Adaları')
CENTER_OVERRIDE = dict(nordic=(15.0, 63.5), usa=(-98.0, 39.0), russia=(95.0, 61.0), canada=(-100.0, 60.0), aunz=(134.0, -25.0), carib=(-77.5, 20.0),
 uk=(-3.5, 56.8), ger=(10.0, 51.2), weur=(-1.0, 44.0), seur=(13.0, 42.5), eeur=(28.0, 51.0), japan=(138.5, 36.5), korea=(127.8, 37.3),
 indo=(113.5, -2.5), malsg=(102.0, 4.2), phil=(122.0, 12.0), mainsea=(100.5, 17.0), sahel=(-3.0, 15.0), ggui=(7.0, 8.0))

SHORT = dict(
 uk=('بريطانيا', 'Britanya', 'UK'), ger=('ألمانيا', 'Almanya', 'Germany'), weur=('فرنسا', 'Fransa', 'France'),
 seur=('إيطاليا', 'İtalya', 'Italy'), nordic=('الشمال', 'Kuzey', 'Nordic'), mashriq=('المشرق', 'Levant', 'Levant'),
 turkey=('تركيا', 'Türkiye', 'Turkey'), sc=('الأرجنتين', 'Arjantin', 'Argentina'), venz=('فنزويلا', 'Venezuela', 'Venezuela'),
 colec=('كولومبيا', 'Kolombiya', 'Colombia'), bolpar=('بوليفيا', 'Bolivya', 'Bolivia'), sahel=('الساحل', 'Sahel', 'Sahel'),
 ggui=('نيجيريا', 'Nijerya', 'Nigeria'), mainsea=('جنوب شرق آسيا', 'Güneydoğu Asya', 'SE Asia'),
 malsg=('ماليزيا', 'Malezya', 'Malaysia'), pacific=('المحيط الهادئ', 'Pasifik', 'Pacific'), aunz=('أستراليا', 'Avustralya', 'Australia'),
 korea=('كوريا', 'Kore', 'Korea'), gulf=('الجزيرة العربية', 'Arap Y.', 'Arabia'),
)
SEA_DEG = 1.0
a3 = json.load(open('tool/geo/assign_option_b.json'))
src = json.load(open('tool/geo/bundles_option_b.json'))
B = json.load(open('tool/geo/optionB.json'))
W = json.load(open('tool/geo/world_regions.json'))
shp = {k: MultiPolygon([Polygon(r) for r in v['polygon']]) for k, v in W.items()}
import copy
orig = json.load(open('tool/geo/regions_before_g9c.json', encoding='utf-8'))
data = copy.deepcopy(orig)
old = {r['id']: r for r in orig['regions']}
G = json.load(open('tool/geo/graph.json'))

def center_of(key):
    if key in CENTER_OVERRIDE: return list(CENTER_OVERRIDE[key])
    big = max(shp[key].geoms, key=lambda p: p.area)
    pt = big.representative_point()
    return [round(pt.x, 1), round(pt.y, 1)]

for r in data['regions']:
    i = r['id']; s = old[src[i]]; key = a3[i]
    r['name'] = {'ar': P3AR[key], 'tr': TR[key], 'en': P3EN[key]}
    r['tags'] = list(s['tags']); r['compute'] = s['compute']; r['connectivity'] = s['connectivity']; r['pop'] = s['pop']
    r['polygon'] = W[key]['polygon']
    if key in SHORT:
        r['shortName'] = {'ar': SHORT[key][0], 'tr': SHORT[key][1], 'en': SHORT[key][2]}
    else:
        r.pop('shortName', None)
    r['centroid'] = center_of(key)

def dist(a, b): return shp[a3[a]].distance(shp[a3[b]])
oldlinks = [(l['a'], l['b'], l['w']) for l in orig['links']]
newpairs = [tuple(e) for e in B['links']]
keep = {frozenset(e) for e in newpairs} & {frozenset((a, b)) for a, b, _ in oldlinks}
removed = [(a, b, w) for a, b, w in oldlinks if frozenset((a, b)) not in keep]
added = [e for e in newpairs if frozenset(e) not in keep]
assert len(removed) == len(added), (len(removed), len(added))
weights = {frozenset((a, b)): w for a, b, w in oldlinks if frozenset((a, b)) in keep}
for (a, b, w), e in zip(sorted(removed), sorted(added)): weights[frozenset(e)] = w
links = []
for a, b in newpairs:
    l = {'a': a, 'b': b, 'w': weights[frozenset((a, b))]}
    if dist(a, b) > SEA_DEG: l['sea'] = True
    links.append(l)
data['links'] = links
data['seaRoutes'] = [{'a': a, 'b': b} for a, b in sorted(tuple(sorted(e)) for e in G['hex']) if dist(a, b) > SEA_DEG]
data['schemaVersion'] = orig['schemaVersion']

txt = json.dumps(data, ensure_ascii=False, indent=4)
txt = re.sub(r'\[\s+(-?\d+(?:\.\d+)?),\s+(-?\d+(?:\.\d+)?)\s+\]', r'[\1, \2]', txt)
open('data/regions.json', 'w', encoding='utf-8', newline='').write(txt.replace('\n', '\r\n') + '\r\n')
print('regions', len(data['regions']), 'links', len(links), 'sea links', [(l['a'], l['b']) for l in links if l.get('sea')], 'seaRoutes', data['seaRoutes'])
