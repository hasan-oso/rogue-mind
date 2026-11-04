"""Rebuilds tool/geo/graph.json from data/regions.json: hex neighbours (odd-q, from col/row) and the extra links."""
import json
rg = json.load(open('data/regions.json', encoding='utf-8'))
pos = {(r['col'], r['row']): r['id'] for r in rg['regions']}
hexE = set()
for r in rg['regions']:
    c, row = r['col'], r['row']
    ns = ([(c-1,row-1),(c+1,row-1),(c-1,row),(c+1,row),(c,row-1),(c,row+1)] if c % 2 == 0
          else [(c-1,row),(c+1,row),(c-1,row+1),(c+1,row+1),(c,row-1),(c,row+1)])
    for n in ns:
        if n in pos: hexE.add(frozenset((r['id'], pos[n])))
json.dump({'hex': sorted(sorted(e) for e in hexE), 'link': [sorted((l['a'], l['b'])) for l in rg['links']]},
          open('tool/geo/graph.json', 'w'))
print(len(hexE), 'hex edges,', len(rg['links']), 'links')
