"""Removes UI strings that no Dart file references any more from tool/strings/*.json and tool/ui_strings_extra.json.
data/ui_strings.json is frozen and never touched. Run: python -I tool/prune_unused_strings.py [--apply]"""
import glob, json, re, sys

def getter(key):
    parts = [p for p in re.split(r'[^a-zA-Z0-9]', key) if p]
    return parts[0].lower() + ''.join(p[0].upper() + p[1:].lower() for p in parts[1:])

src = ''
for f in glob.glob('lib/**/*.dart', recursive=True) + glob.glob('test/**/*.dart', recursive=True):
    if f.replace('\\', '/').startswith('lib/l10n/gen/'):
        continue
    src += open(f, encoding='utf-8').read() + '\n'

apply = '--apply' in sys.argv
removed = []
for path in sorted(glob.glob('tool/strings/*.json')) + ['tool/ui_strings_extra.json']:
    d = json.load(open(path, encoding='utf-8'))
    keep = {}
    for k, v in d['keys'].items():
        g = getter(k)
        if re.search(r'\b' + re.escape(g) + r'\b', src):
            keep[k] = v
        else:
            removed.append((path, k))
    if apply and len(keep) != len(d['keys']):
        d['keys'] = keep
        open(path, 'w', encoding='utf-8', newline='\n').write(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
print(len(removed), 'unused keys', 'removed' if apply else '(dry run)')
for p, k in removed:
    print(' ', p.replace('\\', '/'), k)
