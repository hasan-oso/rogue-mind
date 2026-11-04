"""g9f: one sim run printed as a compact matrix (shell-safe for scope strings containing '|').
Usage: python -I tool/sim/matrix.py <bots,comma> <matches> <only,comma|-> [extra main.dart args ...]"""
import subprocess, sys
bots, matches, only = sys.argv[1:4]
cmd = ['dart', 'run', 'tool/sim/main.dart', '--csv', '--bots', bots, '--matches', matches, '--difficulties', 'normal,hard,expert']
if only != '-':
    cmd += ['--only', only]
cmd += sys.argv[4:]
line = ' '.join(f'"{c}"' if any(ch in c for ch in ';|= ') else c for c in cmd)
out = subprocess.run(line, capture_output=True, text=True, encoding='utf-8', shell=True).stdout
rows = {}
for l in out.splitlines():
    if 'bot_' in l and l.count(',') == 7:
        b, sc, d, w, *_ = l[l.index('bot_'):].split(',')
        rows.setdefault((b, sc[:2]), {})[d] = float(w)
for (b, s), r in rows.items():
    n, h, e = r['normal'], r['hard'], r['expert']
    print(f'{b:10s} {s}: N {n:5.1f} | H {h:5.1f} (-{n-h:4.1f}) | E {e:5.1f} (-{n-e:4.1f})')
