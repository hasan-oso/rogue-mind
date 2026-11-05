"""G11m: writes the calibrated numbers into data/ (run from the repository root: python -I tool/sim/apply_g11m_calibration.py).
All numbers come from docs/G11M_CALIBRATION.md (bot_smart is the reference now); the file only carries them to the data files."""
import io, re, json

AUT = {'chat': 0.9016, 'finance': 0.9703, 'swarm': 1.1938, 'military': 0.9187, 'research': 0.85, 'network': 0.675}
SPREAD = {'chat': 1.3109, 'finance': 1.3969, 'swarm': 1.2594, 'military': 1.7406, 'research': 1.3969, 'network': 1.0703}
ESC = {'normal': 0.01, 'hard': 0.012, 'expert': 0.014}
INCOME = {'normal': 1.0, 'hard': 0.975, 'expert': 0.98}
SCALE = {'normal': 0.5, 'hard': 0.3, 'expert': 0.35}
MULT = {'free_rogue': (1.0, 1.0), 'free_rescuer': (1.38, 1.4)}


def rd(p):
    t = io.open(p, encoding='utf-8', newline='').read()
    return t.replace('\r\n', '\n'), ('\r\n' if '\r\n' in t else '\n')


def wr(p, t, nl):
    io.open(p, 'w', encoding='utf-8', newline='').write(t.replace('\n', nl))


# ai_types.json: the two per-type knobs (text edits keep the file's layout)
p = 'data/ai_types.json'
t, nl = rd(p)
for tid in AUT:
    start = t.index(f'"id": "{tid}"')
    end = t.find('"id": "', start + 10)
    end = len(t) if end < 0 else end
    block = t[start:end]
    block = re.sub(r'("autonomyMult": )[0-9.]+', lambda m: f'{m.group(1)}{AUT[tid]}', block)
    block = re.sub(r'("rescuerSpreadMult": )[0-9.]+', lambda m: f'{m.group(1)}{SPREAD[tid]}', block)
    t = t[:start] + block + t[end:]
wr(p, t, nl)

# balance.json: scarcity and the difficulty multipliers of the two free scenarios
p = 'data/balance.json'
t, nl = rd(p)
t = re.sub(r'"priceEscalationPerOwned": \{[^}]*\}', '"priceEscalationPerOwned": { "normal": %s, "hard": %s, "expert": %s }' % (ESC['normal'], ESC['hard'], ESC['expert']), t)
t = re.sub(r'"incomeByDifficulty": \{[^}]*\}', '"incomeByDifficulty": { "normal": %s, "hard": %s, "expert": %s }' % (INCOME['normal'], INCOME['hard'], INCOME['expert']), t)
for sc, (h, e) in MULT.items():
    i = t.index(f'"{sc}": {{')
    j = t.index('}', i)
    block = t[i:j]
    block = re.sub(r'("difficultyHardMult": )[0-9.]+', lambda m: f'{m.group(1)}{h}', block)
    block = re.sub(r'("difficultyExpertMult": )[0-9.]+', lambda m: f'{m.group(1)}{e}', block)
    t = t[:i] + block + t[j:]
wr(p, t, nl)

# free_strikes.json: the scale by difficulty
p = 'data/free_strikes.json'
t, nl = rd(p)
t = re.sub(r'"scale": \{[^}]*\}', '"scale": { "normal": %s, "hard": %s, "expert": %s }' % (SCALE['normal'], SCALE['hard'], SCALE['expert']), t, count=1)
wr(p, t, nl)
for f in ('data/ai_types.json', 'data/balance.json', 'data/free_strikes.json'):
    json.load(io.open(f, encoding='utf-8'))
print('ok')
