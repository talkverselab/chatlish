"""코치 단원의 출처 기록 만들기(2026-11-27). 방법 전체는 app/docs/COURSE_RUNBOOK.md.

읽는 것: ~/chatlish-data/teach/samples/manifest_r*.json(뽑은 조각), chunks.json(책별 전체 조각 수), course/*.jsonl(쓴 단원), curriculum.py.
만드는 것: course/_sources.json(코치별 책·읽은 조각·읽은 쪽) 과 ../docs/course_record/course.json(기록 페이지의 자료).
사용: python3 course_record.py  → 그 뒤 기록 페이지(아티팩트)를 다시 올린다.
"""
import collections, glob, json, os, re

import curriculum

HERE = os.path.dirname(os.path.abspath(__file__))
HOME = os.path.expanduser("~/chatlish-data/teach")
# 시험별 묶음: (갈래, 이름)
EXAM = {"coach-toeic": ("시험", "TOEIC LC·RC"), "coach-toeic-speaking": ("시험", "TOEIC Speaking"), "coach-opic": ("시험", "OPIc"),
        "coach-ielts": ("시험", "IELTS"), "coach-toefl": ("시험", "TOEFL"), "coach-ja-jlpt": ("시험", "JLPT"), "coach-zh-hsk": ("시험", "HSK"),
        "coach-interview": ("목적별", "영어 면접"), "coach-business": ("목적별", "비즈니스 영어"), "coach-travel": ("목적별", "여행 영어"),
        "coach-ja-business": ("목적별", "비즈니스 일본어")}


def pkey(p):
    try:
        return (0, int(p))
    except Exception:
        return (1, 0)


def grade(cid, pt):
    """JLPT·HSK 단원의 급수(학습 항목 이름에 적혀 있다)."""
    if cid == "coach-ja-jlpt":
        m = re.search(r"N[1-5]", pt)
        return m.group(0) if m else ""
    if cid == "coach-zh-hsk":
        m = re.search(r"HSK\s*([1-6])", pt)
        return "HSK" + m.group(1) if m else ""
    return ""


def main():
    chunks = json.load(open(HOME + "/chunks.json", encoding="utf-8"))
    bots = {b["id"]: b for b in json.load(open(os.path.join(HERE, "..", "assets/data/personas.json"), encoding="utf-8"))}
    langs = {l["code"]: l["ko"] for l in json.load(open(os.path.join(HERE, "..", "assets/data/persona_langs.json"), encoding="utf-8"))}
    langs.setdefault("en", "영어")
    read = collections.defaultdict(lambda: collections.defaultdict(list))   # 코치 → 책 → 쪽들
    rounds = collections.defaultdict(set)
    for f in sorted(glob.glob(HOME + "/samples/manifest_r*.json")):
        r = int(re.search(r"_r(\d+)", f).group(1))
        for c, parts in json.load(open(f, encoding="utf-8")).items():
            if not any(os.path.exists(f"{HOME}/course_out/{c}_{p}.jsonl") for p in parts):
                continue        # 표본만 뽑고 아직 쓰지 않은 회차
            rounds[c].add(r)
            for p, rows in parts.items():
                if os.path.exists(f"{HOME}/course_out/{c}_{p}.jsonl"):
                    for b, pg, _ in rows:
                        read[c][b].append(pg)
    src, recs = {}, []
    # 책 제목은 기록에 넣지 않는다(2026-11-29 사용자 "비공개 저장소라도 다 지워요 · 책코드랑 쪽수는 일단 남겨요"). 제목 → 책 번호.
    code = {}
    tp = HOME + "/titles.json"
    if os.path.exists(tp):
        code.update({t: k for k, t in json.load(open(tp, encoding="utf-8")).items()})
    cp = os.path.expanduser("~/talkverse-m/ebook_list_foreign_20261126.csv")
    if os.path.exists(cp):
        import csv
        for x in csv.DictReader(open(cp, encoding="utf-8-sig")):
            code.setdefault(x["제목"], x["key"])
    import hashlib
    def bid(t):
        return code.get(t) or "P" + hashlib.sha1(t.encode()).hexdigest()[:6]
    # 레벨 튜터용 책 묶음(coach-en-level)은 앱에 없는 가상 코치 — 기록에는 "레벨 튜터 책 단원"으로 넣는다.
    bots.setdefault("coach-en-level", {"id": "coach-en-level", "name": "레벨 튜터(A1~B2) 책 단원", "lang": "en", "kind": "coach", "job": "영어 회화책에서 쓴 단원 — 수준별로 나뉘어 레벨 튜터에 들어간다"})
    ids = sorted(set(chunks) | {"coach-toefl"}, key=lambda c: (bots[c]["lang"] != "en", langs.get(bots[c]["lang"], bots[c]["lang"]), c)) + ["level-a1", "level-a2", "level-b1", "level-b2"]
    for c in ids:
        b = bots[c]; lang = langs.get(b["lang"], b["lang"])
        kind, exam = ("영어 레벨", "레벨 튜터") if c.startswith("level-") else EXAM.get(c, ("일반 코스", lang))
        rec = {"id": c, "coach": b["name"], "job": b["job"], "lang": lang, "group": kind, "exam": exam, "books": []}
        p = os.path.join(HERE, "course", c + ".jsonl")
        units = [json.loads(l) for l in open(p, encoding="utf-8")] if os.path.exists(p) else []
        if c in chunks:
            tot = collections.Counter(x["b"] for x in chunks[c])
            books = [{"title": bid(t), "chunks_total": n, "chunks_read": len(read[c].get(t, [])),
                      "pages": sorted({x for x in read[c].get(t, []) if x not in ("", None)}, key=pkey)} for t, n in tot.items()]
            books.sort(key=lambda x: -x["chunks_read"])
            cr = sum(x["chunks_read"] for x in books)
            src[c] = {"coach": b["name"], "job": b["job"], "lang": b["lang"], "lang_ko": lang, "rounds": sorted(rounds[c]),
                      "chunks_total": len(chunks[c]), "chunks_read": cr, "books": books}
            rec.update(kind="book", ct=len(chunks[c]), cr=cr, rounds=sorted(rounds[c]),
                       books=[[x["title"], x["chunks_read"], x["chunks_total"], x["pages"]] for x in books])
        elif c.startswith("level-"):
            rec.update(kind="ladder", total_units=len(units), total_items=sum(len(u["items"]) for u in units)); units = units[:60]
        else:   # 책도 단원 파일도 없는 코치(토플): 직접 쓴 학습 항목만 있다
            rec.update(kind="points"); units = [{"lv": u["lv"], "pt": u["pt"], "tip": "", "items": []} for u in curriculum.units(c)]
        rec["units"] = [[u["lv"], u["pt"], u.get("tip", ""), [[i["q"], i["a"], i.get("why", "")] for i in u["items"]], grade(c, u["pt"])] for u in units]
        recs.append(rec)
    json.dump(src, open(os.path.join(HERE, "course", "_sources.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    out = os.path.join(HERE, "..", "docs", "course_record")
    os.makedirs(out, exist_ok=True)
    with open(os.path.join(out, "course.json"), "w", encoding="utf-8") as f:
        f.write("[\n" + ",\n".join(json.dumps(r, ensure_ascii=False, separators=(",", ":")) for r in recs) + "\n]\n")
    bk = [r for r in recs if r["kind"] == "book"]
    print(f"코치 {len(recs)} · 책으로 만든 코치 {len(bk)} · 읽은 조각 {sum(r['cr'] for r in bk)}/{sum(r['ct'] for r in bk)} · 단원 {sum(len(r['units']) for r in bk)} · 문제 {sum(len(u[3]) for r in bk for u in r['units'])}")


if __name__ == "__main__":
    main()
