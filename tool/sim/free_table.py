"""G11g: prints the free-play matrix of tool/sim/free.dart as a compact table and checks it against the targets.
Usage: python -I tool/sim/free_table.py <csv> [<csv> ...]    (one csv per role)
Targets (D101, decided automatically from docs/BALANCE_PLAN.md section 3):
  bot_idle  <= 3% everywhere (the game is not automatic)
  bot_none  Normal 40-65% for every type (an ordinary player wins about half)
  bot_smart >= bot_none + 8 points (skill matters)
  Hard      bot_none 8-17 points under Normal; Expert 17-31 under Normal (10-15 and 20-28 with a 3 point margin)
  spread    no type further than 15 points from the mean of the six at bot_none Normal
"""
import csv, sys
from collections import defaultdict

rows = []
for p in sys.argv[1:]:
    text = open(p, encoding='utf-8').read()
    text = text[text.index('role,bot,type'):]  # `dart run` may print "Running build hooks..." in front of the header
    rows += [r for r in csv.DictReader(text.splitlines()) if r.get('role') in ('rogue_ai', 'rescuer')]

cells = {(r['role'], r['bot'], r['type'], r['difficulty']): float(r['winPct']) for r in rows}
days = {(r['role'], r['bot'], r['type'], r['difficulty']): float(r['avgWinDay']) for r in rows}
roles = sorted({k[0] for k in cells})
types = ['chat', 'finance', 'swarm', 'military', 'research', 'network']
bots = ['bot_idle', 'bot_none', 'bot_none20', 'bot_smart', 'bot_greedy']
problems = []

for role in roles:
    print(f'\n=== {role}: win % (Normal / Hard / Expert) ===')
    print(f'{"bot":11s}' + ''.join(f'{t:>20s}' for t in types))
    for b in bots:
        line = f'{b:11s}'
        for t in types:
            n, h, e = (cells.get((role, b, t, d)) for d in ('normal', 'hard', 'expert'))
            line += f'{n:6.1f}/{h:5.1f}/{e:5.1f}  ' if n is not None else f'{"-":>20s}'
        print(line)
    # checks
    for t in types:
        idle = [cells.get((role, 'bot_idle', t, d)) for d in ('normal', 'hard', 'expert')]
        if any(v is not None and v > 3.0 for v in idle):
            problems.append(f'{role} {t}: bot_idle {idle} > 3%')
        n = cells.get((role, 'bot_none', t, 'normal'))
        h = cells.get((role, 'bot_none', t, 'hard'))
        e = cells.get((role, 'bot_none', t, 'expert'))
        s = cells.get((role, 'bot_smart', t, 'normal'))
        if n is not None and not (40 <= n <= 65):
            problems.append(f'{role} {t}: bot_none Normal {n} outside 40-65')
        if n is not None and h is not None and not (8 <= n - h <= 17) and n > 17:
            problems.append(f'{role} {t}: Hard drop {n - h:.1f} outside 8-17')
        if n is not None and e is not None and not (17 <= n - e <= 31) and n > 31:
            problems.append(f'{role} {t}: Expert drop {n - e:.1f} outside 17-31')
        if n is not None and s is not None and s < n + 8:
            problems.append(f'{role} {t}: smart {s} < none {n} + 8')
    ns = [cells[(role, 'bot_none', t, 'normal')] for t in types if (role, 'bot_none', t, 'normal') in cells]
    if ns:
        mean = sum(ns) / len(ns)
        for t in types:
            v = cells.get((role, 'bot_none', t, 'normal'))
            if v is not None and abs(v - mean) > 15:
                problems.append(f'{role} {t}: {v} is {v - mean:+.1f} from the mean {mean:.1f}')

print('\nProblems:' if problems else '\nAll targets met.')
for p in problems:
    print('  -', p)
