import json, sys
from shapely.geometry import Polygon, MultiPolygon
sys.path.insert(0, 'tool/geo')
import geo_graph3 as g3
W = json.load(open('tool/geo/world_regions.json'))
a3 = json.load(open('tool/geo/assign_option_b.json'))
B = json.load(open('tool/geo/optionB.json'))
G = json.load(open('tool/geo/graph.json'))
shp = {k: MultiPolygon([Polygon(r) for r in v['polygon']]) for k, v in W.items()}
kinds = {e: k for e, k in g3.geo_edges()}
edges = [tuple(e) for e in G['hex']] + [tuple(e) for e in B['links']]
bad = []
for a, b in edges:
    ka, kb = a3[a], a3[b]
    dist = shp[ka].distance(shp[kb])
    kind = kinds.get(frozenset((ka, kb)), 'X')
    limit = {'L': 0.6, 'S': 4.0, 'M': 8.5, 'X': 0}.get(kind, 0)
    if dist > limit: bad.append((a, b, ka, kb, kind, round(dist, 1)))
print('edges', len(edges), 'geometric violations', len(bad))
for x in bad: print(x)
# regions that touch although the graph does not link them are fine; just report area/centroid sanity
for k in sorted(shp): 
    g = shp[k]
    if g.is_empty or not g.is_valid: print('INVALID', k)
print('overlap check:')
ks = sorted(shp); n = 0
for i, a in enumerate(ks):
    for b in ks[i + 1:]:
        ov = shp[a].intersection(shp[b]).area
        if ov > 0.05: print(' overlap', a, b, round(ov, 3)); n += 1
print('overlaps', n)
