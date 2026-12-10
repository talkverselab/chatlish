#!/usr/bin/env python3
import json, re, sys, pathlib
root = pathlib.Path(__file__).resolve().parent
lang = sys.argv[1]
src = json.load(open(root / 'src.json'))
d = json.load(open(root / 'out' / f'{lang}.json'))
ui, st = d.get('ui', {}), d.get('store', {})
PH = re.compile(r"\$\{(?:[^{}]|\{[^{}]*\})*\}|\$[A-Za-z_]\w*")
bad = []
for o in src:
    t = ui.get(str(o['id']))
    if not isinstance(t, str) or not t.strip():
        bad.append(f"missing id {o['id']}: {o['en'][:40]!r}"); continue
    if o['vars'] and sorted(PH.findall(o['en'])) != sorted(PH.findall(t)):
        bad.append(f"placeholders differ id {o['id']}: {o['en'][:60]!r} -> {t[:60]!r}")
    if o['en'].count('\n') != t.count('\n'):
        bad.append(f"line breaks differ id {o['id']}")
extra = set(ui) - {str(o['id']) for o in src}
if extra: bad.append(f"unknown ids {sorted(extra)[:5]}")
lim = {'name': 30, 'subtitle': 30, 'keywords': 100, 'description': 4000, 'sub_yearly_name': 30, 'sub_monthly_name': 30, 'sub_description': 45}
for k, n in lim.items():
    v = st.get(k)
    if not isinstance(v, str) or not v.strip(): bad.append(f"store.{k} missing")
    elif len(v) > n: bad.append(f"store.{k} too long: {len(v)} > {n}")
if isinstance(st.get('name'), str) and not st['name'].startswith('Chatlish'): bad.append('store.name must start with Chatlish')
if '✦' in (st.get('description') or ''): bad.append('store.description contains ✦')
print('\n'.join(bad[:40]) if bad else f'OK {lang}: {len(ui)} strings')
sys.exit(1 if bad else 0)
