"""G11g: prints the free-play matrix of tool/sim/free.dart as a compact table and checks it against the targets.
Usage: python -I tool/sim/free_table.py <csv> [<csv> ...]    (one csv per role)
Targets (D101, decided automatically from docs/BALANCE_PLAN.md section 3):
  bot_idle  <= 3% everywhere (the game is not automatic)
  bot_none  Normal 50-60% for every type (an ordinary player wins about half)  [G11i, owner]
  Hard      bot_none 30-40 %; Expert 15-25 %                                   [G11i, owner]
  bot_smart >= bot_none + 8 points (skill matters)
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
        if n is not None and not (50 <= n <= 60):
            problems.append(f'{role} {t}: bot_none Normal {n} outside 50-60')
        if h is not None and not (30 <= h <= 40):
            problems.append(f'{role} {t}: bot_none Hard {h} outside 30-40')
        if e is not None and not (15 <= e <= 25):
            problems.append(f'{role} {t}: bot_none Expert {e} outside 15-25')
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
