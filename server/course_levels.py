"""영어 레벨 튜터(level-a1~b2) 단원 만들기(2026-11-27, 사용자 "문장별 난이도를 생성한 db가 있어").

자료 = 앱의 표현 사다리 assets/data/ladder_master.jsonl — 뜻 하나를 A1·A2·B1·B2 네 단계 영어 문장으로 만든 것(1,190뜻).
레벨 L 튜터의 문제: ① 한 단계 쉬운 문장을 주고 L 수준으로 바꿔 말하기 ② 한 단계 어려운 문장을 주고 L 수준으로 쉽게 말하기.
정답 = 그 뜻의 L 단계 문장. 결과 = course/level-<l>.jsonl (teach.py unit_block 이 읽는다).
"""
import json, os, random, re

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "..", "assets", "data", "ladder_master.jsonl")
BANDS = ["A1", "A2", "B1", "B2"]
DOMAIN = {"여행, 관광 및 명소": "travel and sightseeing", "건강 및 식음료": "health, food and drink", "미용과 패션": "beauty and fashion",
          "문화 생활 및 여가": "culture and free time", "스포츠 및 e스포츠": "sports and e-sports", "콘텐츠 소비": "shows, films and online content"}
CODE = {"NUANCE": "a more precise word choice", "HEDGE": "softening the statement", "RAPPORT": "a friendlier, more engaged tone",
        "CLAUSE_UP": "joining ideas into a longer sentence", "EMPHASIS": "adding emphasis", "IDIOM": "a natural idiomatic phrase",
        "POLITE": "a more polite form", "DETAIL": "adding detail"}


def clean(s):
    return re.sub(r"\s+", " ", str(s)).strip()


def main():
    rows = [json.loads(l) for l in open(SRC, encoding="utf-8")]
    by = {b: {} for b in BANDS}
    for r in rows:
        en = r["langs"].get("en")
        if not en or (r.get("conf") or 0) < 0.8:
            continue
        rung = {x["band"]: clean(x["text"].get("neutral", "")) for x in en["rungs"]}
        if any(not rung.get(b) or len(rung[b]) > 220 for b in BANDS) or len(set(rung.values())) < 4:
            continue
        delta = {(d["from"], d["to"]): d.get("codes") or [] for d in (r.get("deltas") or {}).get("en", [])}
        dom = DOMAIN.get(r["matching"].get("domain"), "everyday chat")
        for i, b in enumerate(BANDS):
            items = []
            if i > 0:
                why = ", ".join(CODE.get(c, c.lower()) for c in delta.get((i - 1, i), [])) or "more natural wording"
                items.append({"q": f'Here is a simple way to say something: "{rung[BANDS[i - 1]]}" How would you say the same thing in a more natural, {b}-level way?',
                              "a": rung[b], "why": f"The {b} version differs by {why}. Accept any answer that keeps the meaning and is at least this natural."})
            if i < 3:
                items.append({"q": f'Someone says: "{rung[BANDS[i + 1]]}" Can you say the same idea in shorter, simpler words?',
                              "a": rung[b], "why": "A good answer keeps the meaning with simpler words and a shorter sentence."})
            by[b].setdefault(dom, []).append(items)
    os.makedirs(os.path.join(HERE, "course"), exist_ok=True)
    for b in BANDS:
        rnd, units = random.Random(b), []
        for dom, lst in sorted(by[b].items()):
            rnd.shuffle(lst)
            for k in range(0, len(lst) - 2, 3):
                trio = lst[k:k + 3]
                # 뜻 셋에서 하나씩, 문제 꼴을 번갈아
                items = [t[(k // 3 + j) % len(t)] for j, t in enumerate(trio)]
                units.append({"lv": b, "pt": f"say everyday things about {dom} at {b} level", 
                              "tip": "Keep the meaning; change how simple or how natural the wording is to fit the level.", "items": items})
        rnd.shuffle(units)
        # 책에서 새로 쓴 단원(2026-11-29, 사용자 "레벨 튜터에 영어 회화책 단원을 붙여야지"): course/coach-en-level.jsonl 을 수준별로 나눠 섞는다.
        # 사다리 단원이 훨씬 많아 그냥 섞으면 책 단원이 묻히므로, 책 단원 하나에 사다리 단원 하나씩 번갈아 놓고 남는 사다리 단원은 뺀다.
        book = []
        bp = os.path.join(HERE, "course", "coach-en-level.jsonl")
        if os.path.exists(bp):
            book = [u for u in (json.loads(l) for l in open(bp, encoding="utf-8")) if (u.get("lv") == b or (b == "B2" and u.get("lv") == "C1")) and u.get("items")]   # C1 로 판단된 책 단원은 B2 튜터에
            rnd.shuffle(book)
        if book:
            mixed = []
            for k, u in enumerate(book):
                mixed.append(u)
                if k < len(units):
                    mixed.append(units[k])
            units = mixed
        with open(os.path.join(HERE, "course", f"level-{b.lower()}.jsonl"), "w", encoding="utf-8") as o:
            for u in units:
                o.write(json.dumps(u, ensure_ascii=False) + "\n")
        print(b, "책 단원", len(book), "· 단원", len(units), "문제", sum(len(u["items"]) for u in units))


if __name__ == "__main__":
    main()
