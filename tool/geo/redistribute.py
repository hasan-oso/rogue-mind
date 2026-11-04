"""Moves each id's data bundle (tags + compute + connectivity + pop) to another id's slot so tags fit the
Option B geography better. col/row, links, ids and per-tag counts stay (the bundle set is only permuted)."""
import json, sys
import numpy as np
from scipy.optimize import linear_sum_assignment
sys.path.insert(0, 'tool/geo')
from compat import COMPAT, STRONG
rg = json.load(open('data/regions.json', encoding='utf-8'))['regions']
ids = [r['id'] for r in rg]
slot_region = json.load(open('tool/geo/assign_option_b.json'))        # id -> geographic region key
POP_M = dict(usa=335, canada=40, mexico=130, centam=50, carib=45, brazil=215, venz=30, colec=70, peru=34, bolpar=19, sc=70,
  ger=140, uk=75, weur=125, seur=80, eeur=140, nordic=27, mashriq=70, turkey=85, iran=88, gulf=90, saudi=36, egypt=110,
  china=1400, korea=77, russia=145, casia=90, sasia=1900, mainsea=250, cafr=160, ggui=300, sahel=200, nafr=120, eafr=330, safr=250,
  japan=125, mongolia=4, malsg=40, indo=275, phil=115, aunz=31, pacific=14)
GLOBAL = {'compute_hub', 'financial_center', 'research_cluster'}
def ranks(vals):
    order = sorted(range(len(vals)), key=lambda i: vals[i]); out = [0.0] * len(vals); i = 0
    while i < len(order):
        j = i
        while j + 1 < len(order) and vals[order[j + 1]] == vals[order[i]]: j += 1
        for k in range(i, j + 1): out[order[k]] = (i + j) / 2 / (len(vals) - 1)
        i = j + 1
    return out
rb = ranks([r['pop'] for r in rg])                                      # bundle pop ranks
rs = ranks([POP_M[slot_region[i]] for i in ids])                        # slot real-population ranks
def tag_cost(tags, region):
    c = 0.0
    for t in tags:
        if t in STRONG[region]: continue
        c += (1.0 if t in GLOBAL else 0.3) if t in COMPAT[region] else (4.0 if t in GLOBAL else 1.0)
    return c
cost = np.zeros((len(ids), len(ids)))                                   # rows: bundles, cols: slots
for b, rb_ in enumerate(rg):
    for s, sid in enumerate(ids):
        cost[b, s] = tag_cost(rb_['tags'], slot_region[sid]) + 2.0 * abs(rb[b] - rs[s])
bi, si = linear_sum_assignment(cost)
src_of_slot = {ids[s]: ids[b] for b, s in zip(bi, si)}                  # slot id -> source bundle id
json.dump(src_of_slot, open('tool/geo/bundles_option_b.json', 'w'), indent=1)
bad = []
for sid in ids:
    src = next(r for r in rg if r['id'] == src_of_slot[sid])
    for t in src['tags']:
        if t not in COMPAT[slot_region[sid]]: bad.append((sid, t, slot_region[sid], t in GLOBAL))
plausible = sum(1 for sid in ids for t in next(r for r in rg if r['id'] == src_of_slot[sid])['tags'] if t in COMPAT[slot_region[sid]] and t not in STRONG[slot_region[sid]])
strong = sum(1 for sid in ids for t in next(r for r in rg if r['id'] == src_of_slot[sid])['tags'] if t in STRONG[slot_region[sid]])
print('strong', strong, 'plausible-only', plausible)
print('mismatched tags:', len(bad), 'global-center mismatches:', sum(1 for *_, g in bad if g))
print(bad)
