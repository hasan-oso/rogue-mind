import json, random, sys, math, multiprocessing as mp, importlib
sys.path.insert(0, 'tool/geo')
S = 'tool/geo/'
def setup(modname):
    m = importlib.import_module(modname)
    g = json.load(open(S + 'graph.json'))
    hexE = [tuple(e) for e in g['hex']]; linkE = [tuple(e) for e in g['link']]
    ids = sorted({x for e in hexE + linkE for x in e})
    kind = {e: k for e, k in m.geo_edges()}
    return m, hexE, linkE, ids, kind
def run(args):
    seed, iters, modname, mw = args
    m, hexE, linkE, ids, kind = setup(modname)
    geo = list(m.REGIONS)
    def pen(a, b, hexedge):
        k = kind.get(frozenset((a, b)))
        if k is None: return 10 if hexedge else 1.0
        if k == 'M': return mw
        return 0
    from compat import COMPAT
    rg = json.load(open('data/regions.json', encoding='utf-8'))
    tags = {r['id']: r['tags'] for r in rg['regions']}
    def tagcost(i, region): return 0.35 * sum(1 for t in tags[i] if t not in COMPAT[region])
    def cost(a): return (sum(pen(a[x], a[y], True) for x, y in hexE) + sum(pen(a[x], a[y], False) for x, y in linkE)
                         + sum(tagcost(i, a[i]) for i in ids))
    rnd = random.Random(seed); perm = geo[:]; rnd.shuffle(perm)
    a = dict(zip(ids, perm)); c = cost(a); T = 2.0; bc, ba = c, dict(a)
    for it in range(iters):
        x, y = rnd.sample(ids, 2); a[x], a[y] = a[y], a[x]; c2 = cost(a)
        if c2 <= c or rnd.random() < math.exp((c - c2) / T):
            c = c2
            if c < bc: bc, ba = c, dict(a)
        else: a[x], a[y] = a[y], a[x]
        T = max(0.1, T * (1 - 4.0 / iters))
    return bc, ba
def tags_of(i):
    rg = json.load(open('data/regions.json', encoding='utf-8'))
    return {r['id']: r['tags'] for r in rg['regions']}[i]
def compat():
    from compat import COMPAT
    return COMPAT
def report(modname, a):
    m, hexE, linkE, ids, kind = setup(modname)
    def st(x, y):
        k = kind.get(frozenset((a[x], a[y])), 'X'); return k
    hx = [(x, y, st(x, y)) for x, y in hexE]; lk = [(x, y, st(x, y)) for x, y in linkE]
    return {'hexX': sum(1 for *_, k in hx if k == 'X'), 'hexM': sum(1 for *_, k in hx if k == 'M'), 'hexS': sum(1 for *_, k in hx if k == 'S'),
            'linkX': sum(1 for *_, k in lk if k == 'X'), 'linkM': sum(1 for *_, k in lk if k == 'M'),
            'tagMismatch': sum(1 for i in ids for t in tags_of(i) if t not in compat()[a[i]])}
if __name__ == '__main__':
    modname, n, iters, mw = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), float(sys.argv[4])
    with mp.Pool() as p: res = p.map(run, [(s, iters, modname, mw) for s in range(n)])
    res.sort(key=lambda r: r[0])
    print([ (round(r[0],1), report(modname, r[1])) for r in res[:4]])
    json.dump(res[0][1], open(S + 'assign_' + modname + '.json', 'w'))
