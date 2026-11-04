"""Renders the sim CSV as win-rate tables against docs/BALANCE_PLAN.md §3 targets.
Usage: python -I tool/sim/report.py file.csv [--normal]"""
import csv, sys, collections
T_NONE = {'s1': (65, 75), 's2': (55, 65), 's3': (45, 55), 's4': (35, 45), 's5': (25, 35), 's6': (12, 18)}
lines = [l[l.index('bot_'):] for l in open(sys.argv[1], encoding='utf-8') if 'bot_' in l and l.count(',') == 7]
rows = list(csv.reader(lines))
res = {}
for b, sc, d, w, days, wd, pk, pts in rows:
    res[(b, sc[:2], d)] = (float(w), float(days), float(wd))
bots = sorted({k[0] for k in res})
diffs = [d for d in ('normal', 'hard', 'expert') if any(k[2] == d for k in res)]
print('| scenario | difficulty | ' + ' | '.join(bots) + ' | target none | verdict |')
print('|---|---|' + '---|' * len(bots) + '---|---|')
for s in ('s1', 's2', 's3', 's4', 's5', 's6'):
    for d in diffs:
        cells = []
        for b in bots:
            v = res.get((b, s, d))
            cells.append(f'{v[0]:.1f}' if v else '-')
        lo, hi = T_NONE[s]
        tgt = f'{lo}-{hi}' if d == 'normal' else {'hard': f'{lo-15}..{hi-10}', 'expert': f'{lo-28}..{hi-20}'}[d]
        n = res.get(('bot_none', s, d))
        idle = res.get(('bot_idle', s, d))
        verdict = ''
        if n and d == 'normal':
            verdict = 'ok' if lo <= n[0] <= hi else ('too easy' if n[0] > hi else 'too hard')
        if idle and idle[0] > 3.0:
            verdict += (' | ' if verdict else '') + f'idle wins {idle[0]:.1f}%'
        print(f'| {s} | {d} | ' + ' | '.join(cells) + f' | {tgt if d == "normal" else tgt} | {verdict} |')
