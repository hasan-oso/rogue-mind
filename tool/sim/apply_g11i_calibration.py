"""G11i: writes the recalibrated free-play numbers (no bubbles every day, new difficulty targets) into the data files.
Run: python -I tool/sim/apply_g11i_calibration.py   then   dart run packages/engine/bin/validate.dart data
Targets (owner, G11i) for bot_none in both roles and every type: Normal 50-60 %, Hard 30-40 %, Expert 15-25 %.
Found with tool/sim/free.dart / calib_scan.py / free_tune.py (see docs/G11I_CALIBRATION.md)."""
import io, json

ROOT = 'data/'


def load(name):
    return json.load(io.open(ROOT + name, encoding='utf-8'))


def save(name, d, indent):
    io.open(ROOT + name, 'w', encoding='utf-8', newline='').write(json.dumps(d, ensure_ascii=False, indent=indent) + "\n")


bal = load('balance.json')
ov = bal['scenarioOverrides']
# no bubble every day in free play; the lost income is paid in the base daily income (incomeMult)
ov['free_rogue'].update({'bubbleChance': 0.0, 'incomeMult': 2.0, 'difficultyHardMult': 1.035, 'difficultyExpertMult': 1.085})
ov['free_rescuer'].update({'bubbleChance': 0.0, 'incomeMult': 1.3, 'difficultyHardMult': 1.09, 'difficultyExpertMult': 1.0905})
save('balance.json', bal, 4)

types = load('ai_types.json')
by_id = {t['id']: t for t in types['types']}
P = {
    'chat': {'autonomyMult': 1.02, 'rescuerSpreadMult': 0.996},
    'finance': {'autonomyMult': 1.0, 'rescuerSpreadMult': 1.046},
    'swarm': {'autonomyMult': 1.41, 'rescuerSpreadMult': 1.106},
    'military': {'autonomyMult': 1.03, 'rescuerSpreadMult': 1.306},
    'research': {'autonomyMult': 0.75, 'rescuerSpreadMult': 1.064},
    'network': {'autonomyMult': 0.83, 'rescuerSpreadMult': 0.828},
}
for tid, params in P.items():
    by_id[tid]['params'].update(params)
by_id['research']['rule']['description'] = {
    'ar': 'كل 50 يوماً يحصل على أرخص قدرة متاحة مجاناً؛ لكنه يستقل أبطأ بـ25%.',
    'tr': 'Her 50 günde bir en ucuz yeteneği bedavaya alır; ama %25 daha yavaş özerkleşir.',
    'en': 'Every 50 days gets the cheapest available ability for free; but gains autonomy 25% slower.',
}
save('ai_types.json', types, 2)
print('G11i calibration written')
