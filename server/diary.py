"""외국어 일기용 자산 (자산화 7일차, 2026-12-25).

- 글감 묶음: server/diary/prompts.jsonl (언어와 무관한 영어 글감 — lv·tp·kind·title·prompt·ask·fn·wk·len·vis, 열쇠 id)
  pick() 이 글감을 고르고, 학습 언어에 그 글감의 wk·tp 와 맞는 코치 단원이 있으면 "유도 문형"(patterns)으로 붙인다.
- 교정 결과 형식: correct_prompt() / clean() — 고친 곳마다 약점 코드(code, 단원 태그 wk 와 같은 25개)·오류 모양(shape)·심각도(sev 1~3).
  codes(가장 많이 걸린 약점 코드) → units.drill 로 처방 문제에 잇는다.
모델을 부르는 것은 게이트웨이(llm_gateway.py /v1/diary/correct) 몫.
"""
import hashlib
import json
import os

import units

HERE = os.path.dirname(os.path.abspath(__file__))
BANK = os.path.join(HERE, "diary", "prompts.jsonl")
SHAPES = {"omit": "a needed word or ending is missing", "extra": "a word or ending that should not be there",
          "form": "right word, wrong form (ending, tense, agreement, particle form)", "choice": "wrong word or expression chosen",
          "order": "word order", "spell": "spelling, script or punctuation", "style": "correct but unnatural or wrong register"}
KINDS = ["diary", "memory", "plan", "describe", "opinion", "message", "story", "howto", "compare", "review", "letter"]
_B = {"mtime": 0, "rows": []}
try:
    WK = dict(json.load(open(os.path.join(HERE, "course_tags", "_taxonomy.json"), encoding="utf-8"))["wk"])
except Exception:
    WK = {}


def bank():
    try:
        m = os.path.getmtime(BANK)
    except OSError:
        return []
    if m != _B["mtime"]:
        rows = []
        for line in open(BANK, encoding="utf-8"):
            line = line.strip()
            if line:
                try:
                    rows.append(json.loads(line))
                except ValueError:
                    pass
        _B.update(mtime=m, rows=rows)
    return _B["rows"]


def _h(*p):
    return int(hashlib.sha256("|".join(str(x) for x in p).encode()).hexdigest()[:10], 16)


def patterns(lang, lv, p, seed="", n=2):
    """이 글감에 쓸 만한 학습 언어 문형: 약점 코드가 맞는 일반 코스 단원의 학습 항목·요점(주제까지 맞으면 먼저)."""
    out, seen = [], set()
    for kw in ({"wk": p.get("wk"), "tp": p.get("tp")}, {"wk": p.get("wk")}):
        r = units.find(lang, lv=lv, limit=20, seed=f"{seed}|{p.get('id')}", items=False, **kw)
        for u in r["units"]:
            if u["k"] in seen or not (u["coach"].endswith("-book") or u["coach"] == "coach-en-level") or u["sk"] not in ("grammar", "expression"):
                continue
            seen.add(u["k"])
            out.append({"k": u["k"], "pt": u["pt"], "tip": u["tip"], "wk": u["wk"]})
            if len(out) >= n:
                return out
    return out


def pick(lang="", lv="A2", tp=None, kind=None, seed="", n=3, done=None):
    """글감 n개. seed(날짜+계정 등)가 같으면 같은 결과. done = 이미 쓴 글감 id(빼고 고른다)."""
    lv = lv if lv in ("A1", "A2", "B1", "B2") else ("B2" if lv in ("C1", "C2") else "A2")
    done = set(done or [])
    rows = [p for p in bank() if p.get("lv") == lv and p.get("id") not in done
            and (not tp or p.get("tp") == tp) and (not kind or p.get("kind") == kind)]
    rows.sort(key=lambda p: _h(seed, p.get("id")))
    out, tps = [], set()
    for p in rows:                 # 주제가 서로 다르게
        if p.get("tp") in tps and len(rows) > n * 3:
            continue
        tps.add(p.get("tp"))
        q = dict(p)
        if lang:
            q["patterns"] = patterns(lang, lv, p, seed)
        out.append(q)
        if len(out) >= max(1, min(int(n or 3), 10)):
            break
    return {"prompts": out, "left": len(rows), "lv": lv}


CORRECT_PROMPT = """You are a careful {target} teacher correcting a diary entry written by a {native}-speaking learner (self-reported CEFR {level}).
{task}
Rules:
- Correct only real problems: errors, and wording a native speaker would not use. Keep the learner's meaning, voice and level; do not rewrite good sentences or upgrade simple but correct ones.
- Each edit is the smallest span that shows the problem (a word or short phrase, at most one clause). "orig" must be copied exactly from the entry.
- If the same mistake repeats, list each place (at most 12 edits; most important first).
- LANGUAGE OF EXPLANATIONS: every "why", "summary" and "note" must be written in {native}, the learner's own language, never in {target}. Only "orig", "fixed", "quote" and "better" are in {target}.
- Be specific and kind. If the entry is not in {target} at all, return exactly {{"error": "not_target"}}.

Return JSON only:
{{"fixed": "<the whole entry, corrected, same paragraphs>",
 "edits": [{{"orig": "<exact span from the entry>", "fixed": "<corrected span>", "code": "<one code from CODES>", "shape": "<one of SHAPES>", "sev": <1|2|3>, "why": "<one short sentence in {native}>"}}],
 "good": [{{"quote": "<a phrase or sentence the learner got right that is worth keeping>", "note": "<why it is good, in {native}>"}}],
 "level": "<A1|A2|B1|B2|C1 estimated from this entry>",
 "summary": "<2 sentences in {native}: what works, and the one thing to practise>",
 "upgrade": {{"orig": "<one correct but simple sentence from the entry>", "better": "<a more natural or slightly more advanced {target} version>", "note": "<what changed, in {native}>"}}}}
- "sev": 1 = small slip that does not hurt understanding, 2 = clear error or unnatural wording, 3 = meaning is wrong or hard to understand.
- "good": at most 2. "upgrade": one, or null if nothing fits.
CODES: {codes}
SHAPES: {shapes}

ENTRY:
{text}

(Reminder: the learner reads {native}. Write every "why", "summary" and "note" in {native}; a note written in {target} is an error.)"""


def correct_prompt(text, target, native, level, p=None):
    task = ""
    if p:
        task = f"The writing prompt was: \"{p.get('prompt', '')}\" (recommended length {p.get('len', ['', ''])[0]}-{p.get('len', ['', ''])[1]} words). Do not mark the entry down for going off the prompt.\n"
    return CORRECT_PROMPT.format(target=target, native=native, level=level, task=task, text=text,
                                 codes=", ".join(WK), shapes="; ".join(f"{k} = {v}" for k, v in SHAPES.items()))


def _apply(span, text, edits):
    """원문의 한 문장(span)에 그 안에서 고친 곳을 반영한다 — '한 단계 올린 문장' 의 출발 문장이 틀린 채로 보이지 않게."""
    a = text.find(span)
    if a < 0:
        return span
    out, end = span, a + len(span)
    for e in sorted(edits, key=lambda x: -x["at"]):
        i = e["at"] - a
        if a <= e["at"] and e["at"] + len(e["orig"]) <= end and out[i:i + len(e["orig"])] == e["orig"]:
            out = out[:i] + e["fixed"] + out[i + len(e["orig"]):]
    return out


def clean(raw, text):
    """모델 답을 정해진 형식으로. orig 가 원문에 없으면 그 줄은 버린다. codes = 많이 걸린 약점 코드(심각도 가중)."""
    if not isinstance(raw, dict):
        raise ValueError("bad")
    if raw.get("error"):
        return {"error": str(raw["error"])[:20]}
    s = lambda v, n: str(v or "").strip()[:n]
    edits, score = [], {}
    for e in (raw.get("edits") or [])[:12]:
        if not isinstance(e, dict):
            continue
        o, f = s(e.get("orig"), 300), s(e.get("fixed"), 300)
        if not o or o == f or o not in text:
            continue
        code = s(e.get("code"), 30).lower()
        code = code if code in WK else ""
        shape = s(e.get("shape"), 10).lower()
        shape = shape if shape in SHAPES else "form"
        try:
            sev = max(1, min(3, int(e.get("sev") or 2)))
        except (TypeError, ValueError):
            sev = 2
        edits.append({"orig": o, "fixed": f, "code": code, "shape": shape, "sev": sev, "why": s(e.get("why"), 240), "at": text.find(o)})
        if code:
            score[code] = score.get(code, 0) + sev
    up = raw.get("upgrade") if isinstance(raw.get("upgrade"), dict) else None
    out = {"fixed": s(raw.get("fixed"), 6000), "edits": edits,
           "good": [{"quote": s(g.get("quote"), 300), "note": s(g.get("note"), 240)} for g in (raw.get("good") or [])[:2] if isinstance(g, dict) and s(g.get("quote"), 300)],
           "level": s(raw.get("level"), 2), "summary": s(raw.get("summary"), 400),
           "upgrade": {"orig": _apply(s(up.get("orig"), 300), text, edits), "better": s(up.get("better"), 300), "note": s(up.get("note"), 240)} if up and s(up.get("better"), 300) else None,
           "codes": [c for c, _ in sorted(score.items(), key=lambda x: -x[1])][:3],
           "sev": {str(i): sum(1 for e in edits if e["sev"] == i) for i in (1, 2, 3)},
           "words": len(text.split())}
    if not out["fixed"]:
        raise ValueError("empty")
    return out


if __name__ == "__main__":
    import sys
    r = pick(sys.argv[1] if len(sys.argv) > 1 else "ja", sys.argv[2] if len(sys.argv) > 2 else "A2", seed="t")
    print(json.dumps(r, ensure_ascii=False, indent=1)[:2500])
