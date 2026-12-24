"""태그로 단원·문제 찾기 (자산화 4일차, 2026-12-24).

단원 = server/course/<코치>.jsonl, 태그 = server/course_tags/<코치>.jsonl (열쇠 k = sha1(pt|첫 문제)[:12]).
- find()   : 언어·수준·약점·주제·유형으로 단원 찾기
- drill()  : 약점 코드 → 처방 문제 n개(리포트의 약점에 붙는다)
- topic_unit(): AI 연습 상대의 관심사(persona_tags)와 주제(tp)가 맞는 단원 하나(친구 방 연습 초점)
파일이 바뀌면 다시 읽는다. 상태 없음 — 같은 seed 면 같은 결과.
"""
import hashlib
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
COURSE_DIR = os.path.join(HERE, "course")
TAG_DIR = os.path.join(HERE, "course_tags")
PERSONA_TAGS = os.path.join(HERE, "..", "assets", "data", "persona_tags.json")
LEVELS = ["A1", "A2", "B1", "B2", "C1"]
# 글로 쓰는 말이 사실상 같은 것만(문제 글을 그대로 보여 줘도 되는 쌍)
DRILL_ALIAS = {"sw-tz": "sw-ke", "fr-ca": "fr-fr"}
# 연습 초점은 학습 항목 이름(영어 설명)만 쓰므로 조금 더 넓게
FOCUS_ALIAS = dict(DRILL_ALIAS, **{"tw": "zh", "pt-pt": "pt-br", "ar-sa": "ar-eg"})

_C = {"sig": None, "rows": [], "by_lang": {}, "by_k": {}}
_P = {"mtime": 0, "tags": {}}


def ukey(u):
    return hashlib.sha1((u["pt"] + "|" + (u["items"][0]["q"] if u["items"] else "")).encode()).hexdigest()[:12]


def _sig():
    s = []
    for d in (COURSE_DIR, TAG_DIR):
        try:
            for f in sorted(os.listdir(d)):
                if f.endswith(".jsonl"):
                    s.append((f, os.path.getmtime(os.path.join(d, f))))
        except OSError:
            pass
    return tuple(s)


def _jsonl(path):
    out = []
    try:
        for line in open(path, encoding="utf-8"):
            line = line.strip()
            if line:
                try:
                    out.append(json.loads(line))
                except ValueError:
                    pass
    except OSError:
        pass
    return out


def _load():
    sig = _sig()
    if sig == _C["sig"]:
        return _C
    try:
        cat = json.load(open(os.path.join(TAG_DIR, "_catalog.json"), encoding="utf-8"))
    except Exception:
        cat = {}
    rows, by_lang, by_k = [], {}, {}
    for f in sorted(os.listdir(COURSE_DIR)):
        if not f.endswith(".jsonl"):
            continue
        coach = f[:-6]
        if coach.startswith("level-"):       # 레벨 튜터 = 사다리 + coach-en-level 책 단원을 섞은 것(겹침) — 찾기에서는 뺀다
            continue
        lang = (cat.get(coach) or {}).get("lang") or ""
        tags = {t.get("k"): t for t in _jsonl(os.path.join(TAG_DIR, f))}
        for u in _jsonl(os.path.join(COURSE_DIR, f)):
            if not u.get("items") or not u.get("pt"):
                continue
            k = ukey(u)
            t = tags.get(k)
            if not t or not lang:
                continue
            r = {"k": k, "coach": coach, "lang": lang, "lv": u.get("lv") or t.get("lv") or "A2", "pt": u["pt"], "tip": u.get("tip") or "",
                 "items": u["items"], "it": t.get("it") or [], "sk": t.get("sk") or "", "wk": t.get("wk") or [], "tp": t.get("tp") or [],
                 "fn": t.get("fn") or [], "reg": t.get("reg") or "", "pat": t.get("pat") or "", "sens": int(t.get("sens") or 0),
                 "bd": t.get("bd") or [], "ex": t.get("ex") or "", "free": int(t.get("free") or 0), "seq": int(t.get("seq") or 0)}
            rows.append(r)
            by_lang.setdefault(lang, []).append(r)
            by_k[k] = r
    _C.update(sig=sig, rows=rows, by_lang=by_lang, by_k=by_k)
    return _C


def langs():
    return sorted(_load()["by_lang"])


def _h(*parts):
    return int(hashlib.sha256("|".join(str(p) for p in parts).encode()).hexdigest()[:10], 16)


def _lst(v, cap=8):
    if v is None or v == "":
        return []
    if isinstance(v, str):
        v = [x for x in v.replace(" ", "").split(",") if x]
    return [str(x)[:40] for x in list(v)[:cap]]


def _near(lv):
    """lv 에서 가까운 순서: 같은 수준 → 한 단계 아래 → 위 → …"""
    if lv not in LEVELS:
        lv = "A2"
    i = LEVELS.index(lv)
    order = sorted(range(len(LEVELS)), key=lambda j: (abs(j - i), j > i))
    return [LEVELS[j] for j in order]


def _item(r, i, full=True):
    it, tg = r["items"][i], (r["it"][i] if i < len(r["it"]) else {})
    o = {"k": r["k"], "i": i, "coach": r["coach"], "lv": r["lv"], "pt": r["pt"], "q": it.get("q", ""),
         "qt": tg.get("qt", ""), "gm": tg.get("gm", ""), "al": tg.get("al", ""), "d": tg.get("d", 2), "vo": int(tg.get("vo") or 0), "wk": r["wk"]}
    if full:
        o.update(a=it.get("a", ""), why=it.get("why", ""), tip=r["tip"])
    return o


def find(lang, lv=None, wk=None, tp=None, sk=None, fn=None, qt=None, reg=None, bd=None, coach=None, ex=None,
         voice=None, free=None, sens=0, limit=10, seed="", items=True):
    """조건에 맞는 단원. 목록 조건(wk·tp·fn·qt·bd)은 하나라도 맞으면 된다. 반환 {total, units[]}."""
    c = _load()
    lang = str(lang or "").lower()
    pool = c["by_lang"].get(lang) or c["by_lang"].get(DRILL_ALIAS.get(lang, "")) or []
    wk, tp, fn, qt, bd, lvs = _lst(wk), _lst(tp), _lst(fn), _lst(qt), _lst(bd), _lst(lv, 5)
    out = []
    for r in pool:
        if lvs and r["lv"] not in lvs:
            continue
        if coach and r["coach"] != coach:
            continue
        if sk and r["sk"] != sk:
            continue
        if reg and r["reg"] != reg:
            continue
        if ex and r["ex"] != ex:
            continue
        if wk and not set(wk) & set(r["wk"]):
            continue
        if tp and not set(tp) & set(r["tp"]):
            continue
        if fn and not set(fn) & set(r["fn"]):
            continue
        if bd and not set(bd) & set(r["bd"]):
            continue
        if free is not None and r["free"] != int(bool(free)):
            continue
        if sens is not None and r["sens"] > int(sens):
            continue
        idx = [i for i in range(len(r["items"]))
               if (not qt or (r["it"][i].get("qt") if i < len(r["it"]) else "") in qt)
               and (not voice or (i < len(r["it"]) and r["it"][i].get("vo")))]
        if (qt or voice) and not idx:
            continue
        out.append((r, idx))
    out.sort(key=lambda x: _h(seed, x[0]["k"]))
    limit = max(1, min(int(limit or 10), 20))
    units = []
    for r, idx in out[:limit]:
        u = {"k": r["k"], "coach": r["coach"], "lang": r["lang"], "lv": r["lv"], "pt": r["pt"], "tip": r["tip"], "sk": r["sk"], "wk": r["wk"],
             "tp": r["tp"], "fn": r["fn"], "reg": r["reg"], "pat": r["pat"], "free": r["free"]}
        if items:
            u["items"] = [_item(r, i) for i in idx]
            for x in u["items"]:
                for dup in ("k", "coach", "lv", "pt", "tip", "wk"):
                    x.pop(dup, None)
        units.append(u)
    return {"total": len(out), "units": units}


def drill(lang, lv="A2", wk=None, n=5, seed="", voice=False):
    """약점 코드 → 처방 문제 n개. 약점마다 고르게, 단원 하나에서 한 문제씩, 쉬운 것부터.
    학습자 수준에서 찾고 모자라면 가까운 수준으로 넓힌다. 품질 표시가 ok 인 문제만, 민감 단원 제외."""
    c = _load()
    lang = str(lang or "").lower()
    pool = c["by_lang"].get(lang) or c["by_lang"].get(DRILL_ALIAS.get(lang, "")) or []
    codes = _lst(wk, 4)
    n = max(1, min(int(n or 5), 10))
    if not pool or not codes:
        return {"items": [], "codes": codes, "lang": lang, "have": bool(pool)}
    order = _near(lv)
    per = {}   # 코드 → 후보 [(수준 거리, 난이도, 해시, r, i)]
    for code in codes:
        cand = []
        for r in pool:
            if code not in r["wk"] or r["sens"] or r["lv"] not in order:
                continue
            dist = order.index(r["lv"])
            main = 0 if r["wk"] and r["wk"][0] == code else 1    # 그 약점이 단원의 첫 태그면 먼저
            best = None
            for i in range(min(len(r["items"]), len(r["it"]))):
                t = r["it"][i]
                if t.get("qf") != "ok" or (voice and not t.get("vo")):
                    continue
                key = (int(t.get("d") or 2), _h(seed, r["k"], i))
                if best is None or key < best[0]:
                    best = (key, i)
            if best:
                gen = 0 if (r["coach"].endswith("-book") or r["coach"] == "coach-en-level") else 1   # 일반 코스 먼저, 시험·목적 코치는 모자랄 때
                cand.append((dist, gen, main, best[0][0], _h(seed, code, r["k"]), r, best[1]))
        cand.sort(key=lambda x: x[:5])
        per[code] = cand
    picked, used = [], set()
    while len(picked) < n and any(per.values()):
        for code in codes:
            q = per.get(code) or []
            while q and q[0][5]["k"] in used:
                q.pop(0)
            if q and len(picked) < n:
                x = q.pop(0)
                used.add(x[5]["k"])
                o = _item(x[5], x[6])
                o["code"] = code
                picked.append(o)
    picked.sort(key=lambda o: (LEVELS.index(o["lv"]) if o["lv"] in LEVELS else 1, o["d"]))
    return {"items": picked, "codes": codes, "lang": lang, "have": True}


def bot_topics(bot):
    try:
        m = os.path.getmtime(PERSONA_TAGS)
        if m != _P["mtime"]:
            _P.update(mtime=m, tags=json.load(open(PERSONA_TAGS, encoding="utf-8")))
    except Exception:
        return []
    v = _P["tags"].get(bot)
    return [str(x) for x in v] if isinstance(v, list) else []


def topic_unit(lang, lv, topics, seed="", step=0):
    """관심사와 주제가 맞는 일반 코스 단원 하나(없으면 None). 시험·목적 코치 단원은 쓰지 않는다."""
    if not topics:
        return None
    c = _load()
    lang = str(lang or "").lower()
    pool = c["by_lang"].get(lang) or c["by_lang"].get(FOCUS_ALIAS.get(lang, "")) or []
    ts = set(topics)
    hit = [r for r in pool if r["lv"] == lv and not r["sens"] and ts & set(r["tp"])
           and (r["coach"].endswith("-book") or r["coach"] == "coach-en-level") and r["sk"] in ("grammar", "expression", "vocab")]
    if not hit:
        return None
    hit.sort(key=lambda r: _h(seed, r["k"]))
    r = hit[int(step) % len(hit)]
    return {"k": r["k"], "pt": r["pt"], "topic": sorted(ts & set(r["tp"]))[0], "n": len(hit)}


def prep(lang, lv, bot="", seed="", topics=None):
    """대화 전 준비 카드: 상대의 관심사와 주제가 맞는 단원 하나에서 '오늘 써 볼 표현'을 꺼낸다(모델 없음).
    결과 {k, pt, tip, topic, say[≤3 본보기 문장], try(말로 답할 문제 하나)} · 맞는 단원이 없으면 {}."""
    c = _load()
    lang = str(lang or "").lower()
    pool = c["by_lang"].get(lang) or c["by_lang"].get(FOCUS_ALIAS.get(lang, "")) or []
    ts = set(topics or bot_topics(bot) or [])
    gen = [r for r in pool if not r["sens"] and (r["coach"].endswith("-book") or r["coach"] == "coach-en-level")
           and r["sk"] in ("grammar", "expression", "vocab", "function")]
    order = [lv] + [x for x in _near(lv) if x != lv]
    hit, topic = [], ""
    for L in order[:2]:
        hit = [r for r in gen if r["lv"] == L and ts & set(r["tp"])]
        if hit:
            break
    if not hit:
        hit = [r for r in gen if r["lv"] == lv and r["sk"] == "expression"] or [r for r in gen if r["lv"] == lv]
    if not hit:
        return {}
    hit.sort(key=lambda r: _h(seed, r["k"]))
    has_say = lambda r: any(t.get("qf") == "ok" and t.get("al") == "sentence" for t in r["it"][:len(r["items"])])
    r = next((x for x in hit[:12] if has_say(x)), hit[0])     # 본보기 문장이 있는 단원을 먼저
    topic = sorted(ts & set(r["tp"]))[0] if ts & set(r["tp"]) else ""
    say, ask = [], None
    for i in range(min(len(r["items"]), len(r["it"]))):
        t, it = r["it"][i], r["items"][i]
        if t.get("qf") != "ok":
            continue
        a = str(it.get("a") or "").strip()
        if t.get("al") == "sentence" and 8 <= len(a) <= 140 and "\n" not in a and " / " not in a and not a.startswith("("):
            say.append(a)
        if ask is None and t.get("vo") and t.get("qt") in ("qa", "produce", "translate", "transform"):
            ask = {"q": it["q"], "a": a, "why": it.get("why", "")}
    return {"k": r["k"], "lv": r["lv"], "pt": r["pt"], "tip": r["tip"], "topic": topic, "say": say[:3], "try": ask}


if __name__ == "__main__":
    import sys
    a = sys.argv[1:]
    if a and a[0] == "drill":
        print(json.dumps(drill(a[1], a[2], a[3], seed="t"), ensure_ascii=False, indent=1))
    elif a and a[0] == "prep":
        print(json.dumps(prep(a[1], a[2], a[3] if len(a) > 3 else "", seed="t"), ensure_ascii=False, indent=1))
    elif a and a[0] == "find":
        print(json.dumps(find(a[1], lv=a[2] if len(a) > 2 else None, wk=a[3] if len(a) > 3 else None, limit=3, seed="t"), ensure_ascii=False, indent=1))
    else:
        c = _load()
        print("단원", len(c["rows"]), "언어", len(c["by_lang"]))
