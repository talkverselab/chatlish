#!/usr/bin/env python3
"""tools/l10n/out/<언어>.json → lib/l10n/tr_table.dart(변수 없는 문구 표) + 변수가 든 tr() 호출에 x: {...} 끼워 넣기.
다시 돌려도 된다(끼워 넣은 것은 /*L10N*/ … /*END*/ 사이라 지우고 다시 넣는다). 순서: l10n_extract.py → 번역 → 이 파일."""
import json, re, pathlib
root = pathlib.Path(__file__).resolve().parent.parent
L = root / 'tools/l10n'
src = json.load(open(L / 'src.json'))
langs = sorted(p.stem for p in (L / 'out').glob('*.json'))
tr = {l: json.load(open(L / 'out' / f'{l}.json'))['ui'] for l in langs}
PH = re.compile(r"\$\{(?:[^{}]|\{[^{}]*\})*\}|\$[A-Za-z_]\w*")
def dstr(t, keep_vars):
    def esc(x): return x.replace('\\', '\\\\').replace("'", "\\'").replace('\n', '\\n').replace('$', '\\$')
    if not keep_vars: return "'" + esc(t) + "'"
    out, i = '', 0
    for m in PH.finditer(t):
        out += esc(t[i:m.start()]) + m.group(0); i = m.end()
    return "'" + out + esc(t[i:]) + "'"
# 1) 표
lines = ["// 생성 파일 — tools/l10n_build.py. 손으로 고치지 말 것.", "// 영어 문구 → 언어별 글. tr() 이 ko·en·ja·zh·tw 가 아닌 화면 언어에서 찾는다.", "const trTable = <String, Map<String, String>>{"]
for l in langs:
    lines.append(f"  '{l}': {{")
    for o in src:
        if o['vars']: continue
        t = tr[l].get(str(o['id']))
        if t and t != o['en']: lines.append(f"    {dstr(o['en'], False)}: {dstr(t, False)},")
    lines.append("  },")
lines.append("};")
(root / 'lib/l10n/tr_table.dart').write_text('\n'.join(lines) + '\n')
# 2) 변수가 든 호출
byen = {o['en']: o for o in src if o['vars']}
STR = r"""(?:r?'(?:[^'\\]|\\.)*'|r?"(?:[^"\\]|\\.)*")"""
CAT = rf"(?:{STR}\s*)+"
pat = re.compile(rf"\btr\(\s*({CAT}),\s*({CAT})\s*[,)]", re.S)
def lit(s):
    out = ''
    for p in re.findall(STR, s, re.S):
        raw = p.startswith('r'); p = p[1:] if raw else p; b = p[1:-1]
        if not raw: b = b.replace("\\'", "'").replace('\\"', '"').replace('\\n', '\n').replace('\\$', '\x00')
        out += b
    return out.replace('\x00', '$')
def close(s, i):   # i = '(' 다음 위치 → 짝이 맞는 ')' 의 위치
    d = 1
    while i < len(s):
        c = s[i]
        if c in '\'"':
            q = c
            if s.startswith(q * 3, i):
                j = s.index(q * 3, i + 3); i = j + 3; continue
            i += 1
            while s[i] != q:
                if s[i] == '\\': i += 1
                elif s[i] == '$' and s[i + 1] == '{':
                    k, dd = i + 2, 1
                    while dd:
                        if s[k] == '{': dd += 1
                        elif s[k] == '}': dd -= 1
                        k += 1
                    i = k - 1
                i += 1
        elif c in '([{': d += 1
        elif c in ')]}':
            d -= 1
            if d == 0: return i
        i += 1
    raise ValueError('no close')
n = miss = 0
for f in sorted(root.glob('lib/**/*.dart')):
    s = f.read_text()
    s2 = re.sub(r",?\s*/\*L10N\*/.*?/\*END\*/", '', s, flags=re.S)
    out, pos = '', 0
    for m in pat.finditer(s2):
        if m.start() < pos: continue
        en = lit(m.group(2))
        o = byen.get(en)
        if not o: continue
        end = close(s2, s2.index('(', m.start()) + 1)
        body = s2[m.start():end].rstrip()
        comma = '' if body.endswith(',') else ','
        items = ', '.join(f"'{l}': {dstr(tr[l][str(o['id'])], True)}" for l in langs if tr[l].get(str(o['id'])))
        out += s2[pos:end].rstrip() + f"{comma} /*L10N*/ x: {{{items}}} /*END*/"
        pos = end; n += 1
    out += s2[pos:]
    if out != s: f.write_text(out)
print('langs', len(langs), langs, '· var call sites patched', n)
