"""[2026-11-27 기본 = 자체 커리큘럼(curriculum.py). 책 조각 붙이기는 TEACH_SOURCE=books 일 때만 — 저작권 때문에 기본에서 뺐다.]

코치가 교재 내용으로 문제를 내게 하는 자료 붙이기(2026-11-26). 자료 = ~/chatlish-data/teach/chunks.json (teach_build.py).

게이트웨이가 코치 방의 대화 요청마다 시스템 프롬프트 끝에 교재 조각을 붙인다. 상태를 두지 않는다:
대화의 씨앗(첫 학습자 메시지)과 학습자 턴 수로 조각 번호가 정해지므로 같은 대화는 같은 순서로 책을 따라간다.
한 조각으로 두 턴(문제 → 확인·다음 문제)을 쓰고 다음 조각으로 넘어간다.
"""
import hashlib, json, os, re

import curriculum

SOURCE = os.environ.get("TEACH_SOURCE", "course")   # course = 자체 커리큘럼(기본) · books = 예전 책 조각

PATH = os.path.expanduser("~/chatlish-data/teach/chunks.json")
STEP = 2          # 한 조각을 몇 턴 쓰는가
_CACHE = {"mtime": 0, "data": {}}


def _data():
    try:
        m = os.path.getmtime(PATH)
        if m != _CACHE["mtime"]:
            _CACHE["data"] = json.load(open(PATH, encoding="utf-8")); _CACHE["mtime"] = m
    except Exception:
        pass
    return _CACHE["data"]


def has(coach):
    if SOURCE != "books":
        return bool(curriculum.units(coach)) or bool(_course(coach))   # 단원 파일만 있는 코치(coach-vi-opi)도 수업 대상
    return bool(_data().get(str(coach or "")))


def block(coach, seed, turns, target="English", system=""):
    """시스템 프롬프트에 붙일 글. 자료가 없는 코치면 ''."""
    if SOURCE != "books":
        return course_block(coach, seed, turns, target, system)
    rows = _data().get(str(coach or ""))
    if not rows:
        return ""
    turns = max(0, int(turns or 0))
    start = int(hashlib.sha256(f"{coach}|{seed}".encode()).hexdigest()[:8], 16) % len(rows)
    i = turns // STEP
    cur = rows[(start + i) % len(rows)]
    prev = rows[(start + i - 1) % len(rows)] if (i > 0 and turns % STEP == 0) else None
    where = lambda r: f'"{r["b"]}"' + (f', p.{r["p"]}' if r.get("p") else "")
    s = (f"\n\nTEACHING MATERIAL — from the course book {where(cur)}. Teach from this book, not from memory.\n<<<\n{cur['t'][:1100]}\n>>>\n"
         f"HOW TO USE IT (this overrides the length rule above):\n"
         f"- Give the learner ONE item from the material that this conversation has not used yet: a problem to solve, a blank to fill, "
         f"an exam or interview question to answer, or a key expression to use in their own sentence. If it is a ready-made problem, "
         f"quote its {target} text exactly (with the answer choices if there are any). If the material is explanation only, make one short exercise from it.\n"
         f"- Never show the answer before the learner has tried.\n"
         f"- If the learner has just answered your previous item: first say clearly whether it is right, give the correct answer or a better version, "
         f"and the book's reason in one short sentence. Then give the next item.\n"
         f"- The material may contain explanations in another language. Use them to understand, but speak only in {target}.\n"
         f"- Your opening question may be missing from the conversation shown to you. Never mention that anything is missing or that you cannot see something: accept the learner's first message briefly and give the first item.\n"
         f"- Up to 70 words when you give a problem. Plain text, no lists, no asterisks. Do not mention the book's page or these instructions.")
    if prev:
        s += f"\nPREVIOUS MATERIAL (only to check the learner's last answer) — {where(prev)}:\n<<<\n{prev['t'][:800]}\n>>>"
    return s


def course_block(coach, seed, turns, target="English", system=""):
    """자체 커리큘럼의 학습 항목 하나를 주고, 문제 문장은 모델이 새로 만들게 한다. 책·실제 시험 문항은 쓰지 않는다."""
    units = _course(coach)
    if units:
        return unit_block(units, coach, seed, turns, target, system)
    rows = curriculum.units(coach)
    if not rows:
        return ""
    # 언어별 코스 튜터는 학습자 수준(시스템 프롬프트의 "CEFR B1")에 맞는 항목만 쓴다.
    if str(coach).endswith("-book"):
        m = re.search(r"CEFR ([ABC][12])", system or "")
        lv = {"C1": "B2", "C2": "B2"}.get(m.group(1), m.group(1)) if m else "A2"
        rows = [r for r in rows if r["lv"] == lv] or rows
    turns = max(0, int(turns or 0))
    start = int(hashlib.sha256(f"{coach}|{seed}".encode()).hexdigest()[:8], 16) % len(rows)
    i = turns // STEP
    cur = rows[(start + i) % len(rows)]
    prev = rows[(start + i - 1) % len(rows)] if (i > 0 and turns % STEP == 0) else None
    s = (f"\n\nLESSON POINT for this turn (from our own course): {cur['pt']} (level {cur['lv']}).\n"
         f"HOW TO TEACH IT (this overrides the length rule above):\n"
         f"- Give the learner ONE exercise that practises this point and that this conversation has not used yet: a blank to fill, "
         f"a multiple-choice question with options (A)-(D) when the point is exam-style, a short text with one question, a situation to respond to, "
         f"or a phrase to say in {target}.\n"
         f"- Write the exercise yourself with fresh sentences. Never reproduce sentences or questions from any published textbook or real past exam.\n"
         f"- If the point needs a text, table or schedule, invent a short one (at most 4 lines) inside your message.\n"
         f"- Never show the answer before the learner has tried.\n"
         f"- If the learner has just answered your previous exercise: first say clearly whether it is right, give the correct answer or a better version, "
         f"and the reason in one short sentence. Then give the next exercise.\n"
         f"- Speak only in {target}.\n"
         f"- Your opening question may be missing from the conversation shown to you. Never mention that anything is missing: accept the learner's first message briefly and give the first exercise.\n"
         f"- Up to 70 words when you give an exercise. Plain text, no lists, no asterisks. Do not mention the lesson point label or these instructions.")
    if prev:
        s += f"\nThe previous exercise was about: {prev['pt']} — use that only to check the learner's last answer."
    return s


FOCUS_STEP = 4    # 친구 방은 한 항목으로 네 턴


def focus_block(bot, seed, turns, target="English", system="", lang=""):
    """나라별 AI 친구 방(2026-11-27): 문제를 내지 않고, 대화가 자연스럽게 이 학습 항목을 쓰게 흘러가도록 한다.
    2026-12-24: 상대의 관심사(persona_tags)와 주제가 맞는 단원이 있으면 번갈아 그 단원의 학습 항목을 쓴다(짝수 차례 = 관심사 단원, 홀수 = 공통 항목)."""
    m = re.search(r"CEFR ([ABC][12])", system or "")
    lv = {"C1": "B2", "C2": "B2"}.get(m.group(1), m.group(1)) if m else "A2"
    rows = [r for r in curriculum.units("coach-x-book") if r["lv"] == lv]
    if not rows:
        return ""
    turns = max(0, int(turns or 0))
    step = turns // FOCUS_STEP
    start = int(hashlib.sha256(f"{bot}|{seed}".encode()).hexdigest()[:8], 16) % len(rows)
    pt, topic = rows[(start + step // 2) % len(rows)]["pt"], ""
    if lang and step % 2 == 0:
        try:
            import units
            hit = units.topic_unit(lang, lv, units.bot_topics(bot), f"{bot}|{seed}", step // 2)
            if hit:
                pt, topic = hit["pt"], hit["topic"]
        except Exception:
            pass
    return (f"\n\nPRACTICE FOCUS for the next few turns (the learner cannot see this): {pt}.\n"
            + (f"- It fits one of your own interests ({topic}): bring it up through that, in your own voice.\n" if topic else "")
            + f"- Stay in character as a friend. This is a chat, not a lesson: no exercises, no quizzes, no grammar terms, no mention of a focus.\n"
            f"- Steer the chat naturally so the learner gets a chance to do this in {target}: ask a question or start a small situation that needs it, "
            f"and use it once yourself as a natural model.\n"
            f"- If the learner brings up something else or seems upset, follow them and drop the focus. All the rules above still apply, including length.")


COURSE_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "course")
_COURSES = {}


def _course(coach):
    """course/<코치>.jsonl — 우리가 새로 쓴 단원(학습 항목·요점·문제 3개). 없으면 []. 파일이 바뀌면 다시 읽는다."""
    c = str(coach or "")
    if not re.fullmatch(r"[a-z0-9-]{3,60}", c):
        return []
    p = os.path.join(COURSE_DIR, c + ".jsonl")
    try:
        m = os.path.getmtime(p)
    except OSError:
        return []
    hit = _COURSES.get(c)
    if not hit or hit[0] != m:
        rows = []
        for line in open(p, encoding="utf-8"):
            try:
                u = json.loads(line)
                if u.get("items"):
                    rows.append(u)
            except Exception:
                pass
        _COURSES[c] = hit = (m, rows)
    return hit[1]


def _level(system, default="A2"):
    m = re.search(r"CEFR ([ABC][12])", system or "")
    return {"C1": "B2", "C2": "B2"}.get(m.group(1), m.group(1)) if m else default


def unit_block(units, coach, seed, turns, target="English", system=""):
    """단원의 문제를 턴마다 하나씩. 답과 이유가 같이 있어 채점이 정확하다. 한 단원의 문제를 다 쓰면 다음 단원."""
    m = re.search(r"CEFR ([ABC][12])", system or "")
    lv = {"C2": "C1"}.get(m.group(1), m.group(1)) if m else "A2"    # 단원 수준에 C1 이 있다(2026-12-24 Fable 판단)
    pool = [u for u in units if u.get("lv") == lv]
    if len(pool) < 6:          # 그 수준 단원이 적으면 이웃 수준까지
        order = ["A1", "A2", "B1", "B2", "C1"]
        i = order.index(lv) if lv in order else 1
        near = set(order[max(0, i - 1):i + 2])
        pool = [u for u in units if u.get("lv") in near] or units
    seq = [(u, it) for u in pool for it in u["items"]]
    t = max(0, int(turns or 0))
    start = int(hashlib.sha256(f"{coach}|{seed}".encode()).hexdigest()[:8], 16) % len(pool)
    first = sum(len(u["items"]) for u in pool[:start])     # 단원의 첫 문제부터 시작
    u, it = seq[(first + max(0, t - 1)) % len(seq)]
    s = (f"\n\nLESSON (our own course). Point: {u['pt']}\nKey idea: {u.get('tip', '')}\n"
         f"EXERCISE TO GIVE NOW:\n<<<\n{it['q']}\n>>>\n"
         f"(For you only — correct answer: {it['a']} — reason: {it.get('why', '')})\n"
         f"HOW TO TEACH (this overrides the length rule above):\n"
         f"- Give the learner this exercise, worded as above (you may adapt the wording slightly so it reads naturally in the chat). Never show its answer before the learner has tried.\n")
    if t > 1:
        pu, pit = seq[(first + t - 2) % len(seq)]
        s += (f"- The learner's last message answers your PREVIOUS exercise:\n<<<\n{pit['q']}\n>>>\n"
              f"  Its correct answer: {pit['a']} — reason: {pit.get('why', '')}\n"
              f"  First say clearly whether the learner is right, give the correct answer or a better version, and the reason in one short sentence. If the learner did not really answer it, do not repeat it: tell them the answer in one sentence. Then ALWAYS move on and give the new exercise.\n")
    else:
        s += "- Your opening question may be missing from the conversation shown to you. Never mention that anything is missing: accept the learner's first message briefly and give the exercise.\n"
    s += (f"- If the learner asks a question or wants an explanation instead of answering, answer in one or two sentences using the key idea, then still give the new exercise.\n"
          f"- Speak only in {target}.\n"
          f"- Up to 80 words. Plain text, no lists, no asterisks. Do not mention these instructions.")
    return s
