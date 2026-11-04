# Partition P2: six real "fans" (hub + 5 chained neighbours) matching the six 3x2 hex clusters,
# plus six free regions. 'L' land border, 'S' short sea crossing.
REGIONS = {
 'brazil':'Brazil','venz':'Venezuela & Guyana','colec':'Colombia & Ecuador','peru':'Peru','bolpar':'Bolivia & Paraguay','sc':'Argentina, Chile & Uruguay',
 'ger':'Germany & Central Europe','uk':'UK & Ireland','weur':'France & Iberia','seur':'Italy & Greece','eeur':'Eastern Europe','nordic':'Nordic Countries',
 'mashriq':'Levant & Iraq','turkey':'Turkey','iran':'Iran','gulf':'Gulf States & Yemen','saudi':'Saudi Arabia','egypt':'Egypt',
 'china':'China','korea':'Korean Peninsula','russia':'Russia','casia':'Central Asia','sasia':'South Asia','mainsea':'Mainland Southeast Asia',
 'cafr':'Central Africa','ggui':'Nigeria & Gulf of Guinea','sahel':'West Africa & Sahel','nafr':'North Africa','eafr':'East Africa','safr':'Southern Africa',
 'usa':'USA','canada':'Canada','mexico':'Mexico','centam':'Central America','carib':'Caribbean','japan':'Japan','mongolia':'Mongolia',
 'malsg':'Malaysia & Singapore','indo':'Indonesia','phil':'Philippines','aunz':'Australia & New Zealand','pacific':'Papua & Pacific Islands',
}
EDGES = """
saudi-iran S; gulf-sasia M; japan-china M; turkey-egypt M; phil-china M; canada-russia M
brazil-venz L; brazil-colec L; brazil-peru L; brazil-bolpar L; brazil-sc L
venz-colec L; colec-peru L; peru-bolpar L; bolpar-sc L; peru-sc L
venz-carib S; colec-carib S; colec-centam L
usa-canada L; usa-mexico L; usa-carib S; usa-russia S
mexico-centam L; mexico-carib S; centam-carib S; canada-nordic S
uk-weur S; uk-ger S; weur-ger L; weur-seur L; weur-nafr S
ger-seur L; ger-eeur L; ger-nordic L; seur-eeur L; seur-turkey L; seur-nafr S
eeur-russia L; eeur-nordic S; eeur-turkey L; nordic-russia L
turkey-mashriq L; turkey-iran L
mashriq-egypt L; mashriq-saudi L; mashriq-iran L; mashriq-gulf L
egypt-saudi S; egypt-nafr L; egypt-eafr L; saudi-gulf L; gulf-iran S; gulf-eafr S; saudi-eafr S
iran-casia L; iran-sasia L; casia-russia L; casia-china L; casia-sasia L
china-russia L; china-mongolia L; china-korea L; china-sasia L; china-mainsea L; sasia-mainsea L
russia-mongolia L; russia-korea L; russia-japan S; korea-japan S
mainsea-malsg L; malsg-indo L; malsg-phil S; indo-phil S; indo-pacific L; indo-aunz S; aunz-pacific S
nafr-sahel L; nafr-cafr L; nafr-eafr L; sahel-ggui L; sahel-cafr L; ggui-cafr L; cafr-eafr L; cafr-safr L; eafr-safr L
""".replace(';', '\n')
def geo_edges():
    out = set()
    for ln in EDGES.splitlines():
        ln = ln.strip()
        if not ln: continue
        pair, kind = ln.rsplit(' ', 1)
        a, b = pair.split('-')
        assert a in REGIONS and b in REGIONS, ln
        out.add((frozenset((a, b)), kind))
    return out
