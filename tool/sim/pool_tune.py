"""G11i: one tuning probe pooled over several seeds (the win rate of a single seed moves by 5-10 points between seeds).
Usage: python -I tool/sim/pool_tune.py <role> <matches per seed> <seeds,comma> <difficulties,comma> [--types a,b] [--set k=v,k=v]
Runs bot_none for every type and seed in parallel and prints the pooled win % of each type in each difficulty."""
import subprocess, sys, concurrent.futures as cf

role, matches, seeds, diffs = sys.argv[1:5]
rest = sys.argv[5:]
types = ['chat', 'finance', 'swarm', 'military', 'research', 'network']
sets = ''
for i, a in enumerate(rest):
    if a == '--types':
        types = rest[i + 1].split(',')
    if a == '--set':
        sets = rest[i + 1]
dl = diffs.split(',')


def run(t, seed):
    cmd = f'dart run tool/sim/free.dart --role {role} --matches {matches} --difficulties {diffs} --bots bot_none --types {t} --seed {seed}'
    if sets:
        cmd += f' --set "{sets}"'
    out = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', shell=True).stdout
    res = {}
    for l in out.splitlines():
        p = l.split(',')
        if len(p) >= 10 and p[0] in ('rogue_ai', 'rescuer'):
            res[p[3]] = float(p[4])
    return t, seed, res


jobs = [(t, s) for t in types for s in seeds.split(',')]
acc = {}
with cf.ThreadPoolExecutor(max_workers=6) as ex:
    for t, s, res in ex.map(lambda a: run(*a), jobs):
        for d, v in res.items():
            acc.setdefault((t, d), []).append(v)
print(f'{"type":9s} ' + ' '.join(f'{d:>8s}' for d in dl))
for t in types:
    print(f'{t:9s} ' + ' '.join(f'{sum(acc.get((t, d), [float("nan")])) / max(1, len(acc.get((t, d), []))):8.1f}' for d in dl))
