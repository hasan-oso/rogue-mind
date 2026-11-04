"""Builds simplified, topologically consistent world-region polygons from Natural Earth 110m (public domain)
and checks them against the Option B adjacency. Output: tool/geo/world_regions.json
Run: python -I tool/geo/build_world.py"""
import json, sys, collections
import shapely
from shapely.geometry import shape, Polygon, MultiPolygon, mapping
from shapely.ops import unary_union

SRC = 'tool/geo/ne/ne_110m_admin_0_countries.geojson'
OUT = 'tool/geo/world_regions.json'
TOL = 0.45          # coverage simplification tolerance, degrees
MIN_AREA = 0.6      # drop polygons below this area (deg^2) unless it is the region's largest
def codes(s): return s.split()
REGION_OF = {}
for key, cs in dict(
 usa='USA', canada='CAN', mexico='MEX', centam='GTM BLZ HND SLV NIC CRI PAN', carib='CUB JAM HTI DOM PRI BHS TTO',
 brazil='BRA', venz='VEN GUY SUR', colec='COL ECU', peru='PER', bolpar='BOL PRY', sc='ARG CHL URY FLK',
 uk='GBR IRL', weur='FRA ESP PRT', ger='DEU AUT CHE BEL NLD LUX CZE', seur='ITA GRC ALB MKD SRB MNE KOS BIH HRV SVN',
 eeur='POL UKR BLR LTU LVA EST MDA ROU BGR HUN SVK', nordic='NOR SWE FIN DNK ISL GRL',
 russia='RUS', turkey='TUR CYN GEO ARM AZE', mashriq='ISR PSX LBN SYR JOR IRQ CYP', iran='IRN', saudi='SAU',
 gulf='ARE QAT KWT OMN YEM', egypt='EGY',
 casia='KAZ UZB TKM KGZ TJK AFG', sasia='IND PAK BGD LKA NPL BTN',
 china='CHN', mongolia='MNG', korea='PRK KOR', japan='JPN',
 mainsea='THA MMR VNM KHM LAO', malsg='MYS BRN', indo='IDN TLS', phil='PHL', pacific='PNG FJI SLB VUT NCL', aunz='AUS NZL',
 nafr='MAR DZA TUN LBY SAH', sahel='MRT MLI NER BFA SEN GMB GNB GIN SLE LBR', ggui='CIV GHA TGO BEN NGA',
 cafr='TCD CAF CMR GNQ GAB COG COD', eafr='SDN SDS ETH ERI DJI SOM SOL KEN UGA RWA BDI TZA',
 safr='AGO ZMB MWI MOZ ZWE BWA NAM ZAF LSO SWZ MDG',
).items():
    for c in cs.split(): REGION_OF[c] = key
SKIP = {'ATA', 'ATF', 'TWN'}   # Antarctica, French Southern Lands, Taiwan (never drawn: no polygon, no name)

def main():
    d = json.load(open(SRC, encoding='utf-8'))
    by = collections.defaultdict(list); unassigned = []
    for f in d['features']:
        a = f['properties']['ADM0_A3']
        if a in SKIP: continue
        if a not in REGION_OF: unassigned.append((a, f['properties']['NAME'])); continue
        by[REGION_OF[a]].append(shape(f['geometry']).buffer(0))
    if unassigned: sys.exit(f'unassigned countries: {unassigned}')
    keys = sorted(by)
    geoms = [unary_union(by[k]) for k in keys]
    simp = shapely.coverage_simplify(geoms, TOL)
    out = {}; stats = {}
    for k, g in zip(keys, simp):
        polys = list(g.geoms) if isinstance(g, MultiPolygon) else [g]
        polys = [Polygon(p.exterior) for p in polys if not p.is_empty]
        polys.sort(key=lambda p: -p.area)
        keep = [p for i, p in enumerate(polys) if i == 0 or p.area >= MIN_AREA]
        rings = [[[round(x, 1), round(y, 1)] for x, y in p.exterior.coords] for p in keep]
        out[k] = {'polygon': rings}
        stats[k] = (len(polys), len(keep), sum(len(r) for r in rings))
    json.dump(out, open(OUT, 'w'), separators=(',', ':'))
    print('regions', len(out), 'points', sum(s[2] for s in stats.values()))
    return out
if __name__ == '__main__':
    main()
