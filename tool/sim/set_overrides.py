"""g9f: writes scenarioOverrides / difficultyScope into data/balance.json (the only file touched), keeping CRLF and
4-space indent. Usage: python -I tool/sim/set_overrides.py s1=opp:1.0,loc:1.0,cm:0.55 s6=loc:2,cm:0.5,opp:0.45
       python -I tool/sim/set_overrides.py --scope "rescuer=ai_growth_rate|cost;rogue_ai=cost" """
import json, sys

IDS = {'s1': 's1_first_signal', 's2': 's2_open_weights', 's3': 's3_brownout', 's4': 's4_silent_partner',
       's5': 's5_broken_trust', 's6': 's6_the_leap'}
KEY = {'opp': 'opponentPowerMult', 'loc': 'locMult', 'cm': 'cmMult'}
path = 'data/balance.json'
d = json.loads(open(path, 'rb').read().decode('utf-8'))
args = sys.argv[1:]
while args:
    a = args.pop(0)
    if a == '--scope':
        for part in args.pop(0).split(';'):
            role, vals = part.split('=')
            d['difficultyScope'][role] = [v for v in vals.split('|') if v]
        continue
    sid, vals = a.split('=')
    for kv in vals.split(','):
        k, v = kv.split(':')
        d['scenarioOverrides'][IDS[sid]][KEY[k]] = float(v)
out = json.dumps(d, indent=4, ensure_ascii=False).replace('"randomEventChanceStarved": 0.2,', '"randomEventChanceStarved": 0.20,')
open(path, 'wb').write(out.replace('\n', '\r\n').encode('utf-8'))
print('ok')
