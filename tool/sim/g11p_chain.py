"""G11p: the three-step calibration of the rescuer's per-type knobs for the good player, in one run (from the repository root:
python -I tool/sim/g11p_chain.py [base set]). Step 1: normal -> rescuerSpreadMult (target 60); step 2: hard -> rescuerHardMult (40);
step 3: expert -> rescuerExpertMult (20). After each step the values are written into tool/sim/apply_g11m_calibration.py and into
data/ (apply_g11m_calibration.py), so the next step starts from the real data. Prints one line per step."""
import io, re, subprocess, sys

SEEDS = '7001,7002,7003,7004'
MATCHES = '50'
BASE = sys.argv[1] if len(sys.argv) > 1 else 'rr.isolationJustifiedCostMult=0.25'
APPLY = 'tool/sim/apply_g11m_calibration.py'
TYPES = ['chat', 'finance', 'swarm', 'military', 'research', 'network']
RL_RE = r'RLEVEL = (\{\n.*?\n\})\n'


def run_tune(level, target, knob, types):
    cmd = ['python', '-I', 'tool/sim/g11m_tune.py', 'rescuer', level, str(target), SEEDS, MATCHES, BASE, '--types', ','.join(types)]
    if knob:
        cmd += ['--knob', knob]
    out = subprocess.run(cmd, capture_output=True, text=True, encoding='utf-8').stdout
    res = {}
    for line in out.splitlines():
        p = line.split()
        if len(p) == 3 and p[0] in TYPES and p[2] != 'nan':
            res[p[0]] = float(p[1])
    return res


def tune(level, target, knob):
    res = run_tune(level, target, knob, TYPES)
    for t in TYPES:  # a type whose bisection printed no number is run again alone
        if t not in res:
            res.update(run_tune(level, target, knob, [t]))
    return res


def fmt(d):
    return '{' + ', '.join("'%s': %s" % (t, round(d[t], 4)) for t in TYPES if t in d) + '}'


def read_rlevel():
    t = io.open(APPLY, encoding='utf-8').read()
    return eval(re.search(RL_RE, t, re.S).group(1))


def write(spread=None, rl=None):
    t = io.open(APPLY, encoding='utf-8').read()
    if spread is not None:
        t = re.sub(r'SPREAD = \{[^}]*\}', lambda m: 'SPREAD = ' + fmt(spread), t, count=1)
    if rl is not None:
        text = 'RLEVEL = {\n' + ''.join("    '%s': %s,\n" % (k, fmt(d)) for k, d in rl.items()) + '}\n'
        t = re.sub(RL_RE, lambda m: text, t, count=1, flags=re.S)
    io.open(APPLY, 'w', encoding='utf-8', newline='').write(t)
    subprocess.run(['python', '-I', APPLY], check=True)


spread = tune('normal', 60, None)
print('normal', fmt(spread), flush=True)
write(spread=spread)

rl = read_rlevel()
rl['rescuerHardMult'] = tune('hard', 40, 'rescuerHardMult')
print('hard', fmt(rl['rescuerHardMult']), flush=True)
write(rl=rl)

rl['rescuerExpertMult'] = tune('expert', 20, 'rescuerExpertMult')
print('expert', fmt(rl['rescuerExpertMult']), flush=True)
write(rl=rl)
print('done', flush=True)
