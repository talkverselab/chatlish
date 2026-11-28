#!/usr/bin/env python3
"""tools/personas/<코드>.txt 검사.  python3 tools/personas/check.py [코드 ...]  (없으면 전부)"""
import sys, re, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
from locales import LOCALES, EXISTING
MBTI = "INTJ INTP ENTJ ENTP INFJ INFP ENFJ ENFP ISTJ ISFJ ESTJ ESFJ ISTP ISFP ESTP ESFP".split()
LATIN = {"vi","id","fil","tr","sw-ke","sw-tz","zu","de","fr-fr","fr-ca","es-mx","it","pt-br","pt-pt","nl","ca","da","sv","no","fi","is","et","lv","lt","pl","cs","sk","sl","hr","ro","hu"}
here = pathlib.Path(__file__).parent
def have(cc):  # 기존 16명의 MBTI→성별
    src = (here.parent / "build_personas.py").read_text(encoding="utf-8")
    block = re.search(r'"%s": """(.*?)"""' % cc, src, re.S).group(1).strip().split("\n")
    return {m: l.split("|")[1] for m, l in zip(MBTI, block)}, {l.split("|")[0] for l in block}
def check(cc):
    p = here / f"{cc}.txt"
    if not p.exists(): return [f"파일 없음"]
    L = [l for l in p.read_text(encoding="utf-8").split("\n") if l.strip()]
    e = []
    if not L[0].startswith("opener|"): return ["첫 줄이 opener| 가 아님"]
    op = L[0].split("|", 1)[1]
    for k in ("{name}", "{city}", "{h1}"):
        if k not in op: e.append(f"opener 에 {k} 없음")
    rows = [l.split("|") for l in L[1:]]
    if cc in EXISTING:
        g0, names0 = have(cc); want = [(m, "F" if g0[m] == "M" else "M") for m in MBTI]
    else:
        names0 = set(); want = [(m, g) for m in MBTI for g in "MF"]
    if len(rows) != len(want): e.append(f"줄 수 {len(rows)} ≠ {len(want)}")
    names, jobs, cities, hob = set(names0), set(), set(), {}
    for i, r in enumerate(rows):
        if len(r) != 8: e.append(f"{i+2}줄: 칸 {len(r)}개"); continue
        m, g, name, age, city, job, h1, h2 = [x.strip() for x in r]
        if i < len(want) and (m, g) != want[i]: e.append(f"{i+2}줄: {m}|{g} ≠ {want[i][0]}|{want[i][1]}")
        if not age.isdigit() or not 22 <= int(age) <= 35: e.append(f"{i+2}줄: 나이 {age}")
        if name in names: e.append(f"{i+2}줄: 이름 중복 {name}")
        if job in jobs: e.append(f"{i+2}줄: 직업 중복 {job}")
        names.add(name); jobs.add(job); cities.add(city)
        for h in (h1, h2):
            hob[h] = hob.get(h, 0) + 1
            if hob[h] > 2: e.append(f"{i+2}줄: 취미 3번째 {h}")
        if h1 == h2: e.append(f"{i+2}줄: 취미 둘이 같음")
        if not all(x for x in (name, city, job, h1, h2)): e.append(f"{i+2}줄: 빈 칸")
        if cc not in LATIN and re.search(r"[A-Za-z]{3,}", name + city): e.append(f"{i+2}줄: 이름·도시에 라틴 문자 {name} {city}")
    if len(cities) < (6 if cc in EXISTING or cc == "is" else 10): e.append(f"도시 {len(cities)}곳뿐")
    return e
bad = 0
for cc in (sys.argv[1:] or LOCALES):
    e = check(cc)
    print(cc, "OK" if not e else "✗ " + " / ".join(e[:8]))
    bad += bool(e)
sys.exit(1 if bad else 0)
