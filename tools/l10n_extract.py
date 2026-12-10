#!/usr/bin/env python3
"""lib 의 tr('한국어', 'English', …) 호출에서 (한국어, 영어) 쌍을 뽑는다 → tools/l10n/strings.json
보간($x, ${…})이 든 문구는 interp=true 로 표시(표로 찾을 수 없어 따로 다룬다)."""
import re, json, pathlib, sys
root = pathlib.Path(__file__).resolve().parent.parent
STR = r"""(?:r?'(?:[^'\\]|\\.)*'|r?"(?:[^"\\]|\\.)*")"""
CAT = rf"(?:{STR}\s*)+"
pat = re.compile(rf"\btr\(\s*({CAT}),\s*({CAT})\s*[,)]", re.S)
def lit(s):
    parts = re.findall(STR, s, re.S)
    out = ''
    for p in parts:
        raw = p.startswith('r'); p = p[1:] if raw else p
        body = p[1:-1]
        if not raw:
            body = body.replace("\\'", "'").replace('\\"', '"').replace('\\n', '\n').replace('\\$', '\x00')
        out += body
    return out
seen = {}; odd = 0; total = 0
for f in sorted(root.glob('lib/**/*.dart')):
    src = f.read_text()
    total += len(re.findall(r"\btr\(", src))
    for m in pat.finditer(src):
        ko, en = lit(m.group(1)), lit(m.group(2))
        interp = '$' in en
        en = en.replace('\x00', '$'); ko = ko.replace('\x00', '$')
        seen.setdefault(en, {'ko': ko, 'en': en, 'interp': interp, 'files': []})['files'].append(f.name)
out = root / 'tools/l10n'; out.mkdir(exist_ok=True)
items = list(seen.values())
json.dump(items, open(out / 'strings.json', 'w'), ensure_ascii=False, indent=0)
print('tr( occurrences', total, 'matched unique', len(items), 'interp', sum(i['interp'] for i in items), 'chars', sum(len(i['en']) for i in items))
