"""G11g: one tuning probe of the free-play balance.
Usage: python -I tool/sim/free_tune.py <role> <matches> <difficulties,comma> <bots,comma> <types,comma|all> [--set k=v,k=v]
Prints win % per type for the bots (bot_none / bot_smart ...) in the given difficulties, using `--set` overrides of the data
(scenarioOverrides.free_rogue.cmMult=..., type.swarm.presenceCap=..., fp.free_rescuer.ai_growth_rate=...)."""
import subprocess, sys

role, matches, diffs, bots, types = sys.argv[1:6]
extra = sys.argv[6:]
cmd = ['dart', 'run', 'tool/sim/free.dart', '--role', role, '--matches', matches, '--difficulties', diffs, '--bots', bots]
if types != 'all':
    cmd += ['--types', types]
cmd += extra
line = ' '.join(f'"{c}"' if any(ch in c for ch in ',=;| ') else c for c in cmd)
out = subprocess.run(line, capture_output=True, text=True, encoding='utf-8', shell=True).stdout
rows = {}
for l in out.splitlines():
    p = l.split(',')
    if len(p) >= 10 and p[0] in ('rogue_ai', 'rescuer'):
        rows.setdefault((p[1], p[2]), {})[p[3]] = float(p[4])
dl = diffs.split(',')
print(f'{"bot":10s} {"type":9s} ' + ' '.join(f'{d:>7s}' for d in dl))
for (b, t), r in rows.items():
    print(f'{b:10s} {t:9s} ' + ' '.join(f'{r.get(d, float("nan")):7.1f}' for d in dl))
