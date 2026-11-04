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
    ('c01', 'amavi', (-70.5, 41.8), 'haldis', (-5.0, 50.0)),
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

# --- sea routes (G11c): a cable never crosses land. When its plain arc touches land, an A* search over a 1 degree ocean grid
# (wrapping at the date line) finds the sea route, which is cut down to a few waypoints (`via`) that keep every arc at sea.
import heapq, math
from shapely.prepared import prep

SCALE, TOP, W = 5.0, 84.0, 1800.0
LAT_MIN, LAT_MAX = -57, 84
land_all = unary_union(list(polys.values()))
STEP = 0.5  # grid step in degrees (the Red Sea is narrow)
land_near = prep(land_all.buffer(0.35))
EXEMPT = 3.0   # degrees around a landing point where the (coarse) coast is not held against the cable
VIA_BOW = 0.02  # arcs between waypoints are nearly straight; a cable without waypoints bows 0.14
land_exact = prep(land_all.buffer(0.05))  # a hair of margin: the checker samples a little differently

def proj(lon, lat): return ((lon + 180) * SCALE, (TOP - lat) * SCALE)
def unproj(x, y): return (x / SCALE - 180, TOP - y / SCALE)

def quad(a, b, bow, n=80):
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    ln = math.hypot(b[0] - a[0], b[1] - a[1])
    cx, cy = mx, my - ln * bow
    return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * cx + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * cy + t * t * b[1])
            for t in [i / n for i in range(n + 1)]]

def leg(a, b, bow):
    if abs(a[0] - b[0]) > W / 2:  # across the date line (same split as the map)
        a_west = a[0] < b[0]
        dA = a[0] if a_west else W - a[0]
        dB = W - b[0] if a_west else b[0]
        ye = a[1] + (b[1] - a[1]) * dA / (dA + dB)
        return quad(a, (0 if a_west else W, ye), VIA_BOW) + quad((W if a_west else 0, ye), b, VIA_BOW)
    return quad(a, b, bow)

def at_sea(samples, la, lb):
    for x, y in samples:
        lon, lat = unproj(x, y)
        pt = Point(lon, lat)
        if land_exact.contains(pt) and pt.distance(la) > EXEMPT and pt.distance(lb) > EXEMPT:
            return False
    return True

def route(la, lb):
    """Waypoints (lon, lat) between the landing points, [] when the plain arc is at sea."""
    pa, pb = Point(la), Point(lb)
    if at_sea(leg(proj(*la), proj(*lb), 0.14), pa, pb):
        return []
    def blocked(lon, lat):
        pt = Point(lon, lat)
        return land_near.contains(pt) and pt.distance(pa) > EXEMPT and pt.distance(pb) > EXEMPT
    def wrap(lon): return ((lon + 180) % 360) - 180
    start = (round(la[0] / STEP) * STEP, round(la[1] / STEP) * STEP); goal = (round(lb[0] / STEP) * STEP, round(lb[1] / STEP) * STEP)
    def h(c):
        dx = abs(c[0] - goal[0]); dx = min(dx, 360 - dx)
        return math.hypot(dx * math.cos(math.radians(c[1])), c[1] - goal[1])
    openq = [(h(start), 0.0, start, None)]
    best = {start: 0.0}; came = {}
    while openq:
        _, g, cur, par = heapq.heappop(openq)
        if cur in came: continue
        came[cur] = par
        if cur == goal: break
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                if dx == 0 and dy == 0: continue
                nx, ny = wrap(cur[0] + dx * STEP), cur[1] + dy * STEP
                if ny < LAT_MIN or ny > LAT_MAX: continue
                n = (nx, ny)
                if n in came or (blocked(nx, ny) and n != goal): continue
                ng = g + math.hypot(dx * STEP * math.cos(math.radians(cur[1])), dy * STEP)
                if ng < best.get(n, 1e9):
                    best[n] = ng; heapq.heappush(openq, (ng + h(n), ng, n, cur))
    if goal not in came:
        return None
    path = []; c = goal
    while c is not None: path.append(c); c = came[c]
    path.reverse()
    # unwrap longitudes so that consecutive points are never more than 180 apart, then shortcut greedily while every arc stays at sea
    pts = [la] + [(float(x), float(y)) for x, y in path[1:-1]] + [lb]
    keep = [pts[0]]; i = 0
    while i < len(pts) - 1:
        j = len(pts) - 1
        while j > i + 1:
            seg = leg(proj(*pts[i]), proj(*pts[j]), VIA_BOW)
            if at_sea(seg, pa, pb): break
            j -= 1
        keep.append(pts[j]); i = j
    mids = [list(p) for p in keep[1:-1]]
    return mids or [list(pts[len(pts) // 2])]

# the simplified polygons leave the Red Sea only one cell wide: its passage is placed by hand (checked by check_cables.py)
MANUAL_VIA = {
    'c11': [[34.7, 28.0], [35.5, 26.0], [37.0, 23.0], [38.2, 21.0], [39.5, 19.0], [41.0, 17.0], [42.0, 15.0], [42.6, 14.0],
            [43.0, 13.0], [43.6, 12.4], [45.0, 12.2], [50.0, 12.8]],
}
for c in cables:
    if c['id'] in MANUAL_VIA:
        c['via'] = MANUAL_VIA[c['id']]
        continue
    r = route(tuple(c['landA']), tuple(c['landB']))
    if r is None:
        print('NO SEA ROUTE for', c['id']); sys.exit(1)
    if r:
        c['via'] = r
print(sum(1 for c in cables if 'via' in c), 'cables get waypoints')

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
