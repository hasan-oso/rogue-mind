"""G11b: builds data/network.json - the three spread channels (G11 spec 3.5):
  fibre   : land links between regions whose polygons touch (shapely, 0.35 degree tolerance) plus a few manual joins where
            the simplified polygons leave a small gap;
  cables  : sea cables between two regions with a landing point on each coast (lon, lat; hand-placed, validated to lie
            within 2.5 degrees of their region polygon);
  satellite: orbit parameters of the slow channel to every region (jammed, never cut).
Usage: python -I tool/geo/build_network.py   (reads data/regions.json, writes data/network.json)"""
import json, sys
from shapely.geometry import Polygon, MultiPolygon, Point
from shapely.ops import unary_union

d = json.load(open('data/regions.json', encoding='utf-8'))
polys = {}
for r in d['regions']:
    ps = [Polygon(ring) for ring in r['polygon'] if len(ring) >= 4]
    polys[r['id']] = unary_union([p.buffer(0) for p in ps])
ids = [r['id'] for r in d['regions']]
# land links are judged on the main landmass only (several regions own distant overseas territories)
main = {}
for r in d['regions']:
    ps = [Polygon(ring).buffer(0) for ring in r['polygon'] if len(ring) >= 4]
    main[r['id']] = max(ps, key=lambda p: p.area)

# --- fibre: touching polygons
fibre = set()
for i, a in enumerate(ids):
    for b in ids[i + 1:]:
        if main[a].buffer(0.35).intersects(main[b]):
            fibre.add(tuple(sorted((a, b))))
# manual joins (simplified polygons leave gaps) and removals (touch only by tolerance across a sea)
for a, b in [('isbrae', 'tivara'), ('veldra', 'oskary'), ('ithmar', 'sarnol')]:
    pass  # sarnol is an island region: its link is a cable, not fibre
fibre |= {tuple(sorted(p)) for p in [('isbrae', 'tivara'), ('veldra', 'oskary'), ('dorsan', 'grestad')]}
fibre -= {tuple(sorted(p)) for p in [('ithmar', 'sarnol'), ('haldis', 'umbrad'), ('falreach', 'dorsan'),
                                    ('lumenne', 'sarnol'), ('perrow', 'sarnol')]}

# --- cables: id, region a, landing a (lon, lat), region b, landing b
C = [
    ('c01', 'amavi', (-74.0, 40.5), 'haldis', (-5.0, 50.0)),
    ('c02', 'amavi', (-74.0, 39.8), 'grestad', (-9.2, 38.7)),
    ('c03', 'amavi', (-80.1, 25.8), 'tessane', (-76.8, 18.0)),
    ('c04', 'amavi', (-122.4, 37.8), 'zorane', (140.0, 35.4)),
    ('c05', 'amavi', (-122.4, 37.5), 'mitlan', (121.5, 31.2)),
    ('c06', 'tessane', (-66.5, 18.2), 'kessol', (-66.9, 10.6)),
    ('c07', 'marrabel', (-38.5, -12.9), 'pollarn', (3.4, 6.4)),
    ('c08', 'marrabel', (-43.2, -22.9), 'amavi', (-80.1, 25.4)),
    ('c09', 'falreach', (12.5, 38.0), 'dorsan', (10.2, 36.8)),
    ('c10', 'falreach', (18.0, 40.0), 'veldra', (31.0, 31.2)),
    ('c11', 'veldra', (32.5, 30.0), 'baskoy', (72.8, 19.0)),
    ('c12', 'baskoy', (72.8, 19.0), 'hesmark', (58.5, 23.6)),
    ('c13', 'baskoy', (80.2, 13.1), 'perrow', (103.8, 1.3)),
    ('c14', 'perrow', (103.8, 1.3), 'mitlan', (113.5, 22.5)),
    ('c15', 'perrow', (103.8, 1.3), 'dunvar', (115.8, -32.0)),
    ('c16', 'dunvar', (151.2, -33.9), 'ardasca', (147.2, -9.4)),
    ('c17', 'zorane', (129.8, 33.0), 'rhoden', (129.1, 35.1)),
    ('c18', 'lumenne', (121.0, 14.6), 'ithmar', (106.7, 10.8)),
    ('c19', 'sarnol', (106.8, -6.1), 'perrow', (103.8, 1.3)),
    ('c20', 'kresmir', (39.3, -6.8), 'baskoy', (72.8, 19.0)),
    ('c21', 'soriq', (18.4, -33.9), 'pollarn', (3.4, 6.4)),
    ('c22', 'soriq', (31.0, -29.9), 'kresmir', (39.3, -4.0)),
    ('c23', 'yelvane', (-17.4, 14.7), 'grestad', (-9.2, 38.7)),
    ('c24', 'yelvane', (-17.4, 14.7), 'marrabel', (-34.9, -8.1)),
    ('c25', 'solwyn', (5.3, 60.4), 'haldis', (-3.0, 58.5)),
    ('c26', 'umbrad', (9.9, 54.0), 'haldis', (1.3, 52.0)),
    ('c27', 'alvessa', (131.9, 43.1), 'zorane', (138.5, 37.0)),
    ('c28', 'elune', (-58.4, -34.6), 'marrabel', (-43.2, -22.9)),
    ('c29', 'qasserin', (-77.1, -12.0), 'amavi', (-118.2, 33.7)),
]
bad = []
cables = []
for cid, a, la, b, lb in C:
    assert a in polys and b in polys, (cid, a, b)
    for reg, pt in ((a, la), (b, lb)):
        dist = polys[reg].distance(Point(pt))
        if dist > 2.5:
            bad.append((cid, reg, pt, round(dist, 1)))
    cables.append({'id': cid, 'a': a, 'b': b, 'landA': list(la), 'landB': list(lb), 'speed': 1.3})
if bad:
    print('landing points too far from their region polygon:', bad)
    sys.exit(1)

out = {
    'schemaVersion': 1,
    'note': 'G11 spread channels (D82/D84). fibre: land links; cables: sea cables with landing points; satellite: slow channel to every region (jammed, never cut). Built by tool/geo/build_network.py.',
    'channels': {
        'fibre': {'speed': 1.0, 'cutCostPerDay': 1},
        'cable': {'speed': 1.3, 'cutCostPerDay': 2},
        'satellite': {'speed': 0.25, 'jamFactor': 0.7},
    },
    'fibre': [list(p) for p in sorted(fibre)],
    'cables': cables,
    'satellite': {'count': 3, 'periodSec': 46, 'amplitudeDeg': 38},
}
open('data/network.json', 'w', encoding='utf-8', newline='').write(json.dumps(out, indent=4, ensure_ascii=False) + '\n')
print(len(fibre), 'fibre links,', len(cables), 'cables')
