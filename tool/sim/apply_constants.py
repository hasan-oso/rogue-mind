"""Applies balance constants to data/balance.json in place (text edit, formatting preserved).
Usage: python -I tool/sim/apply_constants.py '{"autBase": 0.697, "locBase": 1.232}'"""
import json, re, sys
p = 'data/balance.json'
s = open(p, encoding='utf-8', newline='').read()
for k, v in json.loads(sys.argv[1]).items():
    s, n = re.subn(r'("%s"\s*:\s*)[0-9.]+' % re.escape(k), lambda m: m.group(1) + repr(float(v)), s, count=1)
    assert n == 1, k
open(p, 'w', encoding='utf-8', newline='').write(s)
print('applied', sys.argv[1])
