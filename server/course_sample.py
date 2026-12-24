"""코치 단원 쓰기의 1단계 — 책 조각 표본 뽑기(2026-11-27). 방법 전체는 app/docs/COURSE_RUNBOOK.md.

사용: python3 course_sample.py <회차> [코치 id ...]
  회차 1 = 2026-11-27 에 쓴 표본(다시 만들어도 같은 결과). 회차 2 이상은 앞 회차가 읽지 않은 조각만 고르게 뽑는다.
결과(~/chatlish-data/teach/samples/):
  <코치>_<묶음>.txt      하위 작업이 읽을 표본(묶음 = 1회차 "1"·"2", 그 뒤 "r2a"·"r2b" …)
  manifest_r<회차>.json  어느 책 몇 쪽의 몇 번째 조각을 뽑았는지(출처 기록의 근거)
  prompts_r<회차>.md     하위 작업에 그대로 줄 지시문(묶음마다 하나)
"""
import json, os, sys

HOME = os.path.expanduser("~/chatlish-data/teach")
SAMPLES, OUT = HOME + "/samples", HOME + "/course_out"
BRIEF = os.path.join(os.path.dirname(os.path.abspath(__file__)), "course_brief.md")
PER, MINLEN = 60, 350        # 묶음당 조각 수, 이보다 짧은 조각은 뺀다
KO = "Explanations in the excerpts are mostly Korean."
# 코치 → (설명, 학습 언어 지시, 묶음당 단원 수)
DESC = {
 "coach-toeic": ("TOEIC Listening & Reading exam coach.", "English", 40),
 "coach-toeic-speaking": ("TOEIC Speaking exam coach (speaking tasks; pictures must be described in words since the chat has no images).", "English", 40),
 "coach-opic": ("OPIc speaking interview coach (interview-style questions and role-plays; model answers as \"a\").", "English", 40),
 "coach-ielts": ("IELTS coach (speaking parts 1-3, plus vocabulary/grammar the sample teaches).", "English", 40),
 "coach-interview": ("English job-interview coach (interview questions, answer structures, useful expressions; model answers as \"a\").", "English", 40),
 "coach-business": ("Business English coach (meetings, email, phone, negotiation, workplace expressions).", "English", 40),
 "coach-travel": ("Travel English coach (airport, hotel, restaurant, transport, shopping, problems while travelling).", "English", 40),
 "coach-en-level": ("General English level tutor for everyday conversation (grammar, sentence patterns, phrasal verbs, idioms, useful everyday expressions). The units are later split by \"lv\" into separate A1, A2, B1 and B2 tutors, so set \"lv\" carefully and aim for a spread: at least 8 units at each of A1, A2, B1, B2 when the sample allows.", "English. " + KO, 40),
 "coach-ja-business": ("Business Japanese coach (keigo, phone, email, meetings, visiting clients).", "Japanese. " + KO, 40),
 "coach-ja-jlpt": ("JLPT exam coach (vocabulary, kanji reading, grammar, short reading; JLPT-style multiple choice).", "Japanese. In \"pt\", say which JLPT level (N5-N1) the point belongs to. " + KO, 40),
 "coach-zh-hsk": ("HSK exam coach (vocabulary, grammar, sentence ordering, short reading; HSK-style tasks).", "Mandarin Chinese in Simplified characters. In \"pt\", say which HSK level (1-6) the point belongs to. " + KO, 40),
}
LANG = {  # 언어별 코스 튜터(coach-<언어>-book)
 "tr": "Turkish", "ar-eg": "Arabic — use Modern Standard Arabic unless the sample clearly teaches a dialect; write in Arabic script",
 "fa": "Persian, in Persian script", "hi": "Hindi, in Devanagari", "ru": "Russian", "pl": "Polish", "ja": "Japanese",
 "zh": "Mandarin Chinese in Simplified characters (no pinyin unless a point needs it)",
 "el": "Modern Greek, in Greek script. NOTE: the sample also contains Romanian material by mistake — ignore every non-Greek excerpt",
 "ur": "Urdu, in Urdu (Nastaliq/Arabic) script", "fil": "Filipino",
 "cs": "Czech. NOTE: the sample also contains Slovak material — use it only as a hint for topics and write everything in Czech",
 "bg": "Bulgarian, in Cyrillic", "hr": "Croatian (Latin script). NOTE: the sample also contains Serbian material — use it only as a hint for topics and write everything in standard Croatian",
 "he": "Modern Hebrew, in Hebrew script without vowel points (add points only where a point needs them)",
 "vi": "Vietnamese (with full diacritics)", "fr-fr": "French (France)", "nl": "Dutch", "de": "German", "ro": "Romanian (with diacritics)", "sv": "Swedish",
 "es-mx": "Spanish (Latin American / Mexican usage: ustedes, no vosotros)", "it": "Italian", "id": "Indonesian (Bahasa Indonesia)",
 "hu": "Hungarian", "fi": "Finnish", "sk": "Slovak (write everything in Slovak, not Czech)",
 "sr": "Serbian, in Cyrillic script (standard Serbian, ekavian). The sample book may show Latin script or Croatian/Bosnian variants — write in Serbian Cyrillic",
 "sw-ke": "Swahili (standard Kiswahili as used in Kenya and Tanzania)",
 "th": "Thai, in Thai script (no romanization unless a point needs it)", "pt-br": "Portuguese (Brazilian usage and spelling)",
}


def desc(coach):
    if coach in DESC:
        return DESC[coach]
    code = coach[len("coach-"):-len("-book")]
    name = LANG[code]
    return (f"{name.split(',')[0].split('.')[0].split(' —')[0].split(' (')[0]} course tutor (general course, beginner to upper-intermediate).", name + ". " + KO, 40)


def phase(r):
    """회차마다 다른 자리에서 뽑게 하는 어긋남: 1→0, 2→1/2, 3→1/4, 4→3/4, 5→1/8 …"""
    n, f, x = r - 1, 0.5, 0.0
    while n:
        if n & 1:
            x += f
        n >>= 1; f /= 2
    return x


def main():
    r = int(sys.argv[1]); only = set(sys.argv[2:])
    data = json.load(open(HOME + "/chunks.json", encoding="utf-8"))
    os.makedirs(SAMPLES, exist_ok=True); os.makedirs(OUT, exist_ok=True)
    # 앞 회차가 읽은 조각. 조각 번호는 그 회차의 chunks.json 기준이라, 책을 더 넣어 chunks.json 을 다시 만들면 번호가 밀린다.
    # 그래서 (책, 글 앞부분)으로 바꿔 비교한다. 1~5회차는 chunks_r5.json(11-26 판), 6회차부터는 chunks_r<회차>.json 이 그 회차의 판.
    def snap(q):
        for f in (f"{HOME}/chunks_r{q}.json", f"{HOME}/chunks_r5.json" if q <= 5 else ""):
            if f and os.path.exists(f):
                return json.load(open(f, encoding="utf-8"))
        return data
    seen, snaps = {}, {}
    base = json.load(open(f"{HOME}/chunks_r5.json", encoding="utf-8")) if os.environ.get("NEW_BOOKS_ONLY") else {}
    for q in range(1, r):
        p = f"{SAMPLES}/manifest_r{q}.json"
        if os.path.exists(p):
            key = f"{HOME}/chunks_r{q}.json" if os.path.exists(f"{HOME}/chunks_r{q}.json") else ("r5" if q <= 5 else "now")
            old = snaps.setdefault(key, snap(q))
            for c, parts in json.load(open(p, encoding="utf-8")).items():
                for rows in parts.values():
                    for x in rows:
                        if x[2] < len(old.get(c, [])):
                            o = old[c][x[2]]; seen.setdefault(c, set()).add((o["b"], o["t"][:160]))
    man, prompts = {}, [f"# 코치 단원 쓰기 지시문 — {r}회차\n\n묶음마다 하위 작업 하나(범용)에 아래 글을 그대로 준다. 끝나면 `python3 course_build.py`.\n"]
    for c, rows in data.items():
        if only and c not in only:
            continue
        good = [i for i, x in enumerate(rows) if len(x["t"]) >= MINLEN]
        nb = int(os.environ.get('BATCHES') or (2 if len(rows) > 1500 else 1))
        n = min(len(good), PER * nb); step = len(good) / n
        idx = [good[int((i + phase(r)) * step) % len(good)] for i in range(n)]
        sc = seen.get(c, set())
        good = [i for i in good if (rows[i]["b"], rows[i]["t"][:160]) not in sc]
        if os.environ.get("ONLY_BOOKS"):       # 제목에 이 말이 든 책만(쉼표로 여러 개)
            want = [w for w in os.environ["ONLY_BOOKS"].split(",") if w]
            good = [i for i in good if any(w in rows[i]["b"] for w in want)]
        if os.environ.get("NEW_BOOKS_ONLY"):   # 새로 들어온 책만(기준 판 chunks_r5.json 에 없던 책)
            ob = {x["b"] for x in base.get(c, [])}
            good = [i for i in good if rows[i]["b"] not in ob]
        if len(good) < 15:
            print(c, "남은 조각이 적어 건너뜀"); continue
        n = min(len(good), PER * nb); step = len(good) / n
        idx = list(dict.fromkeys(good[int((i + phase(r)) * step) % len(good)] for i in range(n)))
        if len(idx) < 15:
            print(c, "남은 조각이 적어 건너뜀"); continue
        what, target, units = desc(c)
        for k in range(nb):
            part = idx[k::nb]
            name = str(k + 1) if r == 1 else f"r{r}{'abcdefgh'[k]}"
            f = f"{SAMPLES}/{c}_{name}.txt"
            open(f, "w", encoding="utf-8").write("\n".join(f"=== CHUNK {j + 1} ===\n{rows[i]['t'][:1100]}\n" for j, i in enumerate(part)))
            man.setdefault(c, {})[name] = [[rows[i]["b"], rows[i].get("p") or "", i] for i in part]
            u = max(20, round(units * len(part) / PER))
            prompts.append(f"## {c} · {name}\n\n```\nRead the brief at {BRIEF} and follow it exactly.\nCoach: {what} Target language: {target}\n"
                           f"Sample file (read ALL chunks in full, in parts if large — do not skim): {f}\nWrite {u} units to: {OUT}/{c}_{name}.jsonl\n"
                           + ("Another writer covers a different sample for the same coach; just cover yours.\n" if nb > 1 else "")
                           + ("Earlier rounds already wrote units for this coach; prefer points that are less basic and less likely to be covered already.\n" if r > 1 else "") + "```\n")
    json.dump(man, open(f"{SAMPLES}/manifest_r{r}.json", "w", encoding="utf-8"), ensure_ascii=False)
    json.dump(data, open(f"{HOME}/chunks_r{r}.json", "w", encoding="utf-8"), ensure_ascii=False)   # 이 회차 번호의 기준 판
    open(f"{SAMPLES}/prompts_r{r}.md", "w", encoding="utf-8").write("\n".join(prompts))
    print(f"{r}회차: 코치 {len(man)} · 묶음 {sum(len(v) for v in man.values())} · 조각 {sum(len(x) for v in man.values() for x in v.values())}")


if __name__ == "__main__":
    main()
