"""G11m: per-type bisection of the strength knob so that bot_smart wins the target share on one difficulty.
Usage: python -I tool/sim/g11m_tune.py <role> <difficulty> <target win %> <seeds,comma> <matches per seed> "<base sets>" [--types a,b]
The knob: rogue_ai -> type.<id>.autonomyMult (higher = easier for the AI), rescuer -> type.<id>.rescuerSpreadMult (higher = harder).
Prints one line per type: <type> <knob value> <pooled win %>. The result is meant for tool/sim/apply_g11m_calibration.py."""
import subprocess, sys, concurrent.futures as cf

role, diff, target, seeds, matches, base = sys.argv[1:7]
target = float(target)
types = ['chat', 'finance', 'swarm', 'military', 'research', 'network']
bot = 'bot_smart'
force_knob = None
smart_opts = ''
for i, a in enumerate(sys.argv[7:]):
    nxt = sys.argv[8 + i] if 8 + i < len(sys.argv) else ''
    if a == '--types':
        types = nxt.split(',')
    if a == '--bot':
        bot = nxt
    if a == '--knob':
        force_knob = nxt
    if a == '--smart':
        smart_opts = nxt
knob = 'autonomyMult' if role == 'rogue_ai' else 'rescuerSpreadMult'
if role == 'rogue_ai' and diff in ('hard', 'expert'):
    knob = diff + 'Mult'  # G11n: the per-type knob of the harder level (data/ai_types.json hardMult / expertMult)
if force_knob:
    knob = force_knob
lo, hi = (0.3, 2.5) if role == 'rogue_ai' else (0.4, 2.6)
# rogue: a higher knob is easier for the AI player; rescuer: a higher spread knob is harder for the rescuer
easier_with_higher = role == 'rogue_ai'


def win(t, value):
    sets = f'{base},type.{t}.{knob}={value:.4f}'

    def one(seed):
        cmd = f'dart run tool/sim/free.dart --role {role} --matches {matches} --difficulties {diff} --bots {bot} --types {t} --seed {seed} --set "{sets}"' + (f' --smart {smart_opts}' if smart_opts else '')
        out = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8', shell=True).stdout
        for l in out.splitlines():
            p = l.split(',')
            if len(p) >= 11 and p[0] in ('rogue_ai', 'rescuer'):
                return float(p[4])
        return float('nan')

    with cf.ThreadPoolExecutor(max_workers=4) as ex:
        res = list(ex.map(one, seeds.split(',')))
    return sum(res) / len(res)


def tune(t):
    a, b = lo, hi
    best = None
    for _ in range(7):
        m = (a + b) / 2
        w = win(t, m)
        if best is None or abs(w - target) < abs(best[1] - target):
            best = (m, w)
        if abs(w - target) < 1.5:
            break
        too_easy = w > target
        # a too-easy game needs a harder knob: lower for the AI role, higher for the rescuer
        if too_easy == easier_with_higher:
            b = m
        else:
            a = m
    return t, best[0], best[1]


with cf.ThreadPoolExecutor(max_workers=3) as ex:
    for t, v, w in ex.map(tune, types):
        print(f'{t} {v:.4f} {w:.1f}', flush=True)
