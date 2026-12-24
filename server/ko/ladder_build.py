"""한국어 표현 사다리 합치기 (자산화 9일차, 2026-12-25).

재료: ~/chatlish-data/ko_ladder/out_N.jsonl — 앱의 표현 사다리(assets/data/ladder_master.jsonl) 뜻 1,190개를 뼈대로
Opus 하위 작업이 한국어 학습자용으로 새로 쓴 것. 뜻마다 A1·A2·B1·B2 × 반말(c)·해요체(p) = 8문장 + 익힐 문형(key).
결과: server/ko/ladder.jsonl  {id, gloss, en, emo, a1{c,p}, a2{c,p}, b1{c,p}, b2{c,p}, key, x?}
      (gloss·en 은 ladder_master 의 뜻 표시 그대로 — 무슨 뜻인지 찾는 데만 쓴다. x=1 은 민감한 뜻을 무난하게 바꿔 쓴 줄)
검사: 여덟 문장이 다 있는지, A1·A2 에 ㅋㅋ·ㅠㅠ 같은 낱자가 없는지, 해요체 줄이 '요/죠'로 끝나는지(어긋난 줄은 보고만 한다).
사용: python3 ladder_build.py
"""
import glob
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.expanduser("~/chatlish-data/ko_ladder")
LV = ("a1", "a2", "b1", "b2")
POLITE_END = re.compile(r"(요|죠)[.?!…~\s]*(\s*(파이팅|화이팅)[.!]*)?$")


def build():
    meta = {}
    for f in sorted(glob.glob(os.path.join(SRC, "in_*.jsonl"))):
        for l in open(f, encoding="utf-8"):
            if l.strip():
                d = json.loads(l); meta[d["id"]] = d
    rows, bad, odd = [], [], []
    for f in sorted(glob.glob(os.path.join(SRC, "out_*.jsonl"))):
        for l in open(f, encoding="utf-8"):
            if not l.strip():
                continue
            d = json.loads(l)
            m = meta.get(d.get("id"))
            ok = m is not None and all(isinstance(d.get(k), dict) and str(d[k].get("c") or "").strip() and str(d[k].get("p") or "").strip() for k in LV)
            if not ok:
                bad.append(d.get("id")); continue
            for k in LV:
                for r in ("c", "p"):
                    d[k][r] = re.sub(r"\s+", " ", str(d[k][r])).strip()
            if any(re.search(r"[ㄱ-ㅎㅏ-ㅣ]", d[k][r]) for k in ("a1", "a2") for r in ("c", "p")):
                odd.append((d["id"], "낱자"))
            for k in LV:
                if not POLITE_END.search(d[k]["p"]):
                    odd.append((d["id"], k + " 해요체?: " + d[k]["p"]))
            row = {"id": d["id"], "gloss": m["gloss"], "en": m["en"], "emo": m.get("emo") or []}
            row.update({k: {"c": d[k]["c"], "p": d[k]["p"]} for k in LV})
            row["key"] = str(d.get("key") or "").strip()
            if d.get("x"):
                row["x"] = 1
            rows.append(row)
    seen = set(); rows = [r for r in rows if not (r["id"] in seen or seen.add(r["id"]))]
    with open(os.path.join(HERE, "ladder.jsonl"), "w", encoding="utf-8") as w:
        for r in rows:
            w.write(json.dumps(r, ensure_ascii=False) + "\n")
    return rows, bad, odd, [i for i in meta if i not in seen]


if __name__ == "__main__":
    rows, bad, odd, missing = build()
    n = len(rows) or 1
    print("뜻", len(rows), "/ 문장", len(rows) * 8, "· 형식 오류", len(bad), "· 빠진 뜻", len(missing), "· 바꿔 쓴 줄(x)", sum(1 for r in rows if r.get("x")))
    print("평균 글자(해요체)", {k: round(sum(len(r[k]["p"]) for r in rows) / n, 1) for k in LV})
    print("살펴볼 줄", len(odd))
    for o in odd[:30]:
        print("  ", o)
