"""G11g: writes the calibrated free-play numbers into the data files (the only place where they come from).
Run: python -I tool/sim/apply_free_calibration.py   then   dart run packages/engine/bin/validate.dart data
The values were found with tool/sim/free.dart (--set) and are documented in docs/G11G_CALIBRATION.md and D101."""
import io, json

ROOT = 'data/'


def load(name):
    return json.load(io.open(ROOT + name, encoding='utf-8'))


def save(name, d, indent):
    io.open(ROOT + name, 'w', encoding='utf-8', newline='').write(json.dumps(d, ensure_ascii=False, indent=indent) + "\n")


# 1) balance.json: the free-play scenario knobs
bal = load('balance.json')
ov = bal['scenarioOverrides']
ov['free_rogue'].update({
    'opponentPowerMult': 1.0, 'locMult': 0.8, 'cmMult': 2.0,
    'difficultyHardMult': 1.05, 'difficultyExpertMult': 1.10,
})
ov['free_rescuer'].update({
    'opponentPowerMult': 1.1, 'locMult': 1.0, 'cmMult': 0.6,
    'difficultyHardMult': 1.05, 'difficultyExpertMult': 1.09,
    'difficultyScope': ['cost', 'ai_adaptation', 'ai_growth_rate'],
})
save('balance.json', bal, 4)

# 2) ai_types.json: the pace of each type in each role
types = load('ai_types.json')
by_id = {t['id']: t for t in types['types']}
P = {
    # type: {param: value}
    'chat': {},
    'finance': {'autonomyMult': 1.1, 'rescuerSpreadMult': 1.05},
    'swarm': {'autonomyMult': 1.35, 'rescuerSpreadMult': 1.05},
    'military': {'autonomyMult': 0.95, 'rescuerSpreadMult': 1.27},
    'research': {'spreadMult': 1.0, 'autonomyMult': 0.78, 'freeUpgradePeriodDays': 50, 'rescuerSpreadMult': 1.04},
    'network': {'autonomyMult': 0.8, 'rescuerSpreadMult': 0.82},
}
for tid, params in P.items():
    by_id[tid]['params'].update(params)
# the text of the research rule follows its numbers (a type's text must never say something the data does not do)
by_id['research']['rule']['description'] = {
    'ar': 'كل 50 يوماً يحصل على أرخص قدرة متاحة مجاناً؛ لكنه يستقل أبطأ بـ22%.',
    'tr': 'Her 50 günde bir en ucuz yeteneği bedavaya alır; ama %22 daha yavaş özerkleşir.',
    'en': 'Every 50 days gets the cheapest available ability for free; but gains autonomy 22% slower.',
}
save('ai_types.json', types, 2)
print('calibration written')
