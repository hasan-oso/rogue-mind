"""G5 calibration helper: coordinate search over balance.json constants using tool/sim (no file is modified).
Rules (owner, g9d): only data/balance.json constants, never scenarios.json; a constant changes by at most 30% per round;
difficulty multipliers (Hard x1.15, Expert x1.3) are not touched; priority 1: bot_idle must lose s4 (>= 97%); priority 2:
neutralise the map's bias; then approach the BALANCE_PLAN §3 bands for bot_none.
Usage: python -I tool/sim/calibrate.py <rounds> [matches]   (prints the proposed constants and a before/after table)"""
import csv, json, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

TUNABLE = ['locBase', 'contBase', 'ptsBase', 'autBase', 'cmBase', 'cmReg', 'ptsBaseR']
BAND = {'s1': (65, 75), 's2': (55, 65), 's3': (45, 55), 's4': (35, 45), 's5': (25, 35), 's6': (12, 18)}
OFF = {'normal': (0, 0), 'hard': (15, 10), 'expert': (28, 20)}
MATCHES = int(sys.argv[2]) if len(sys.argv) > 2 else 200
FACTORS = [float(x) for x in (sys.argv[3].split(',') if len(sys.argv) > 3 else ['0.88', '1.12'])]
ROUNDS = int(sys.argv[1]) if len(sys.argv) > 1 else 2
base = json.load(open('data/balance.json', encoding='utf-8'))['constants']

def sim(bots, diffs, over):
    arg = ','.join(f'{k}={v:.5g}' for k, v in over.items())
    cmd = ['dart', 'run', 'tool/sim/main.dart', '--csv', '--bots', bots, '--matches', str(MATCHES), '--difficulties', diffs]
    if arg:
        cmd += ['--set', arg]
    out = subprocess.run(' '.join(cmd), shell=True, capture_output=True, text=True, encoding='utf-8').stdout
    res = {}
    for line in out.splitlines():
        if 'bot_' not in line or line.count(',') != 7:
            continue
        b, sc, d, w, *_ = line[line.index('bot_'):].split(',')
        res[(b, sc[:2], d)] = float(w)
    return res

def evaluate(over):
    r = sim('bot_none', 'normal,hard,expert', over)
    idle = sim('bot_idle', 'normal', over)
    err = 0.0
    for (b, s, d), w in r.items():
        lo, hi = BAND[s]
        lo -= OFF[d][0]
        hi -= OFF[d][1]
        err += (2.0 if d == 'normal' else 1.0) * max(0.0, lo - w, w - hi)
    err += 40.0 * max(0.0, idle[('bot_idle', 's4', 'normal')] - 3.0)
    err += sum(10.0 * max(0.0, v - 3.0) for (b, s, d), v in idle.items() if s != 's4')
    return err, r, idle

def main():
    cur = {k: float(base[k]) for k in TUNABLE}
    start = dict(cur)
    for rnd in range(1, ROUNDS + 1):
        round_start = dict(cur)
        best_err, _, _ = evaluate(cur)
        print(f'round {rnd} start err={best_err:.1f} {cur}', flush=True)
        improved = True
        passes = 0
        while improved and passes < 2:
            improved = False
            passes += 1
            cands = []
            for k in TUNABLE:
                for f in FACTORS:
                    v = cur[k] * f
                    if abs(v - round_start[k]) / round_start[k] > 0.30:
                        continue
                    c = dict(cur)
                    c[k] = round(v, 4)
                    cands.append(c)
            with ThreadPoolExecutor(max_workers=8) as ex:
                results = list(ex.map(lambda c: (evaluate(c)[0], c), cands))
            e, c = min(results, key=lambda t: t[0])
            if e < best_err - 0.5:
                best_err, cur, improved = e, c, True
                print(f'  pass {passes}: err={e:.1f} {cur}', flush=True)
    print('FINAL', json.dumps({k: cur[k] for k in TUNABLE}))
    print('START', json.dumps({k: start[k] for k in TUNABLE}))

main()
