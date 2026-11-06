"""G11m / G11n: writes the calibrated numbers into data/ (run from the repository root: python -I tool/sim/apply_g11m_calibration.py).
All numbers come from docs/G11M_CALIBRATION.md (bot_smart is the reference); the file only carries them to the data files."""
import io, re, json

AUT = {'chat': 0.7812, 'finance': 1.0391, 'swarm': 1.1594, 'military': 1.4, 'research': 1.125, 'network': 0.9875}
NORMAL = {'chat': 1.0125, 'finance': 0.97, 'swarm': 1.0047, 'military': 0.9703, 'research': 0.9531, 'network': 0.9359}
HARD = {'chat': 0.9531, 'finance': 0.8844, 'swarm': 0.9531, 'military': 0.8672, 'research': 0.8156, 'network': 0.85}
EXPERT = {'chat': 0.9703, 'finance': 0.8328, 'swarm': 0.9531, 'military': 0.8844, 'research': 0.8328, 'network': 0.8672}
SPREAD = {'chat': 1.7812, 'finance': 2.0656, 'swarm': 2.1469, 'military': 2.5938, 'research': 2.1063, 'network': 1.5375}
# G11p: the per-type knobs of the three levels of the rescuer role (set on bot_smart for hard/expert, on the beginner for normal)
RLEVEL = {
    'rescuerNormalMult': {'chat': 0.97, 'finance': 0.97, 'swarm': 0.97, 'military': 0.97, 'research': 0.97, 'network': 0.97},
    'rescuerHardMult': {'chat': 1.1313, 'finance': 1.0906, 'swarm': 1.0906, 'military': 1.0906, 'research': 1.0906, 'network': 1.0906},
    'rescuerExpertMult': {'chat': 1.1516, 'finance': 1.1516, 'swarm': 1.1313, 'military': 1.1516, 'research': 1.1719, 'network': 1.1109},
}
ESC = {'normal': 0.01, 'hard': 0.012, 'expert': 0.014}
INCOME = {'normal': 1.0, 'hard': 0.975, 'expert': 0.98}
SCALE = {'rogue_ai': {'normal': 0.5, 'hard': 0.3, 'expert': 0.35}, 'rescuer': {'normal': 0.5, 'hard': 0.3, 'expert': 0.35}}
MULT = {'free_rogue': (1.0, 1.0), 'free_rescuer': (1.07, 1.09)}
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
    block = re.sub(r',\s*"normalMult": [0-9.]+', '', block)
    block = re.sub(r',\s*"hardMult": [0-9.]+,\s*"expertMult": [0-9.]+', '', block)
    block = re.sub(r'("autonomyMult": )[0-9.]+', lambda m: m.group(1) + str(AUT[tid]) + ',' + NL + '        "normalMult": ' + str(NORMAL[tid]) + ',' + NL + '        "hardMult": ' + str(HARD[tid]) + ',' + NL + '        "expertMult": ' + str(EXPERT[tid]), block)
    block = re.sub(r',\s*"rescuer(Normal|Hard|Expert)Mult": [0-9.]+', '', block)
    extra = ''.join(',' + NL + '        "%s": %s' % (k, v[tid]) for k, v in RLEVEL.items() if tid in v)
    block = re.sub(r'("rescuerSpreadMult": )[0-9.]+', lambda m: m.group(1) + str(SPREAD[tid]) + extra, block)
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
