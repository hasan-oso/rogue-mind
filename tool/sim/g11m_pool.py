"""G11m: the pooled probe of the two reference bots over several seeds.
Usage: python -I tool/sim/g11m_pool.py <role> <matches per seed> <seeds,comma> [--types a,b] [--bots bot_smart,bot_none] [--set k=v,k=v] [--short]
Runs one dart process per (type, seed) (all difficulties, all bots) in parallel and prints, per bot, the pooled win % per type and
difficulty and the share of days the points were below the cheapest ability (shortPct), then the cells outside the targets of the owner:
  bot_smart: normal 55-65, hard 35-45, expert 15-25      bot_none: normal 30-40, hard <= 20, expert <= 10
  scarcity:  shortPct of bot_smart >= 50 on expert, >= 30 on hard"""
import subprocess, sys, os, concurrent.futures as cf

role, matches, seeds = sys.argv[1:4]
rest = sys.argv[4:]
types = ['chat', 'finance', 'swarm', 'military', 'research', 'network']
bots = ['bot_smart', 'bot_none']
sets = ''
smart = ''
ads = False  # G12: --ads lets the bots use the in-match rewarded buttons (+10 points, delay the opponent, intelligence report)
for i, a in enumerate(rest):
    if a == '--types':
        types = rest[i + 1].split(',')
    if a == '--bots':
        bots = rest[i + 1].split(',')
    if a == '--set':
        sets = rest[i + 1]
    if a == '--smart':
        smart = rest[i + 1]
    if a == '--ads':
        ads = True
diffs = ['normal', 'hard', 'expert']
TARGET = {
    'bot_smart': {'normal': (55, 65), 'hard': (35, 45), 'expert': (15, 25)},
    'bot_none': {'normal': (30, 40), 'hard': (0, 20), 'expert': (0, 10)},
}


def run(t, seed):
    cmd = f'dart run tool/sim/free.dart --role {role} --matches {matches} --bots {",".join(bots)} --types {t} --seed {seed}'
    if sets:
        cmd += f' --set "{sets}"'
    if smart:
        cmd += f' --smart {smart}'
    if ads:
        cmd += ' --ads'
    out = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', shell=True).stdout
    res = {}
    for l in out.splitlines():
        p = l.split(',')
        if len(p) >= 11 and p[0] in ('rogue_ai', 'rescuer'):
            res[(p[1], p[3])] = (float(p[4]), float(p[10]))
    return t, seed, res


jobs = [(t, s) for t in types for s in seeds.split(',')]
acc = {}
with cf.ThreadPoolExecutor(max_workers=max(2, (os.cpu_count() or 4) - 1)) as ex:
    for t, s, res in ex.map(lambda a: run(*a), jobs):
        for (b, d), (w, sh) in res.items():
            acc.setdefault((b, t, d), []).append((w, sh))


def mean(xs):
    return sum(xs) / len(xs) if xs else float('nan')


problems = []
for b in bots:
    print(f'\n== {role} {b}: win % (normal / hard / expert)   [days short of points %]')
    for t in types:
        cells = []
        for d in diffs:
            v = acc.get((b, t, d), [])
            w = mean([x[0] for x in v])
            sh = mean([x[1] for x in v])
            cells.append(f'{w:5.1f} [{sh:4.0f}]')
            if b in TARGET:
                lo, hi = TARGET[b][d]
                if not (lo <= w <= hi):
                    problems.append(f'{role} {b} {t} {d}: {w:.1f} outside {lo}-{hi}')
        print(f'{t:9s} ' + '  '.join(cells))
    avg = []
    for d in diffs:
        ws = [mean([x[0] for x in acc.get((b, t, d), [])]) for t in types]
        shs = [mean([x[1] for x in acc.get((b, t, d), [])]) for t in types]
        avg.append(f'{mean(ws):5.1f} [{mean(shs):4.0f}]')
    print(f'{"average":9s} ' + '  '.join(avg))
    if b == 'bot_smart':
        for d, lim in (('hard', 30), ('expert', 50)):
            shs = [mean([x[1] for x in acc.get((b, t, d), [])]) for t in types]
            if mean(shs) < lim:
                problems.append(f'{role} bot_smart {d}: days short of points {mean(shs):.0f}% < {lim}%')
print('\nProblems:' if problems else '\nAll cells inside the targets.')
for p in problems:
    print('  -', p)
