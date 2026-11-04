# Adjacency of the table currently in docs/G9C_REGION_TABLE.md (P0). 'L' land, 'S' short sea (<~300 km), 'M' medium sea.
REGIONS = {k: k for k in 'usa canada centam carib mexico greenland uk ger weur0 eeur russia scand turkey china casia mongolia japan korea colven andean argur chile wafr brazil gulf egypt eastmed saudi safr eafr sasia iran thmy vnkl nafr cafr phil indo malsg nz aus pacific'.split()}
EDGES = """
usa-canada L; usa-mexico L; usa-carib S; usa-russia S; mexico-centam L; mexico-carib S; centam-carib S; centam-colven L; carib-colven S
canada-greenland S
uk-weur0 S; uk-ger S; weur0-ger L; weur0-eeur L; weur0-turkey L; weur0-nafr S
ger-eeur L; ger-scand L; eeur-russia L; eeur-scand S; scand-russia L
russia-casia L; russia-china L; russia-mongolia L; russia-korea L; russia-japan S
turkey-eastmed L; turkey-iran L
eastmed-egypt L; eastmed-saudi L; eastmed-iran L; eastmed-gulf L
egypt-saudi S; egypt-nafr L; egypt-eafr L; saudi-gulf L; gulf-iran S; saudi-iran S; gulf-eafr S
iran-casia L; iran-sasia L; casia-china L; casia-sasia L; sasia-china L; sasia-thmy L
china-mongolia L; china-korea L; china-thmy L; china-vnkl L; korea-japan S
thmy-vnkl L; thmy-malsg L; malsg-indo L; malsg-phil S; indo-phil S; indo-pacific L; indo-aus S; aus-pacific S
colven-andean L; colven-brazil L; andean-brazil L; andean-chile L; andean-argur L; brazil-argur L; argur-chile L
nafr-wafr L; nafr-cafr L; nafr-eafr L; wafr-cafr L; cafr-eafr L; cafr-safr L; eafr-safr L
""".replace(';', '\n')
def geo_edges():
    out = set()
    for ln in EDGES.splitlines():
        ln = ln.strip()
        if not ln: continue
        pair, kind = ln.rsplit(' ', 1); a, b = pair.split('-')
        assert a in REGIONS and b in REGIONS, ln
        out.add((frozenset((a, b)), kind))
    return out
