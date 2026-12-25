#!/usr/bin/env python3
"""lib/l10n/study_strings.dart 만들기: tools/l10n/study/_base.json(ko·en·ja·zh·tw) + <언어>.json 25개(Opus 하위 작업 번역, 원어민 검수 없음).
문구를 더하려면 _base.json 과 언어 파일에 같은 열쇠를 넣고 다시 돌린다."""
import json, pathlib
D = pathlib.Path(__file__).resolve().parent / "study"
base = json.loads((D / "_base.json").read_text(encoding="utf-8"))
langs = sorted(p.stem for p in D.glob("*.json") if not p.stem.startswith("_"))
tr = {l: json.loads((D / f"{l}.json").read_text(encoding="utf-8")) for l in langs}
for l in langs:
    miss = [k for k in base if not tr[l].get(k)]
    assert not miss, (l, miss)
    for k in base:
        if k.startswith("_"):
            for ph in ("{n}", "{ok}"):
                assert (ph in base[k]["en"]) == (ph in tr[l][k]), (l, k)
q = lambda v: "'" + v.replace("\\", "\\\\").replace("'", "\\'").replace("$", "\\$").replace("\n", " ").strip() + "'"
out = ["// 생성 파일 — tools/l10n/study_build.py 가 만든다(직접 고치지 말 것). 약점 처방 문제·대화 전 준비 카드·외국어 일기 문구, 30개 화면 언어.",
       "// ko·en·ja·zh·tw 는 세션이, 나머지 25개는 Opus 하위 작업이 쓴 것(원어민 검수 없음).", "import 'tr.dart';", "",
       "const _m = <String, Map<String, String>>{"]
for k, v in base.items():
    row = dict(v); row.update({l: tr[l][k] for l in langs})
    out.append(f"  '{k}': {{" + ", ".join(f"'{l}': {q(t)}" for l, t in row.items()) + "},")
out += ["};", "", "String sl(String key) => _m[key]![uiLang] ?? _m[key]!['en']!;", "",
        "String slScore(int n, int ok) => sl('_score').replaceAll('{n}', '$n').replaceAll('{ok}', '$ok');",
        "String slQuota(int n) => sl('_quota').replaceAll('{n}', '$n');",
        "String slEdits(int n) => sl('_edits').replaceAll('{n}', '$n');", ""]
(D.parents[2] / "lib/l10n/study_strings.dart").write_text("\n".join(out), encoding="utf-8")
print(len(base), "keys ×", 5 + len(langs), "languages")
