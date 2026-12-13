#!/usr/bin/env python3
"""AI 친구 찾기·나이대 시트 문구(2026-12-13) → lib/l10n/find_strings.dart.
원문 tools/l10n/find/src.json(ko·en) + 번역 tools/l10n/find/out.json(28개 언어, 하위 작업이 쓴 것 — 원어민 검수 없음)."""
import json, pathlib
H = pathlib.Path(__file__).resolve().parent
src = json.load(open(H / 'find/src.json', encoding='utf-8'))
out = json.load(open(H / 'find/out.json', encoding='utf-8')) if (H / 'find/out.json').exists() else {}
q = lambda s: "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"
lines = ["// 생성 파일 — tools/l10n/find_build.py 가 만든다. 직접 고치지 말 것(원문·번역은 tools/l10n/find/).", "import 'tr.dart';", "", "const _m = <String, Map<String, String>>{"]
for k, v in src.items():
    m = {**v, **out.get(k, {})}
    lines.append(f"  {q(k)}: {{" + ', '.join(f"{q(l)}: {q(t)}" for l, t in m.items()) + "},")
lines += ["};", "", "String fs(String key) => _m[key]![uiLang] ?? _m[key]!['en']!;", ""]
(H.parent.parent / 'lib/l10n/find_strings.dart').write_text('\n'.join(lines), encoding='utf-8')
print(len(src), 'keys,', len(next(iter(out.values()), {})) + 2, 'languages')
