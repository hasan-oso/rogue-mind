"""g9f sweep helper: win rate of one bot on one scenario for a grid of balance.json overrides (no file is modified).
Usage: python -I tool/sim/sweep.py <scenario-prefix s1..s6> <bot> <difficulties,comma> <matches> key=v1,v2 [key=...]
Keys are dotted paths as accepted by tool/sim/main.dart --set (scenarioOverrides.<id>.locMult, ...) or constants.
Prints one line per grid point:  key=value ...  ->  difficulty: win% (peak threat)."""
import itertools, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

IDS = {'s1': 's1_first_signal', 's2': 's2_open_weights', 's3': 's3_brownout', 's4': 's4_silent_partner',
       's5': 's5_broken_trust', 's6': 's6_the_leap'}

def run(scn, bot, diffs, matches, assign, extra):
    arg = ','.join(f'{k}={v}' for k, v in assign)
    cmd = ['dart', 'run', 'tool/sim/main.dart', '--csv', '--bots', bot, '--matches', str(matches),
           '--difficulties', diffs]
    if arg:
        cmd += ['--set', arg]
    cmd += extra
    line = ' '.join(f'"{c}"' if any(ch in c for ch in ';|= ') else c for c in cmd)
    out = subprocess.run(line, capture_output=True, text=True, encoding='utf-8', shell=True).stdout
    res = {}
    for line in out.splitlines():
        if 'bot_' not in line or line.count(',') != 7:
            continue
        b, sc, d, w, days, wd, pk, pts = line[line.index('bot_'):].split(',')
        if sc.startswith(scn):
            res[d] = (float(w), float(pk))
    return res

def main():
    scn, bot, diffs, matches = sys.argv[1], sys.argv[2], sys.argv[3], int(sys.argv[4])
    grid = []
    extra = []
    for a in sys.argv[5:]:
        if a.startswith('--'):
            extra.append(a)
            continue
        if a.startswith('+'):  # extra raw argument value following a flag
            extra.append(a[1:])
            continue
        k, vs = a.split('=', 1)
        grid.append([(k.replace('@', IDS[scn]), v) for v in vs.split(',')])
    points = list(itertools.product(*grid)) if grid else [()]
    with ThreadPoolExecutor(max_workers=6) as ex:
        results = list(ex.map(lambda p: run(scn, bot, diffs, matches, p, extra), points))
    for p, r in zip(points, results):
        label = ' '.join(f'{k.split(".")[-1]}={v}' for k, v in p)
        cells = ' | '.join(f'{d}: {w:.0f}% ({pk:.0f})' for d, (w, pk) in r.items())
        print(f'{label:40s} -> {cells}', flush=True)

main()
