"""G11i: scans one knob of the free-play balance, per type, at Normal (bot_none), in parallel.
Usage: python -I tool/sim/calib_scan.py <role> <matches> <key-template with {t}> <v1,v2,...> [--types a,b] [--diffs normal,hard,expert]
Example: python -I tool/sim/calib_scan.py rogue_ai 100 type.{t}.autonomyMult 0.8,1.0,1.2
Prints the win % of bot_none for each type and each value (the key template gets the type id)."""
import subprocess, sys, concurrent.futures as cf

role, matches, template, values = sys.argv[1:5]
types = ['chat', 'finance', 'swarm', 'military', 'research', 'network']
diffs = 'normal'
base = ''
rest = sys.argv[5:]
for i, a in enumerate(rest):
    if a == '--types':
        types = rest[i + 1].split(',')
    if a == '--diffs':
        diffs = rest[i + 1]
    if a == '--base':
        base = rest[i + 1] + ','  # fixed settings (k=v,k=v) applied under the scanned one
vals = values.split(',')


def run(t, v):
    key = template.format(t=t)
    cmd = f'dart run tool/sim/free.dart --role {role} --matches {matches} --difficulties {diffs} --bots bot_none --types {t} --set "{base}{key}={v}"'
    out = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', shell=True).stdout
    res = {}
    for l in out.splitlines():
        p = l.split(',')
        if len(p) >= 10 and p[0] in ('rogue_ai', 'rescuer'):
            res[p[3]] = float(p[4])
    return t, v, res


jobs = [(t, v) for t in types for v in vals]
results = {}
with cf.ThreadPoolExecutor(max_workers=6) as ex:
    for t, v, res in ex.map(lambda a: run(*a), jobs):
        results[(t, v)] = res
print(f'{"type":9s} ' + ' '.join(f'{v:>14s}' for v in vals))
for t in types:
    print(f'{t:9s} ' + ' '.join('/'.join(f'{results[(t, v)].get(d, float("nan")):4.0f}' for d in diffs.split(',')).rjust(14) for v in vals))
