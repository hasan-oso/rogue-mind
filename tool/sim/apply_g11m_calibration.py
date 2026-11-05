"""G11m / G11n: writes the calibrated numbers into data/ (run from the repository root: python -I tool/sim/apply_g11m_calibration.py).
All numbers come from docs/G11M_CALIBRATION.md (bot_smart is the reference); the file only carries them to the data files."""
import io, re, json

AUT = {'chat': 0.9016, 'finance': 0.9703, 'swarm': 1.1938, 'military': 0.9187, 'research': 0.85, 'network': 0.675}
HARD = {'chat': 0.9703, 'finance': 0.9875, 'swarm': 0.9875, 'military': 1.0047, 'research': 0.9875, 'network': 1.0047}
EXPERT = {'chat': 0.9875, 'finance': 0.9875, 'swarm': 1.0047, 'military': 1.0391, 'research': 0.9875, 'network': 1.0219}
SPREAD = {'chat': 1.3109, 'finance': 1.3969, 'swarm': 1.2594, 'military': 1.7406, 'research': 1.3969, 'network': 1.0703}
ESC = {'normal': 0.01, 'hard': 0.012, 'expert': 0.014}
INCOME = {'normal': 1.0, 'hard': 0.975, 'expert': 0.98}
SCALE = {'rogue_ai': {'normal': 0.5, 'hard': 0.3, 'expert': 0.35}, 'rescuer': {'normal': 0.5, 'hard': 0.3, 'expert': 0.35}}
MULT = {'free_rogue': (1.0, 1.0), 'free_rescuer': (1.38, 1.4)}
NL = chr(10)
CR = chr(13)


def rd(p):
    t = io.open(p, encoding='utf-8', newline='').read()
    return t.replace(CR + NL, NL), (CR + NL if CR + NL in t else NL)


def wr(p, t, nl):
    io.open(p, 'w', encoding='utf-8', newline='').write(t.replace(NL, nl))


# ai_types.json: the per-type knobs (text edits keep the file's layout)
p = 'data/ai_types.json'
t, nl = rd(p)
for tid in AUT:
    start = t.index('"id": "%s"' % tid)
    end = t.find('"id": "', start + 10)
    end = len(t) if end < 0 else end
    block = t[start:end]
    block = re.sub(r',\s*"hardMult": [0-9.]+,\s*"expertMult": [0-9.]+', '', block)
    block = re.sub(r'("autonomyMult": )[0-9.]+', lambda m: m.group(1) + str(AUT[tid]) + ',' + NL + '        "hardMult": ' + str(HARD[tid]) + ',' + NL + '        "expertMult": ' + str(EXPERT[tid]), block)
    block = re.sub(r'("rescuerSpreadMult": )[0-9.]+', lambda m: m.group(1) + str(SPREAD[tid]), block)
    t = t[:start] + block + t[end:]
wr(p, t, nl)

# balance.json: scarcity and the difficulty multipliers of the two free scenarios
p = 'data/balance.json'
t, nl = rd(p)
t = re.sub(r'"priceEscalationPerOwned": \{[^}]*\}', '"priceEscalationPerOwned": { "normal": %s, "hard": %s, "expert": %s }' % (ESC['normal'], ESC['hard'], ESC['expert']), t)
t = re.sub(r'"incomeByDifficulty": \{[^}]*\}', '"incomeByDifficulty": { "normal": %s, "hard": %s, "expert": %s }' % (INCOME['normal'], INCOME['hard'], INCOME['expert']), t)
for sc, (h, e) in MULT.items():
    i = t.index('"%s": {' % sc)
    j = t.index('}', i)
    block = t[i:j]
    block = re.sub(r'("difficultyHardMult": )[0-9.]+', lambda m: m.group(1) + str(h), block)
    block = re.sub(r'("difficultyExpertMult": )[0-9.]+', lambda m: m.group(1) + str(e), block)
    t = t[:i] + block + t[j:]
wr(p, t, nl)

# free_strikes.json: the scale by role and difficulty
p = 'data/free_strikes.json'
t, nl = rd(p)
vals = tuple(SCALE[r][d] for r in ('rogue_ai', 'rescuer') for d in ('normal', 'hard', 'expert'))
new = '"scale": {' + NL + '    "rogue_ai": { "normal": %s, "hard": %s, "expert": %s },' % vals[:3] + NL + '    "rescuer": { "normal": %s, "hard": %s, "expert": %s }' % vals[3:] + NL + '  }'
t = re.sub(r'"scale": \{.*?\}\s*\}', lambda m: new, t, count=1, flags=re.S)
wr(p, t, nl)
for f in ('data/ai_types.json', 'data/balance.json', 'data/free_strikes.json'):
    json.load(io.open(f, encoding='utf-8'))
print('ok')
