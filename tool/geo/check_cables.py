"""G11c: reports the sea cables whose drawn arc crosses land (more than 3 degrees away from both landing points).
The arc is the same one the map draws (lib/ui/map/world_network.dart): quadratic bezier, control point pushed north by
bow*length, legs between waypoints (`via`), date-line legs split at the map edges. Usage: python -I tool/geo/check_cables.py"""
import json, math, sys
from shapely.geometry import Polygon, Point
from shapely.ops import unary_union

SCALE, TOP, W = 5.0, 84.0, 1800.0
EXEMPT, VIA_BOW = 3.0, 0.02
def proj(lon, lat): return ((lon + 180) * SCALE, (TOP - lat) * SCALE)
def unproj(x, y): return (x / SCALE - 180, TOP - y / SCALE)

regions = json.load(open('data/regions.json', encoding='utf-8'))['regions']
land = unary_union([Polygon(r).buffer(0) for reg in regions for r in reg['polygon'] if len(r) >= 4])
net = json.load(open('data/network.json', encoding='utf-8'))

def quad(a, b, bow, n=80):
    mx, my = (a[0] + b[0]) / 2, (a[1] + b[1]) / 2
    ln = math.hypot(b[0] - a[0], b[1] - a[1])
    cx, cy = mx, my - ln * bow
    return [((1 - t) ** 2 * a[0] + 2 * (1 - t) * t * cx + t * t * b[0], (1 - t) ** 2 * a[1] + 2 * (1 - t) * t * cy + t * t * b[1])
            for t in [i / n for i in range(n + 1)]]

def leg(a, b, bow_short=0.14):
    if abs(a[0] - b[0]) > W / 2:
        a_west = a[0] < b[0]
        dA = a[0] if a_west else W - a[0]
        dB = W - b[0] if a_west else b[0]
        ye = a[1] + (b[1] - a[1]) * dA / (dA + dB)
        return quad(a, (0 if a_west else W, ye), VIA_BOW) + quad((W if a_west else 0, ye), b, VIA_BOW)
    return quad(a, b, bow_short)

bad = 0
for c in net['cables']:
    pts = [proj(*c['landA'])] + [proj(*v) for v in c.get('via', [])] + [proj(*c['landB'])]
    bow = 0.14 if len(pts) == 2 else VIA_BOW
    samples = []
    for a, b in zip(pts, pts[1:]):
        samples += leg(a, b, bow)
    la, lb = Point(*c['landA']), Point(*c['landB'])
    hits = [s for s in samples if land.contains(Point(*unproj(*s))) and Point(*unproj(*s)).distance(la) > EXEMPT and Point(*unproj(*s)).distance(lb) > EXEMPT]
    if hits:
        bad += 1
        lon, lat = unproj(*hits[len(hits) // 2])
        print(c['id'], c['a'], '->', c['b'], len(hits), 'samples on land, e.g. (%.0f, %.0f)' % (lon, lat))
print(bad, 'cables cross land' if bad else 'no cable crosses land')
sys.exit(1 if bad else 0)
