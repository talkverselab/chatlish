"""5분 문제 묶음 (자산화 8일차, 2026-12-25): 폰에서 모델 없이 채점되는 문제만 골라 언어별 묶음으로.

고르는 것(태그 기준 qf=ok · 민감 단원 제외):
  choice  보기가 (A)~(D) 꼴로 갈라지고 정답 보기를 알 수 있는 것 → {stem, opts[], ans(번호)}
  order   낱말이 ' / ' 로 주어지고 정답 문장이 그 낱말로만 된 것   → {stem, tokens[], answer}
  fill    빈칸 하나 · 답이 낱말 1~3개 · 다른 답 표기가 없는 것     → {stem, answer, accept[]}  (채점: 대소문자·문장부호·빈칸 무시하고 accept 중 하나와 같으면 정답)
결과: server/quiz/<언어>.json = {lang, n, items[], sets{수준: [[item id ×5], …]}, starter[id…]} · server/quiz/_index.json
  items[]: id(단원 열쇠:문제 번호) · lv · d · wk · pt · tip · why · t(유형) · 유형별 칸
  sets: 수준마다 5문제 묶음(한 묶음 안에서는 단원이 서로 다르고, 쉬운 것부터). starter = 수준마다 앞 3묶음(= 60문제)
사용: python3 quiz_pack.py
"""
import json
import os
import re
import unicodedata

import units

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "quiz")
LABELS = [("ABCDEF", r"\(([A-F])\)"), ("abcdef", r"\(([a-f])\)"), ("123456", r"\(([1-6])\)"), ("①②③④⑤⑥", r"([①②③④⑤⑥])"),
          ("أبجده", r"\(([أبجده])\)"), ("אבגדה", r"\(([אבגדה])\)"), ("กขคง", r"\(([กขคง])\)"), ("АБВГД", r"\(([АБВГД])\)"), ("абвгд", r"\(([абвгд])\)"),
          ("가나다라", r"\(([가나다라])\)"), ("あいうえ", r"\(([あいうえ])\)"), ("アイウエ", r"\(([アイウエ])\)"), ("甲乙丙丁", r"\(([甲乙丙丁])\)")]


def norm(s):
    s = unicodedata.normalize("NFKC", str(s)).casefold()
    return "".join(ch for ch in s if unicodedata.category(ch)[0] not in ("P", "Z", "S", "C"))


def parse_choice(q, a):
    q2 = q.replace("（", "(").replace("）", ")")
    a2 = a.replace("（", "(").replace("）", ")").strip()
    for letters, pat in LABELS:
        ms = list(re.finditer(pat, q2))
        got = [m.group(1) for m in ms]
        if len(ms) < 2 or got != list(letters[:len(ms)]):
            continue
        opts = []
        for i, m in enumerate(ms):
            end = ms[i + 1].start() if i + 1 < len(ms) else len(q2)
            opts.append(q2[m.end():end].strip(" \t\n,;/·、。"))
        if any(not o or len(o) > 120 for o in opts) or len({norm(o) for o in opts}) != len(opts):
            continue
        last = opts[-1]                      # 마지막 보기 뒤에 문장이 이어지는 꼴은 버린다
        if len(last) > 60 and len(last) > 3 * max(len(o) for o in opts[:-1]):
            continue
        stem = q2[:ms[0].start()].strip()
        if len(stem) < 4:
            continue
        ans = None
        m = re.match(pat, a2) or re.match(pat.replace(r"\(", "").replace(r"\)", "") + r"[\).:\s]", a2 + " ")
        if m and m.group(1) in letters[:len(opts)]:
            ans = letters.index(m.group(1))
        else:
            hit = [i for i, o in enumerate(opts) if norm(o) == norm(a2)]
            if len(hit) == 1:
                ans = hit[0]
        if ans is None:
            continue
        return {"stem": stem, "opts": opts, "ans": ans}
    return None


def parse_order(q, a):
    if q.count(" / ") < 2 or "\n" in a:
        return None
    head, sep, tail = q.rpartition(":")
    if not sep:
        head, sep, tail = q.rpartition("：")
    body = tail if sep and tail.count(" / ") >= 2 else q
    toks = [t.strip(" \t\"“”„«»「」.。") for t in body.split(" / ")]
    if len(toks) < 3 or len(toks) > 10 or any(not t or len(t) > 40 for t in toks):
        return None
    if sorted(norm("".join(toks))) != sorted(norm(a)) or not all(norm(t) in norm(a) for t in toks):       # 정답이 주어진 낱말로만 되어 있어야 한다
        return None
    stem = (head + sep).strip() if body is tail else ""
    toks = [t for t in toks if norm(t)]      # 문장부호만 있는 조각은 뺀다
    if len(toks) < 3:
        return None
    return {"stem": stem, "tokens": sorted(toks, key=norm), "answer": a.strip()}


BLANK = re.compile(r"_{2,}|（\s*）|\(\s*\)|\[\s*\]|…{2,}")


def parse_fill(q, a, tag):
    if tag.get("al") not in ("word", "phrase") or len(BLANK.findall(q)) != 1:
        return None
    a = a.strip()
    if not a or len(a) > 30 or len(a.split()) > 3 or re.search(r"[/,;、（(]|\bor\b", a):
        return None
    if re.search(r"[^\W_]_{2,}|_{2,}[^\W_]", q):     # 낱말 일부만 비운 빈칸
        return None
    acc = [a]
    words = a.split()
    if len(words) > 1:                       # 답이 문장·구 전체로 적힌 경우: 문제 글에 없는 낱말만 따로도 받는다
        have = [norm(w) for w in re.split(r"\s+", BLANK.sub(" ", q))]
        new = [w for w in words if norm(w) and norm(w) not in have]
        if new and len(new) < len(words):
            acc.append(" ".join(new).strip(" .?!。？！"))
    return {"stem": q.strip(), "answer": a, "accept": acc}


def build():
    os.makedirs(OUT, exist_ok=True)
    c = units._load()
    index = {}
    for lang, rows in sorted(c["by_lang"].items()):
        items, by_lv = [], {}
        for r in rows:
            if r["sens"]:
                continue
            for i in range(min(len(r["items"]), len(r["it"]))):
                t, it = r["it"][i], r["items"][i]
                if t.get("qf") != "ok" or t.get("gm") != "exact":
                    continue
                p = None
                if t.get("qt") == "choice":
                    p = parse_choice(it["q"], it["a"])
                elif t.get("qt") == "order":
                    p = parse_order(it["q"], it["a"])
                elif t.get("qt") == "fill":
                    p = parse_fill(it["q"], it["a"], t)
                if not p:
                    continue
                x = {"id": f"{r['k']}:{i}", "lv": r["lv"], "d": int(t.get("d") or 2), "wk": r["wk"], "coach": r["coach"], "seq": r["seq"],
                     "pt": r["pt"], "tip": r["tip"], "why": it.get("why", ""), "t": t["qt"], **p}
                items.append(x)
                by_lv.setdefault(r["lv"], []).append(x)
        sets, starter = {}, []
        for lv, xs in by_lv.items():
            gen = lambda x: 0 if (x["coach"].endswith("-book") or x["coach"] == "coach-en-level") else 1
            xs = sorted(xs, key=lambda x: (gen(x), x["d"], x["seq"], x["id"]))
            cap = 3 if sum(1 for x in xs if x["t"] != "choice") >= len(xs) * 0.25 else 5    # 한 묶음에 같은 유형은 3개까지(보기형뿐이면 예외)
            out, pool = [], list(xs)
            while len(pool) >= 5:
                cur, ks, ts, rest = [], set(), {}, []
                for x in pool:
                    k = x["id"].split(":")[0]
                    if len(cur) < 5 and k not in ks and ts.get(x["t"], 0) < cap:
                        cur.append(x); ks.add(k); ts[x["t"]] = ts.get(x["t"], 0) + 1
                    else:
                        rest.append(x)
                if len(cur) < 5:
                    break
                out.append([x["id"] for x in cur]); pool = rest
            sets[lv] = out
            for s in out[:3]:
                starter += s
        for x in items:
            x.pop("seq", None)
        json.dump({"lang": lang, "n": len(items), "items": items, "sets": sets, "starter": starter},
                  open(os.path.join(OUT, lang + ".json"), "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
        tc = {}
        for x in items:
            tc[x["t"]] = tc.get(x["t"], 0) + 1
        index[lang] = {"n": len(items), "types": tc, "sets": {lv: len(v) for lv, v in sorted(sets.items())}, "starter": len(starter)}
    json.dump(index, open(os.path.join(OUT, "_index.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return index


if __name__ == "__main__":
    ix = build()
    print("언어", len(ix), "문제", sum(v["n"] for v in ix.values()), "5문제 묶음", sum(sum(v["sets"].values()) for v in ix.values()))
    for l, v in sorted(ix.items(), key=lambda x: -x[1]["n"]):
        print(l, v["n"], v["types"], v["sets"], v["starter"])
