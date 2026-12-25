#!/usr/bin/env python3
"""Chatlish 로컬 LLM 게이트웨이 (2026-11-22, M6 에서 상시 실행).

인터넷(talkverse.uk Worker) → [터널] → 이 게이트웨이(127.0.0.1) → [Tailscale] → PC 2060 Ollama.
PC 의 Ollama 는 무인증이라 직접 내놓지 않는다. 이 게이트웨이가 유일한 문이다:
  - `Authorization: Bearer <CHATLISH_LLM_KEY>` 가 맞아야 통과 (키는 Doppler keys/prd, Worker 시크릿 LLM_KEY 와 같은 값)
  - `POST /v1/chat`(대화)·`/v1/flashcards`(카드, 3090)·`/v1/memory`(기억 메모, 2060)만 받는다. 모델·토큰 상한은 여기서 고정 — 호출자가 다른 모델·긴 생성을 시킬 수 없다.
  - 동시 처리 상한(초과분은 503 → Worker 가 Claude 로 폴백), 본문 64KB 상한.
환경변수: CHATLISH_LLM_KEY(필수) · LLM_UPSTREAM(주력 GB10) · LLM_BACKUP_UPSTREAM(보조 2060) · LLM_MODEL · LLM_BACKUP_MODEL
          · TR_MODEL · TR_BACKUP_MODEL · LLM_PORT(기본 8791) · LLM_MAX_CONCURRENCY(기본 6)
"""
import base64, hashlib, hmac, json, os, re, subprocess, sys, threading, time, urllib.error, urllib.request
import lookup
import units
import diary
import teach  # 파서 라우팅·룩업 수집(같은 폴더 lookup.py)
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

KEY = os.environ.get("CHATLISH_LLM_KEY", "")
# 2026-11-25 사용자 지시: GB10(ASUS GX10, Ollama 100.84.94.23:11434)이 대화·번역 주력, PC 2060 은 보조(백업).
# 모델 핸들 = (서버 주소, 모델 이름). Qwen 계열은 쓰지 않는다(사용자 지시 2026-11-22).
UPSTREAM = os.environ.get("LLM_UPSTREAM", "http://100.84.94.23:11434")
BACKUP_UPSTREAM = os.environ.get("LLM_BACKUP_UPSTREAM", "http://100.127.143.37:11434")
# 2026-11-25 GB10 실측(새 친구 프롬프트, 9개 언어 20턴): gemma4:31b-it-qat 중앙값 2.6초·최대 4.2초·12.6 tok/s·질문 하나 20/20,
# llama3.3:70b 는 중앙값 7.2초·8초 초과 8/20·5.0 tok/s·칸나다어 잘림 → 대화는 Gemma 4 31B.
CHAT = (UPSTREAM, os.environ.get("LLM_MODEL", "gemma4:31b-it-qat"))              # 주력 대화
CHAT_BACKUP = (BACKUP_UPSTREAM, os.environ.get("LLM_BACKUP_MODEL", "gemma3:4b"))  # 보조 대화(전 언어)
# 2026-12-03 기계 나누기 준비(M5 Ultra 1월 도착): 번역·리포트·대화 둘째 상대를 대화 주력과 다른 서버로 돌릴 수 있게 했다.
# 아래 환경변수를 주지 않으면 예전과 똑같이 전부 LLM_UPSTREAM 한 곳으로 간다.
#   TR_UPSTREAM           번역·플래시카드 서버(기본 = LLM_UPSTREAM)
#   LLM_SECOND_UPSTREAM   대화 둘째 상대 — 주력이 답을 못 하면 여기로, 그다음이 2060 보조
#   REPORT_UPSTREAMS      리포트 서버 목록 "주소[=모델][#동시][@ctx]" 를 쉼표로. 예: http://100.84.94.23:11434#4,http://100.127.143.37:11435@4096
#                         덜 바쁜 쪽으로 보내고, 하나도 못 쓰면 예전처럼 대화 모델로 한 번에 한 장.
TR_UPSTREAM = os.environ.get("TR_UPSTREAM") or UPSTREAM
SECOND_UPSTREAM = os.environ.get("LLM_SECOND_UPSTREAM", "")
CHAT_SECOND = (SECOND_UPSTREAM, os.environ.get("LLM_SECOND_MODEL") or CHAT[1]) if SECOND_UPSTREAM else None
TR = (TR_UPSTREAM, os.environ.get("TR_MODEL", "translategemma:27b"))                 # 주력 번역·플래시카드
TR_BACKUP = (BACKUP_UPSTREAM, os.environ.get("TR_BACKUP_MODEL", "translategemma:4b"))
# 빠른 번역(2026-11-28 3종 비교): GB10 12B — 2060 4B 와 속도가 같고(평균 1.0초) 품질은 더 낫다. 27B 는 평균 2.1초.
TR_FAST = (TR_UPSTREAM, os.environ.get("TR_FAST_MODEL", "translategemma:12b"))
CJK = {"ko", "ja", "zh", "tw"}
GB10_CTX = int(os.environ.get("LLM_CTX", "8192"))  # GB10 Ollama 의 OLLAMA_CONTEXT_LENGTH 와 같아야 한다


def ctx(url, backup=4096):
    """컨텍스트 크기. Ollama 는 요청의 num_ctx 가 올라와 있는 것과 다르면 모델을 통째로 다시 올린다(2026-11-25 GB10 하루 22회).
    GB10 은 앱 번역·TaxQA 가 서버 기본값(8192)으로 부르므로 게이트웨이도 전부 그 값에 맞춘다. 2060 은 메모리가 작아 예전 값 유지."""
    return CTX_BY_URL.get(url, backup)


def _report_specs(raw):
    out = []
    for part in [x.strip() for x in (raw or "").split(",") if x.strip()]:
        m = re.match(r"^(https?://[^=#@]+)(?:=([^#@]+))?(?:#(\d+))?(?:@(\d+))?$", part)
        if not m:
            sys.stderr.write("REPORT_UPSTREAMS: 못 읽는 항목 %r\n" % part)
            continue
        url = m.group(1).rstrip("/")
        out.append({"h": (url, m.group(2) or CHAT[1]), "par": max(1, int(m.group(3) or 1)), "ctx": int(m.group(4) or 0), "busy": 0})
    return out


REPORT_HANDLES = _report_specs(os.environ.get("REPORT_UPSTREAMS", ""))
for _r in REPORT_HANDLES:
    _r["sem"] = threading.BoundedSemaphore(_r["par"])
CTX_BY_URL = {u: GB10_CTX for u in (UPSTREAM, TR_UPSTREAM, SECOND_UPSTREAM) if u}
for _r in REPORT_HANDLES:   # 같은 서버를 대화·번역과 같이 쓰면 그 값(다르면 모델이 다시 올라간다), 따로 쓰면 적은 값 또는 4096
    CTX_BY_URL.setdefault(_r["h"][0], _r["ctx"] or 4096)
NAMES = {"100.84.94.23:11434": "gb10", "100.127.143.37:11434": "2060", "100.127.143.37:11435": "3090"}
NAMES.update(dict(x.split("=", 1) for x in os.environ.get("BACKEND_NAMES", "").split(",") if "=" in x))   # 예: 100.x.y.z:11434=m5


def name_of(url):
    host = re.sub(r"^https?://", "", url or "").rstrip("/")
    return NAMES.get(host) or ("gb10" if url == UPSTREAM and not os.environ.get("BACKEND_NAMES") else host)


PORT = int(os.environ.get("LLM_PORT", "8791"))
SLOTS = threading.BoundedSemaphore(int(os.environ.get("LLM_MAX_CONCURRENCY", "6")))
MAX_BODY = 64 * 1024
MAX_AUDIO_BODY = 1024 * 1024   # 음성 메시지(30초 AAC ≈ 150KB, base64) — 넉넉히 1MB
TILES_GB10 = os.environ.get("TILES_GB10", "http://100.84.94.23:8796")   # GB10 사용자 서비스 chatlish-tiles(pmtiles serve, ~/chatlish-tiles/data/planet.pmtiles)
FACE_URL = os.environ.get("FACE_URL", "http://100.84.94.23:8795")   # GB10 컨테이너 chatlish-face(YuNet + SFace), server/face/
MAX_PHOTO_BODY = 3 * 1024 * 1024   # 사진 세 장(각 1024px JPEG ≈ 200KB, base64)
STT_URL = os.environ.get("STT_URL", "http://100.84.94.23:8793")   # GB10 컨테이너 chatlish-stt(Whisper large-v3), server/stt/
MAX_TOKENS = 120
CARD_SLOTS = threading.BoundedSemaphore(2)
CARD_USED = [TR[1]]
LANG = {"en": "English", "ko": "Korean", "ja": "Japanese", "zh": "Chinese (Simplified)", "tw": "Chinese (Traditional)",
        "vi": "Vietnamese", "id": "Indonesian", "th": "Thai"}
CARD_PROMPT = ("From this {target} practice chat, pick at most {n} expressions a CEFR {lv} {native}-speaking learner should memorise.\n"
  "Prefer short reusable chunks (2-6 words) over whole sentences. Take natural phrases the PARTNER used. "
  "If the LEARNER said something wrong, give the corrected natural {target} as the front. Skip trivial words.\n"
  "For each: \"front\" = the {target} chunk; \"back\" = its meaning in {native}, written like a dictionary entry "
  "(short noun phrase or plain dictionary form, no polite endings, no imperatives); \"example\" = one new short {target} sentence using it.\n"
  "Return only JSON: {{\"cards\":[{{\"front\":\"\",\"back\":\"\",\"example\":\"\"}}]}}\n\nCHAT:\n{chat}")


# ---- Claude API 키 두 개 + 사용량(2026-12-10) ----
# 주 키(ANTHROPIC_API_KEY)로 쓴 돈이 예산의 80% 를 넘으면 둘째 키(Doppler ANTHROPIC_API_KEY_JHAHA)로 넘어간다.
# 어느 키를 쓸지와 쓴 양은 Worker(D1 cl_api_spend, talkverse-uk src/apispend.js)가 한 곳에서 센다 — 1분마다 묻고, 부를 때마다 알린다.
SPEND_URL = os.environ.get("SPEND_URL", "https://talkverse.uk/api/people/admin/")
_SLOT = {"slot": "a", "at": 0.0}


def _spend_post(action, body, timeout=8):
    req = urllib.request.Request(SPEND_URL + action, json.dumps(body).encode(), {
        "content-type": "application/json", "authorization": "Bearer " + (os.environ.get("CHATLISH_ADMIN_KEY") or os.environ.get("CHATLISH_LLM_KEY", "")), "user-agent": "chatlish-gateway"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.load(r)


def _slot():
    if time.time() - _SLOT["at"] > 60:
        _SLOT["at"] = time.time()
        try:
            st = _spend_post("apispend-state", {})
            _SLOT["slot"] = "b" if st.get("slot") == "b" else "a"
            _SLOT["stop"] = bool(st.get("stop"))      # 상한(API_HARD_CAP_USD)에 닿으면 유료 API 를 부르지 않는다
        except Exception:
            pass
    return _SLOT["slot"]


def _akey(slot):
    return os.environ.get("ANTHROPIC_API_KEY_JHAHA" if slot == "b" else "ANTHROPIC_API_KEY", "")


_CTX = threading.local()   # 요청마다: who = 호출 주체(app·test·anon, Worker 가 x-who 헤더로 알린다)


def anthropic_call(payload, timeout=30, kind="other"):
    """Claude 를 부른다. 고른 키가 인증·잔액·한도 오류를 내면 다른 키로 한 번 더. 쓴 토큰은 뒤에서 Worker 에 알린다."""
    slot = _slot()
    if _SLOT.get("stop"):
        raise RuntimeError("api budget reached")
    if not _akey(slot):
        slot = "b" if slot == "a" else "a"
    if not _akey(slot):
        raise RuntimeError("no anthropic key")
    data = json.dumps(payload).encode()
    last = None
    for s in (slot, "b" if slot == "a" else "a"):
        key = _akey(s)
        if not key:
            continue
        try:
            with urllib.request.urlopen(urllib.request.Request("https://api.anthropic.com/v1/messages", data, {
                    "content-type": "application/json", "x-api-key": key, "anthropic-version": "2023-06-01"}), timeout=timeout) as r:
                d = json.load(r)
        except urllib.error.HTTPError as e:
            last = e
            if e.code in (401, 402, 403, 429) or (e.code == 400 and b"credit" in (e.read() or b"")):
                continue
            raise
        u = d.get("usage") or {}
        rec = {"slot": s, "model": payload.get("model"), "tout": u.get("output_tokens", 0), "kind": kind, "who": getattr(_CTX, "who", "anon"),
               "tin": u.get("input_tokens", 0) + u.get("cache_creation_input_tokens", 0) + u.get("cache_read_input_tokens", 0)}
        threading.Thread(target=lambda: _try(_spend_post, "apispend-add", rec), daemon=True).start()
        return d
    raise last or RuntimeError("no anthropic key")


def _try(fn, *a):
    try:
        fn(*a)
    except Exception:
        pass



def haiku(system, user, max_tokens=1200, timeout=30, kind="other"):
    """Claude Haiku 5.5 (2026-12-04 사용자 "처음부터 Haiku로 맡기고 돌리고 GB10에 번역모델은 지우자" — 번역·카드 추출은 Haiku).
    표준 라이브러리만 쓰는 게이트웨이라 SDK 대신 HTTP 로 부른다. Haiku 5.5 는 temperature 를 받지 않는다."""
    d = anthropic_call({"model": os.environ.get("HAIKU_MODEL", "claude-haiku-5-5"), "max_tokens": max_tokens, "output_config": {"effort": "low"},
                        "system": system, "messages": [{"role": "user", "content": user}]}, timeout, kind)
    return "".join(b.get("text", "") for b in d.get("content") or [] if b.get("type") == "text").strip()


def haiku_chat(system, messages, max_tokens=120, timeout=20, kind="chat"):
    """로컬 대화 모델이 없거나 꽉 찼을 때의 대화 예비(2026-12-08). 게이트웨이가 붙인 코치 단원·연습 초점이 그대로 들어간다."""
    msgs = [{"role": m["role"], "content": m["content"] or "."} for m in messages]
    if msgs and msgs[0]["role"] != "user":   # 봇 첫인사로 시작하는 방 — 첫 메시지는 user 여야 한다
        msgs.insert(0, {"role": "user", "content": "(The chat begins.)"})
    def once(sys_text):
        # max_tokens 에는 생각(thinking) 토큰이 같이 들어간다 — 120 으로 두면 어려운 입력(다른 언어로 쓴 글)에서 생각만 하다 끊겨 빈 답이 됐다(2026-12-18). 답 길이는 지시문이 정한다.
        d = anthropic_call({"model": os.environ.get("HAIKU_MODEL", "claude-haiku-5-5"), "max_tokens": max(max_tokens, 1000), "output_config": {"effort": "low"},
                            "system": sys_text, "messages": msgs}, timeout, kind)
        text = " ".join("".join(b.get("text", "") for b in d.get("content") or [] if b.get("type") == "text").split())
        if not text:
            print("%s haiku_chat: empty (stop=%s, blocks=%s, out=%s)" % (time.strftime("%Y-%m-%d %H:%M:%S"), d.get("stop_reason"),
                  [b.get("type") for b in d.get("content") or []], (d.get("usage") or {}).get("output_tokens")), file=sys.stderr, flush=True)
        return text
    out = once(system + ONLY_MESSAGE_RULE) or once(system + ONLY_MESSAGE_RULE)   # 빈 답이면 한 번 더
    if looks_like_notes(out):   # 2026-12-18: 답을 구상하는 메모("...reply: ... Count: ...")가 그대로 나온 것을 화면에서 봄 → 한 번 더, 그래도면 따옴표 안 마지막 문장
        print("haiku_chat: notes leaked, retry", file=sys.stderr, flush=True)
        out2 = once(system + ONLY_MESSAGE_RULE + "\nYour last attempt printed planning notes. Print the message text only, nothing else.")
        if not looks_like_notes(out2):
            return out2
        q = re.findall(r'"([^"]{8,400})"', out2) or re.findall(r'"([^"]{8,400})"', out)
        return q[-1] if q else ""
    return out


ONLY_MESSAGE_RULE = ("\n\nOUTPUT: print only the message you send to the learner, in character. Never print your plan, notes about these instructions, "
                     "word counts, drafts, labels such as \"reply:\", or quotation marks around the message.")
_NOTES_RE = re.compile(r"(?i)\b(under \d+ words|word count|count:|should follow:|the learner (wrote|said|asked)|respond in [A-Z][a-z]+,|instructions? say)")


def looks_like_notes(text):
    return bool(text) and bool(_NOTES_RE.search(text))


def haiku_json(prompt, max_tokens=600, timeout=30, kind="other"):
    """JSON 을 내는 작업(추천·기억 추출)의 예비 — 로컬 모델이 없을 때."""
    text = haiku("Return one JSON object only. No prose, no code fences.", prompt, max_tokens, timeout, kind)
    a, b = text.find("{"), text.rfind("}")
    return json.loads(text[a:b + 1])


FRIEND_CLOUD_RULE = "\n\nHARD LIMIT: reply in 25 words or fewer, one or two short sentences, like a text message. No lists, no explanations."


HAIKU_TR_SYSTEM = ("You translate chat messages in a language-learning app. Translate the user's message {src}into {to}. "
                   "Keep the tone, politeness level, slang and emoji of the original. Do not explain, do not add notes, "
                   "do not answer the message. Output only the translation.")


def card_extract(body):
    target = LANG.get(str(body.get("targetLang") or "en"), "English")
    native = LANG.get(str(body.get("nativeLang") or "ko"), "Korean")
    lv = str(body.get("level") or "B1")[:4]
    n = max(1, min(int(body.get("max") or 6), 10))
    turns = [t for t in (body.get("history") or [])[-60:] if isinstance(t, dict) and str(t.get("text") or "").strip()]
    chat = "\n".join(("LEARNER: " if t.get("mine") else "PARTNER: ") + str(t["text"]).strip()[:600] for t in turns)
    text = haiku("Return JSON only.", CARD_PROMPT.format(target=target, native=native, lv=lv, n=n, chat=chat), 2000, 60, "cards")
    CARD_USED[0] = "claude-haiku-5-5"
    a, b = text.find("{"), text.rfind("}")
    a2, b2 = text.find("["), text.rfind("]")
    raw = json.loads(text[a:b + 1] if a >= 0 and (a2 < 0 or a < a2) else text[a2:b2 + 1])
    cards = raw.get("cards", []) if isinstance(raw, dict) else raw
    out = []
    for c in cards if isinstance(cards, list) else []:
        if not isinstance(c, dict): continue
        front, back = str(c.get("front") or "").strip()[:200], str(c.get("back") or "").strip()[:200]
        if front and back:
            out.append({"front": front, "back": back, "note": "", "example": str(c.get("example") or "").strip()[:300]})
    return out[:n]
MAX_MESSAGES = 30

# 기억 메모(2026-11-22) — 방을 나갈 때 2060 대화 모델이 "학습자에 대해 알게 된 것"을 짧게 정리한다.
# 메모는 앱(폰)에 저장되고 다음 대화 때 Worker 가 시스템 프롬프트에 넣는다. 서버에는 남지 않는다.
# 우선 기억(2026-11-22 사용자 지시 "중요사건은 메모해두고 항상 우선 메모리로") — 칸이 정해져 있어 새 내용이 옛 내용을 덮어쓴다.
PRIORITY_SLOTS = ("name", "work", "home", "goal", "people", "avoid")
MAX_EVENTS, MAX_FACTS = 3, 6
MEMORY_PROMPT = ("You keep a friend's memory notes about a language LEARNER, based on a chat between the LEARNER and their chat PARTNER. Today is {today}.\n"
  "EXISTING NOTES:\n{old}\n\nNEW CHAT:\n{chat}\n\n"
  "Write ALL notes in English, even when the chat is in another language (translate; write names in Latin letters). Use ONLY things the LEARNER said about themselves. Never include facts about the PARTNER. "
  "Never guess, and never write what they do NOT have or did NOT say. Turn \"next month\", \"last week\" into a month and year.\n"
  "\"priority\": the most important things, CURRENT situation only, each under 15 words, \"\" if unknown or unchanged:\n"
  "  \"name\": what to call them\n"
  "  \"work\": current job or school. If it changed, write the NEW situation, e.g. \"quit bank job in Nov 2026, preparing to open a cafe\"\n"
  "  \"home\": city or country they live in NOW (not a place they only plan to go)\n"
  "  \"goal\": exam or big goal they are preparing for, with its date\n"
  "  \"people\": partner, family, close friends, pets - with names\n"
  "  \"avoid\": topics they asked not to talk about, or health / diet limits\n"
  "\"events\": at most 3 BIG life events, past or upcoming, each with month and year: new job, quitting, starting a business, moving, wedding, breakup, "
  "a baby, illness or injury, a death in the family, graduation, exam day, job interview, a trip abroad. "
  "Meals, weekend outings, bike rides, movies and tired days are NOT events - never list them. "
  "Most serious and most recent first. Add new big events from the new chat; if there are more than 3, drop the least important.\n"
  "\"facts\": at most 6 small facts (likes, dislikes, hobbies, habits), each under 12 words and understandable on its own. Do not repeat priority items or events. Delete facts the new chat made untrue.\n"
  "\"summary\": REQUIRED, never empty: one sentence under 30 words about what the two talked about in the new chat and anything left open.\n"
  "Return only JSON: {{\"priority\":{{\"name\":\"\",\"work\":\"\",\"home\":\"\",\"goal\":\"\",\"people\":\"\",\"avoid\":\"\"}},\"events\":[\"\"],\"facts\":[\"\"],\"summary\":\"\"}}")
EMPTY = {"", "unknown", "none", "n/a", "unchanged", "not mentioned", "null"}


def _clean(x, n):
    return " ".join(str(x or "").split())[:n]


def _lines(xs, n, cap):
    out, seen = [], set()
    for x in xs if isinstance(xs, list) else []:
        x = _clean(x, cap).strip("-• ")
        if x and x.lower() not in EMPTY and x.lower() not in seen:
            seen.add(x.lower()); out.append(x)
    return out[:n]


def memory_extract(body):
    turns = [t for t in (body.get("history") or [])[-30:] if isinstance(t, dict) and str(t.get("text") or "").strip()]
    chat = "\n".join(("LEARNER: " if t.get("mine") else "PARTNER: ") + _clean(t["text"], 240) for t in turns)
    old_key = body.get("key") if isinstance(body.get("key"), dict) else {}
    old_key = {k: _clean(old_key.get(k), 120) for k in PRIORITY_SLOTS if _clean(old_key.get(k), 120)}
    old_events = _lines(body.get("events"), MAX_EVENTS, 120)
    old_facts = _lines(body.get("facts"), 8, 100)
    old = ("priority: " + (json.dumps(old_key, ensure_ascii=False) if old_key else "(none)") +
           "\nevents: " + ("; ".join(old_events) or "(none)") + "\nfacts: " + ("; ".join(old_facts) or "(none)"))
    model = pick(body.get("lang"))
    prompt = MEMORY_PROMPT.format(today=time.strftime("%B %Y"), old=old, chat=chat)
    if model is None:   # 로컬 모델이 없으면 Haiku(2026-12-08)
        raw, model = haiku_json(prompt, 700, kind="memory"), ("cloud", "claude-haiku-5-5")
    else:
        req = json.dumps(no_think(model[1], {"model": model[1], "stream": False, "format": "json", "keep_alive": -1,
                          "options": {"temperature": 0.2, "num_predict": 380, "num_ctx": ctx(model[0])},
                          "messages": [{"role": "user", "content": prompt}]})).encode()
        with urllib.request.urlopen(urllib.request.Request(model[0] + "/api/chat", req, {"Content-Type": "application/json"}), timeout=40) as r:
            d = json.load(r)
        raw = json.loads((d.get("message") or {}).get("content") or "{}")
    if not isinstance(raw, dict):
        raw = {}
    pr = raw.get("priority") if isinstance(raw.get("priority"), dict) else {}
    key = dict(old_key)  # 새 값이 있으면 덮어쓰고, 비어 있으면 옛 값을 지킨다(모델이 빠뜨려도 중요한 건 안 사라진다)
    for k in PRIORITY_SLOTS:
        v = _clean(pr.get(k), 120)
        if v and v.lower() not in EMPTY:
            key[k] = v
    trivial = ("weekend", "outing", "lunch", "dinner", "bike", "bicycle", "movie", "ramen")  # 작은 모델이 일상을 사건으로 올리는 것 걸러내기
    events = [e for e in (_lines(raw.get("events"), MAX_EVENTS + 3, 120) or old_events)
              if not any(w in e.lower() for w in trivial)][:MAX_EVENTS]
    taken = {v.lower() for v in key.values()}
    # 칸에 들어갈 내용(직장·사는 곳·이름)이 작은 사실로 또 남으면 바뀐 뒤에도 옛 내용이 살아남는다 — 사실 목록에서는 뺀다.
    slotty = ("works at", "works as", "works in", "work at", "lives in", "live in", "name is", "is from", "has a girlfriend", "has a boyfriend")
    facts = [f for f in (_lines(raw.get("facts"), MAX_FACTS + 4, 100) or old_facts)
             if f.lower() not in taken and not f.lower().startswith(slotty)][:MAX_FACTS]
    return {"key": key, "events": events, "facts": facts, "summary": _clean(raw.get("summary"), 220), "model": model[1]}


# ---- 번역 표시(2026-11-25 프롬프트 초안) -------------------------------------
# 학습자가 모국어로 쓴 메시지는 TranslateGemma 로 학습 언어로 옮기고 앞에 [translated from Korean] 을 붙여 봇에게 준다.
# 언어 판별은 문자 체계로만 한다 — 모국어와 학습 언어의 문자가 같으면(예: 영어↔독일어) 불확실하므로 번역하지 않고 원문 그대로.
SUGGEST_PROMPT = """You help a language learner decide what to say next in a chat with a friend.

- The learner is practising {target} at CEFR {level}. Their native language is {native}.
- Recent chat:
{chat}
{draft}
Write ONE natural reply the LEARNER could send next, as a ladder of the SAME meaning at three difficulty steps:
- A2: very simple words, one short clause.
- B1: everyday natural phrasing.
- B2: how a native speaker would text it, with one idiomatic or nuanced touch.
Each step is at most 15 words, in {target} only, casual texting tone, and fits the last message of the chat.
"intent" is the meaning of the reply in {native}, under 12 words.

Reply with JSON only:
{{"intent": "...", "rungs": [{{"band": "A2", "text": "..."}}, {{"band": "B1", "text": "..."}}, {{"band": "B2", "text": "..."}}]}}"""


def verify_photo(body):
    """사진인증: 프로필 사진 + 정면 셀카 + 고개 돌린 셀카 → GB10 얼굴 대조. 사진은 어디에도 저장하지 않는다."""
    req = json.dumps({"profile": body.get("profile"), "front": body.get("front"), "pose": body.get("pose"), "challenge": "turn"}).encode()
    with urllib.request.urlopen(urllib.request.Request(FACE_URL + "/verify", req, {"Content-Type": "application/json"}), timeout=20) as r:
        d = json.loads(r.read())
    return {k: d.get(k) for k in ("result", "reason", "score", "ms")}


def face_detect(body):
    """프로필 사진에 얼굴이 보이는지(2026-11-27, 올린 사진 자동 검사). 사진은 저장하지 않는다."""
    req = json.dumps({"image": body.get("image")}).encode()
    with urllib.request.urlopen(urllib.request.Request(FACE_URL + "/detect", req, {"Content-Type": "application/json"}), timeout=15) as r:
        d = json.loads(r.read())
    out = {"faces": int(d.get("faces") or 0), "ratio": float(d.get("ratio") or 0)}
    if d.get("safety") in ("ok", "unsure", "block"):   # 노출 검사(2026-12-18): Worker 가 block = 거절, unsure = 운영자 검토로 돌린다
        out["safety"] = d["safety"]
    return out


def transcribe(body):
    """음성 메시지 받아쓰기(2026-11-26): GB10 Whisper large-v3. 음성은 어디에도 저장하지 않는다."""
    req = json.dumps({"audio": body.get("audio", ""), "target": str(body.get("targetLang", ""))[:12],
                      "native": str(body.get("nativeLang", ""))[:12]}).encode()
    with urllib.request.urlopen(urllib.request.Request(STT_URL + "/transcribe", req, {"Content-Type": "application/json"}), timeout=25) as r:
        d = json.loads(r.read())
    text, lang = str(d.get("text", ""))[:1200], str(d.get("lang", ""))
    out = {"text": text, "lang": lang, "sec": d.get("sec", 0), "model": "whisper-large-v3"}
    if body.get("raw"):   # 사람 방 음성 메시지: 말한 그대로의 글만(번역·발음 점수 없음) — 올리기 전 거르기와 말풍선 글에 쓴다
        return out
    conf = d.get("conf")
    # 학습 언어가 아닌 말(모국어)로 말했으면 학습 언어로 옮겨서 올린다(사용자 지시 2026-11-26). 원문은 original 로 같이 준다.
    base = lambda c: {"tw": "zh"}.get(str(c or "").lower().split("-")[0], str(c or "").lower().split("-")[0])
    tcode = str(body.get("targetLang", ""))
    # 억양이 강하면 받아쓰기 모델이 "모국어로 말했다"고 잘못 고르는데 글은 학습 언어 글자로 나온다(2026-11-28 확인).
    # 글자가 학습 언어 것이고 모국어 글자와 다르면 학습 언어로 말한 것으로 본다 — 번역하지 않고, 발음 점수는 2점을 넘기지 않는다.
    accent = bool(text and lang and base(lang) != base(tcode) and SCRIPT.get(base(tcode)) and text_script(text) == SCRIPT.get(base(tcode))
                  and SCRIPT.get(base(str(body.get("nativeLang", "")))) not in (None, SCRIPT.get(base(tcode))))
    if accent:
        lang = out["lang"] = tcode
        conf = min(float(conf), 0.7) if isinstance(conf, (int, float)) else 0.7
        d["low"] = max(float(d.get("low") or 0), 0.3)
    if text and lang and base(lang) != base(tcode):
        try:
            name = LANG.get(tcode.lower(), LANG.get(base(tcode), ""))
            if name:
                out["text"] = translate_to_target(text, lang, name, limits=(12, 8))
                out["original"], out["translated"] = text, True
        except Exception:
            pass   # 번역 실패 — 받아쓴 글 그대로 올린다
    elif text and isinstance(conf, (int, float)) and len(text.split()) + len(text) // 12 >= 2:
        # 학습 언어로 말했다 → 발음 점수(5점 만점). 받아쓰기 모델의 인식 신뢰도로 어림한 값이다(음소 단위 채점이 아님).
        score = pron_score(conf, d.get("low") or 0)
        out["pron"], out["conf"] = score, conf
        if score <= 3:   # 잘 안 들린 문장 → "이 문장을 말하신 건가요?" 후보 2개
            try:
                name = LANG.get(tcode.lower(), LANG.get(base(tcode), "")) or "the target language"
                out["candidates"] = pron_candidates(text, name, str(body.get("prev") or "")[:300], str(body.get("level") or "B1")[:4])
            except Exception as e:
                sys.stderr.write("%s pron candidates failed: %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), type(e).__name__))
    return out


SCRIPT = {"en": "latin", "es": "latin", "fr": "latin", "de": "latin", "it": "latin", "pt": "latin", "nl": "latin", "sv": "latin", "pl": "latin",
          "cs": "latin", "hr": "latin", "ro": "latin", "tr": "latin", "vi": "latin", "id": "latin", "fil": "latin", "ms": "latin",
          "ko": "hangul", "ja": "kana", "zh": "han", "ru": "cyrillic", "bg": "cyrillic", "uk": "cyrillic", "ar": "arabic", "fa": "arabic",
          "ur": "arabic", "he": "hebrew", "th": "thai", "hi": "devanagari", "el": "greek"}


def text_script(text):
    """글의 주된 글자 종류. 일본어는 가나가 하나라도 있으면 kana, 한자만 있으면 han."""
    n = {}
    for ch in text:
        o = ord(ch)
        k = ("hangul" if 0xAC00 <= o <= 0xD7A3 or 0x1100 <= o <= 0x11FF else "kana" if 0x3040 <= o <= 0x30FF else
             "han" if 0x4E00 <= o <= 0x9FFF else "cyrillic" if 0x0400 <= o <= 0x04FF else "arabic" if 0x0600 <= o <= 0x06FF else
             "hebrew" if 0x0590 <= o <= 0x05FF else "thai" if 0x0E00 <= o <= 0x0E7F else "devanagari" if 0x0900 <= o <= 0x097F else
             "greek" if 0x0370 <= o <= 0x03FF else "latin" if ch.isalpha() and o < 0x250 else None)
        if k:
            n[k] = n.get(k, 0) + 1
    if not n:
        return None
    if n.get("kana"):
        return "kana"
    return max(n, key=n.get)


def pron_score(conf, low):
    """인식 신뢰도(글자 조각 평균 확률) → 1~5점. 기준은 어림값이다 — 실제 학습자 녹음으로 다시 맞춰야 한다."""
    s = 5 if conf >= 0.93 else 4 if conf >= 0.86 else 3 if conf >= 0.76 else 2 if conf >= 0.62 else 1
    if low >= 0.25 and s > 3:   # 평균은 높아도 몇 군데가 크게 흔들렸으면 한 단계 내린다
        s -= 1
    return s


PRON_PROMPT = """A {level}-level learner of {target} said one sentence aloud. Their pronunciation was unclear, so speech recognition may have misheard some words.
Speech recognition heard: "{heard}"
{prev}Write the 2 most likely sentences the learner MEANT to say, in natural, correct {target}. Keep the learner's meaning and level; fix only what was probably misheard or mispronounced. The two must differ from each other. If the heard sentence already makes sense, use it (lightly corrected) as the first.
Return only JSON: {{"c": ["sentence 1", "sentence 2"]}}"""


def pron_candidates(heard, target, prev, level):
    model = pick()
    if model is None:
        return []
    prompt = PRON_PROMPT.format(level=level, target=target, heard=heard[:400],
                                prev=('Their chat partner had just said: "%s"\n' % prev) if prev else "")
    req = json.dumps(no_think(model[1], {"model": model[1], "stream": False, "format": "json", "keep_alive": -1,
                      "options": {"temperature": 0.3, "num_predict": 160, "num_ctx": ctx(model[0])},
                      "messages": [{"role": "user", "content": prompt}]})).encode()
    with urllib.request.urlopen(urllib.request.Request(model[0] + "/api/chat", req, {"Content-Type": "application/json"}), timeout=12) as r:
        c = json.loads((json.load(r).get("message") or {}).get("content") or "{}").get("c") or []
    out = []
    for x in c:
        x = " ".join(str(x).split())[:300]
        if x and x not in out:
            out.append(x)
    return out[:2]


REPORT_PROMPT = """You are a careful {target} teacher writing a learning report for a {native}-speaking learner (self-reported CEFR {level}).
Below is their recent chat. Line types:
- LEARNER: what the learner wrote in {target} by themselves. This is what you evaluate.
- SUGGESTED: a sentence the app wrote for the learner (they only tapped it). Context only: never correct or score it.
- VOICE: the learner spoke in {native} and the app translated it. Shown as "<what they said in {native}> => <app translation>". It shows what they wanted to say but could not yet say in {target}. Do not correct it; use it only for "wanted".
- EARLIER: a learner sentence that a previous report already reviewed. Context only: never correct or score it again.
- PARTNER: the other side. Context only: never evaluate.

Rules:
- Judge only what is really in the LEARNER lines. Never invent a mistake. If a sentence is fine, leave it out.
- It is a chat: ignore capital letters and missing final punctuation. A typo counts only if it is repeated.
- Quote the learner exactly in "original".
- Write every explanation in {native}. Keep {target} examples in {target}.
- Be specific and kind. No general advice that could apply to anyone. Do not praise attitude or effort.

Score three axes from the LEARNER lines only (0-100 each, with one short note in {native} that points to evidence in their sentences):
- naturalness: do their sentences sound like what a native speaker would actually say (word choice, collocations, chat register)?
- utility: do they use expressions that are frequent and reusable in many situations, and can they get everyday meanings across?
- learning: are they reaching beyond the easiest forms (new structures, longer or linked sentences, varied vocabulary) so that the next level is in sight?

Return JSON only, in this shape:
{{"summary": "<2 sentences in {native}: what they can already do, and the one thing to work on>",
 "level_estimate": "<A1|A2|B1|B2|C1, from the evidence>",
 "axes": {{"naturalness": {{"score": <0-100>, "note": "<{native}>"}}, "utility": {{"score": <0-100>, "note": "<{native}>"}}, "learning": {{"score": <0-100>, "note": "<{native}>"}}}},
 "corrections": [{{"original": "<learner sentence>", "better": "<natural {target} version>", "why": "<one short reason in {native}>"}}],
 "weaknesses": [{{"title": "<short name in {native}>", "detail": "<one sentence in {native}>", "example": "<wrong> → <right>", "code": "<the one closest code from WEAKNESS CODES>"}}],
 "wanted": [{{"native": "<what they said in {native}, from a VOICE line>", "target": "<a natural {target} sentence for it that fits their level>", "tip": "<one short note in {native}: the key word or pattern to remember>"}}],
 "next": ["<one concrete thing to practise next, in {native}>"]}}
Limits: corrections at most 5 (most useful first), weaknesses at most 4 (patterns that repeat or matter most), wanted at most 4 (only from VOICE lines; empty list if there are none), next at most 3.
WEAKNESS CODES (for "code" only, copy one exactly): {codes}

CHAT:
{chat}"""
# 약점 코드(2026-12-24 자산화 4일차): 단원 태그의 wk 와 같은 25개 — 리포트 약점에 붙여 "처방 문제"(units.drill)로 잇는다.
try:
    WK_CODES = list(json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "course_tags", "_taxonomy.json"), encoding="utf-8"))["wk"])
except Exception:
    WK_CODES = []
PREV_NOTE = """

PREVIOUS WEAK POINTS (from this learner's last report):
{items}
Add one more key to the JSON: "improved": [<items from the list above, copied exactly>].
List an item only if the LEARNER lines of this chat clearly show the learner now gets it right: at least one correct use, and no repeat of that mistake. If the chat gives no clear evidence either way, leave it out. An empty list is the normal answer."""
REPORT_MIN = 10
REPORTS = {}                          # id → {"t": 시각, "status": queued|running|done|error, "result": …} — 메모리에만, 끝난 뒤 24시간(대기 중인 것은 끝날 때까지)
# 유료는 즉시, 무료는 줄(2026-12-04 사용자 "만들어지면 알려드려요로 바꾸고 유료는 즉시 받아볼 수 있게 하자").
# 유료(pro) 리포트는 받는 즉시 만든다. 무료는 FREE_REPORT_WORKERS 건까지만 동시에 만들고 나머지는 차례를 기다린다.
# 로컬 모델이 한 자리뿐일 때(REPORT_UPSTREAMS 없음·Sonnet 교사 꺼짐)는 유료가 만들어지는 동안 무료가 새로 시작하지 않는다.
FREE_REPORT_WORKERS = max(1, int(os.environ.get("FREE_REPORT_WORKERS", "2")))
FREE_Q = []                           # [(rid, body)] 선입선출
FREE_CV = threading.Condition()
PRO_ACTIVE = [0]
REPORT_AVG = [60.0]                   # 리포트 한 장 평균 초(대기 시간 어림용)
REPORT_SLOT = threading.Semaphore(1)  # 리포트는 길다(수백 토큰) — 한 번에 한 건(REPORT_UPSTREAMS 가 없을 때)
REPORT_PICK = threading.Lock()


def pick_report(lang=None):
    """리포트 상대와 그 자리(세마포어). REPORT_UPSTREAMS 가 있으면 올라와 답하는 것 가운데 덜 바쁜 쪽,
    없거나 전부 못 쓰면 예전처럼 대화 모델(pick)로 한 번에 한 장."""
    ok = []
    for r in REPORT_HANDLES:
        if time.time() - LOADED_AT.get(r["h"][0], 0) > 20:
            refresh(r["h"][0])
        if usable(r["h"]):
            ok.append(r)
    if ok:
        with REPORT_PICK:
            r = min(ok, key=lambda x: x["busy"] / x["par"])
            r["busy"] += 1
        return r["h"], r
    return pick(lang), None


# ---- 리포트를 Sonnet 으로(2026-12-04 사용자 "초기 출시때 만개의 DATA가 나올때까지는 그냥 입력은 GB10과 API둘다 넣고
# 출력은 sonnet으로 하고, 학습하고 Lora가 구축되면 우리 모델로만 가자") ----
# REPORT_TEACHER=1 이면 사용자에게는 Sonnet 리포트를 주고, GB10 젬마(gemma4)가 올라와 있으면 같은 입력으로 뒤에서 하나 더 만든다.
# 둘을 REPORT_PAIRS_DIR 에 한 줄씩 남긴다(계정 번호 없음, 메일·링크·긴 숫자 가림). 학습에 쓰기 전에 Anthropic 승인 확인 필요
# (이용 정책: 사전 승인 없는 출력 학습 금지). 표준 라이브러리만 쓰는 게이트웨이라 SDK 대신 HTTP 로 부른다.
REPORT_TEACHER = os.environ.get("REPORT_TEACHER") == "1"
REPORT_TEACHER_MODEL = os.environ.get("REPORT_TEACHER_MODEL", "claude-sonnet-5-5")
REPORT_PAIRS_DIR = os.path.expanduser(os.environ.get("REPORT_PAIRS_DIR", "~/chatlish-data/report_pairs"))
PAIRS_LOCK = threading.Lock()
_SCRUB = [(re.compile(r"[\w.+-]+@[\w-]+\.[\w.]+"), "[메일]"), (re.compile(r"https?://\S+|www\.\S+"), "[링크]"),
          (re.compile(r"\+?\d[\d\s().-]{6,}\d"), "[숫자]"), (re.compile(r"@\w{3,}"), "[아이디]")]


def scrub(t):
    for rx, sub in _SCRUB:
        t = rx.sub(sub, t)
    return t


def sonnet_report(prompt, images=None):
    content = prompt + "\n\nReturn only the JSON object, no other text."
    if images:      # 대화 캡처(유료): 그림을 그대로 보여 준다
        content = [{"type": "image", "source": {"type": "base64", "media_type": "image/jpeg", "data": b}} for b in images] + [{"type": "text", "text": content}]
    d = anthropic_call({"model": REPORT_TEACHER_MODEL, "max_tokens": 4000, "output_config": {"effort": "medium"},
                        "messages": [{"role": "user", "content": content}]}, 180, "report")
    if d.get("stop_reason") == "max_tokens":
        raise RuntimeError("report cut off")
    text = "".join(b.get("text", "") for b in d.get("content") or [] if b.get("type") == "text")
    a, b = text.find("{"), text.rfind("}")
    if a < 0 or b <= a:
        raise RuntimeError("no json")
    return json.loads(text[a:b + 1]), d.get("model", REPORT_TEACHER_MODEL), d.get("usage") or {}


# 모국어 글자 종류를 알아내는 본보기 한 낱말(일기 설명이 모국어로 왔는지 확인용 — 글자가 다른 언어 쌍만).
NATIVE_SAMPLE = {"ko": "한국어", "ja": "にほんご", "zh": "中文", "tw": "中文", "zh-tw": "中文", "ru": "русский", "uk": "українська", "ar": "العربية", "fa": "فارسی",
                 "he": "עברית", "th": "ไทย", "hi": "हिन्दी", "el": "ελληνικά", "kk": "қазақ", "mn": "монгол",
                 **{c: "latin" for c in ("en", "es", "fr", "de", "it", "pt", "id", "vi", "tr", "pl", "hu", "fil", "ms", "nl", "uz")}}


def _unquoted(s):
    """설명 안에 따옴표·낫표로 인용한 학습 언어 예문은 빼고 본다."""
    return re.sub(r'「[^」]*」|『[^』]*』|"[^"]*"|“[^”]*”|\'[^\']*\'|‘[^’]*’', " ", s)


def _share(s, script):
    """글자 가운데 그 글자 종류가 차지하는 몫(한자는 일본어·중국어 쪽에 같이 센다)."""
    ks = [text_script(ch) for ch in s]
    ks = [k for k in ks if k]
    same = {script} | ({"han"} if script == "kana" else set())
    return sum(1 for k in ks if k in same) / len(ks) if ks else 1.0


def diary_correct(body):
    """일기 교정: 고친 곳마다 약점 코드·오류 모양·심각도. 글은 어디에도 저장하지 않는다."""
    if body.get("_who"):
        _CTX.who = body.get("_who")
    text = str(body.get("text") or "").strip()[:4000]
    if len(text) < 8:
        raise ValueError("too short")
    tcode, ncode = str(body.get("lang") or "en")[:8], str(body.get("native") or "ko")[:8]
    target, native = LANG.get(tcode) or ALL_LANG.get(tcode) or "English", LANG.get(ncode) or ALL_LANG.get(ncode) or ALL_LANG.get(ncode.split("-")[0]) or "English"
    level = str(body.get("level") or "A2")[:2]
    p = next((x for x in diary.bank() if x.get("id") == body.get("prompt")), None) if body.get("prompt") else None
    t0 = time.time()
    msgs = [{"role": "user", "content": diary.correct_prompt(text, target, native, level, p) + "\n\nReturn only the JSON object, no other text."}]

    def ask():
        d = anthropic_call({"model": REPORT_TEACHER_MODEL, "max_tokens": 6000, "output_config": {"effort": "low"}, "messages": msgs}, 120, "diary")
        if d.get("stop_reason") == "max_tokens":
            raise RuntimeError("cut off")
        out = "".join(x.get("text", "") for x in d.get("content") or [] if x.get("type") == "text")
        a, z = out.find("{"), out.rfind("}")
        if a < 0 or z <= a:
            raise RuntimeError("no json")
        return d, out, a, z

    d, out, a, z = ask()
    # 설명(why·note·summary)이 학습 언어로 나오는 일이 있다(글자가 다른 언어 쌍만 가려낼 수 있음) → 한 번 다시 쓰게 한다.
    try:
        j = json.loads(out[a:z + 1])
        notes = [str(e.get("why") or "") for e in j.get("edits") or []] + [str(g.get("note") or "") for g in j.get("good") or []] \
            + [str(j.get("summary") or ""), str((j.get("upgrade") or {}).get("note") or "")]
        ts, ns = text_script(text), text_script(NATIVE_SAMPLE.get(ncode, ""))
        bad = [n for n in notes if n and ns and ts != ns and _share(_unquoted(n), ns) < 0.5]
        if bad:
            msgs += [{"role": "assistant", "content": out[a:z + 1]},
                     {"role": "user", "content": f"{len(bad)} of the explanations (why / note / summary) are not written in {native}. Return the same JSON again with every \"why\", \"note\" and \"summary\" rewritten in {native} only. Change nothing else. JSON only."}]
            try:
                d, out, a, z = ask()
            except Exception:
                pass
    except Exception:
        pass
    res = diary.clean(json.loads(out[a:z + 1]), text)
    if not res.get("error"):
        res["drill"] = units.drill(tcode, level, res["codes"], 5, hashlib.sha256(text.encode()).hexdigest()[:12])["items"] if res["codes"] else []
        res["model"], res["ms"] = d.get("model", REPORT_TEACHER_MODEL), int((time.time() - t0) * 1000)
    return res


CHAT_OCR = os.path.expanduser(os.environ.get("CHAT_OCR", "~/chatlish-data/ocr/chat_ocr"))
SHOT_NOTE = ("\n\nIMPORTANT: this conversation comes from screenshot(s) of another messaging app, not from our app. "
             "The learner is the person whose bubbles are on the RIGHT side (the sender side); LEFT is the other person. "
             "Analyse only the learner's messages written in {target}. Ignore times, names, buttons and other interface text. "
             'If the learner has fewer than 3 sentences in {target}, return exactly {{"error": "too_few"}}.')


def ocr_chat(b64s, tcode, ncode):
    """대화 캡처를 맥 Vision 으로 읽어 LEFT/RIGHT 줄로(무료 경로, 2026-12-11 사용자 "무료는 하루 한장 (맥비전처리)" · "M5오기 전에는 M6가 담당해").
    그림은 임시 파일로만 두고 읽은 뒤 지운다."""
    import tempfile
    lines = []
    for b in b64s:
        fd, path = tempfile.mkstemp(suffix=".jpg")
        try:
            with os.fdopen(fd, "wb") as f:
                f.write(base64.b64decode(b))
            r = subprocess.run([CHAT_OCR, path, "%s,%s" % (tcode.split("-")[0], ncode.split("-")[0])], capture_output=True, timeout=40)
            rows = json.loads(r.stdout or b"[]")
        finally:
            try:
                os.remove(path)
            except OSError:
                pass
        prev = None
        for o in rows:
            t = " ".join(str(o.get("t") or "").split())
            if len(t) < 2 or re.fullmatch(r"[\d:.\s/apmAPM오전후]+", t) or o.get("y", 0) < 0.07:
                continue
            side = "RIGHT" if (o["x0"] + o["x1"]) / 2 > 0.55 or (o["x1"] > 0.9 and o["x0"] > 0.25) else "LEFT"
            if prev and prev[0] == side and o["y"] - prev[2] < 0.035:      # 같은 말풍선의 다음 줄
                prev[1] += " " + t
                prev[2] = o["y"]
            else:
                prev = [side, t, o["y"]]
                lines.append(prev)
    return "\n".join("%s: %s" % (a, b[:400]) for a, b, _ in lines)[-5500:]


def save_pair(rec):
    try:
        os.makedirs(REPORT_PAIRS_DIR, exist_ok=True)
        with PAIRS_LOCK, open(os.path.join(REPORT_PAIRS_DIR, time.strftime("%Y-%m") + ".jsonl"), "a", encoding="utf-8") as f:
            f.write(json.dumps(rec, ensure_ascii=False) + "\n")
    except Exception as e:
        sys.stderr.write("report pair save: %s\n" % e)


def _shadow_local(prompt, rec):
    """GB10 젬마가 올라와 있을 때만 같은 입력으로 하나 더 만든다(2060 의 작은 모델은 비교 가치가 없어 건너뜀)."""
    try:
        model, spot = pick_report()
        if model is None or "gemma4" not in model[1]:
            if spot:
                with REPORT_PICK:
                    spot["busy"] -= 1
            return save_pair(rec)
        try:
            with (spot["sem"] if spot else REPORT_SLOT):
                req = json.dumps(no_think(model[1], {"model": model[1], "stream": False, "format": "json", "keep_alive": -1,
                                  "options": {"temperature": 0.2, "num_predict": 1000, "num_ctx": ctx(model[0])},
                                  "messages": [{"role": "user", "content": prompt}]})).encode()
                with urllib.request.urlopen(urllib.request.Request(model[0] + "/api/chat", req, {"Content-Type": "application/json"}), timeout=420) as r:
                    rec["local"] = json.loads((json.load(r).get("message") or {}).get("content") or "{}")
                    rec["local_model"] = model[1]
        finally:
            if spot:
                with REPORT_PICK:
                    spot["busy"] -= 1
    except Exception as e:
        rec["local_error"] = type(e).__name__
    save_pair(rec)


def _free_worker():
    while True:
        with FREE_CV:
            while not FREE_Q or (PRO_ACTIVE[0] > 0 and not REPORT_TEACHER and not REPORT_HANDLES):
                FREE_CV.wait(5)
            rid, body = FREE_Q.pop(0)
        _report_run(rid, body)


def _report_run(rid, body):
    _CTX.who = body.get("_who") or "anon"
    spot = None
    pro = bool(body.get("pro"))
    t_run = time.time()
    if rid in REPORTS:
        REPORTS[rid]["status"] = "running"
    if pro:
        with FREE_CV:
            PRO_ACTIVE[0] += 1
    try:
        tcode, ncode = str(body.get("targetLang") or "en"), str(body.get("nativeLang") or "ko")
        target = LANG.get(tcode) or ALL_LANG.get(tcode) or "English"
        native = LANG.get(ncode) or ALL_LANG.get(ncode) or "Korean"
        turns = [t for t in (body.get("turns") or [])[-80:] if isinstance(t, dict) and str(t.get("text") or "").strip()]
        one = lambda v, n=400: " ".join(str(v or "").split())[:n]

        def line(t):
            if not t.get("mine"):
                return "PARTNER: " + one(t["text"])
            if t.get("tr") and one(t.get("orig")):
                return "VOICE: " + one(t.get("orig"), 300) + " => " + one(t["text"], 300)
            if t.get("old"):
                return "EARLIER: " + one(t["text"])
            return ("SUGGESTED: " if t.get("sug") else "LEARNER: ") + one(t["text"])
        chat = "\n".join(line(t) for t in turns)
        chat = chat[-5500:]            # num_ctx 4096 에 들어가게(프롬프트 + 답 900 토큰)
        shots = [b for b in (body.get("shots") or []) if isinstance(b, str) and 1000 < len(b) < 1600000][:3 if pro else 1]
        images = None
        if shots:       # 다른 메신저의 대화 캡처(2026-12-11): 유료 = Sonnet 이 그림을 직접 읽고, 무료 = 맥 Vision 이 읽은 글로
            if pro and REPORT_TEACHER:
                images, chat = shots, "(see the attached screenshot images)"
            else:
                chat = ocr_chat(shots, tcode, ncode)
                if chat.count("RIGHT:") < 3:
                    raise ValueError("too_few")
        prompt = REPORT_PROMPT.format(target=target, native=native, level=str(body.get("level") or "B1")[:4], chat=chat, codes=", ".join(WK_CODES))
        if shots:
            prompt += SHOT_NOTE.format(target=target)
        prev = [one(x, 60) for x in (body.get("prev") or [])[:4] if isinstance(x, str) and one(x, 60)]
        if prev:    # 지난 리포트의 약점이 이번 대화에서 고쳐졌는지(2026-12-20 포인트 보너스 — 증거가 있을 때만)
            prompt += PREV_NOTE.format(items="\n".join("- " + x for x in prev))
        raw = None
        model = None
        if REPORT_TEACHER:
            try:
                t0 = time.time()
                raw, mname, usage = sonnet_report(prompt, images)
                if raw.get("error"):
                    raise ValueError("too_few")
                model = ("https://api.anthropic.com", mname)
                rec = {"t": time.strftime("%Y-%m-%d %H:%M"), "target": tcode, "native": ncode, "level": str(body.get("level") or "")[:4],
                       "prompt": scrub(prompt), "teacher": raw, "teacher_model": mname, "usage": usage}
                if not body.get("nolog"):      # Claude 출력 보관(2026-12-10 — Haiku 가 아닌 출력은 DB 에). 빼 달라는 계정은 Worker 가 nolog 로 알린다
                    threading.Thread(target=lambda: _try(_spend_post, "claudelog-add", {
                        "kind": "report", "model": mname, "lang": tcode, "native": ncode, "level": rec["level"], "input": rec["prompt"],
                        "output": json.dumps(raw, ensure_ascii=False), "tout": usage.get("output_tokens", 0),
                        "tin": usage.get("input_tokens", 0) + usage.get("cache_creation_input_tokens", 0) + usage.get("cache_read_input_tokens", 0)}, 20), daemon=True).start()
                if not body.get("nolog"):      # 빼 달라는 계정은 비교본 파일(report_pairs)에도 남기지 않는다(2026-12-13 리뷰 5-2)
                    threading.Thread(target=_shadow_local, args=(scrub(prompt), rec), daemon=True).start()
            except ValueError:
                raise
            except Exception as e:
                raw = None
                sys.stderr.write("%s report: Sonnet 실패(%s) -> 로컬\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), e))
                if images:
                    raise RuntimeError("shot report needs the teacher model")
        for attempt in range(0 if raw is not None else 3):   # 고른 서버가 방금 죽었으면(연결 실패) 1분 빼 두고 다른 서버로 다시
            model, spot = pick_report(tcode)
            if model is None:
                raise RuntimeError("warming up")
            try:
                with (spot["sem"] if spot else REPORT_SLOT):
                    req = json.dumps(no_think(model[1], {"model": model[1], "stream": False, "format": "json", "keep_alive": -1,
                                      "options": {"temperature": 0.2, "num_predict": 1000, "num_ctx": ctx(model[0])},
                                      "messages": [{"role": "user", "content": prompt}]})).encode()
                    t0 = time.time()
                    with urllib.request.urlopen(urllib.request.Request(model[0] + "/api/chat", req, {"Content-Type": "application/json"}), timeout=420) as r:
                        raw = json.loads((json.load(r).get("message") or {}).get("content") or "{}")
                break
            except (urllib.error.URLError, ConnectionError) as e:
                if isinstance(e, urllib.error.HTTPError) or attempt == 2 or not spot:
                    raise
                BAD[model] = time.time() + 60
                sys.stderr.write("%s report: %s 연결 실패 -> 다른 서버로\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), name_of(model[0])))
            finally:
                if spot:
                    with REPORT_PICK:
                        spot["busy"] -= 1
                    spot = None
        txt = lambda v, n: " ".join(str(v or "").split())[:n]
        ax = raw.get("axes") or {}
        num = lambda v: max(0, min(100, int(float(v)))) if str(v).replace(".", "", 1).isdigit() else 0
        out = {"summary": txt(raw.get("summary"), 400), "level": txt(raw.get("level_estimate"), 4),
               "axes": {k: {"score": num((ax.get(k) or {}).get("score") if isinstance(ax.get(k), dict) else ax.get(k)),
                            "note": txt((ax.get(k) or {}).get("note"), 200) if isinstance(ax.get(k), dict) else ""}
                        for k in ("naturalness", "utility", "learning")},
               "corrections": [{"original": txt(c.get("original"), 300), "better": txt(c.get("better"), 300), "why": txt(c.get("why"), 200)}
                               for c in (raw.get("corrections") or [])[:5] if isinstance(c, dict) and txt(c.get("better"), 300)],
               "weaknesses": [{"title": txt(w.get("title"), 60), "detail": txt(w.get("detail"), 240), "example": txt(w.get("example"), 200),
                               "code": (str(w.get("code") or "").strip().lower() if str(w.get("code") or "").strip().lower() in WK_CODES else "")}
                              for w in (raw.get("weaknesses") or [])[:4] if isinstance(w, dict) and txt(w.get("title"), 60)],
               "wanted": [{"native": txt(w.get("native"), 240), "target": txt(w.get("target"), 240), "tip": txt(w.get("tip"), 200)}
                          for w in (raw.get("wanted") or [])[:4] if isinstance(w, dict) and txt(w.get("target"), 240)],
               "next": [txt(x, 200) for x in (raw.get("next") or [])[:3] if txt(x, 200)],
               "improved": [x for x in prev if x in [txt(y, 60) for y in (raw.get("improved") or []) if isinstance(y, str)]],
               "turns": sum(1 for t in turns if t.get("mine") and not t.get("sug") and not t.get("old") and not t.get("tr")), "model": model[1], "backend": "claude" if model[0].startswith("https://api.anthropic") else name_of(model[0]), "ms": int((time.time() - t0) * 1000)}
        if not out["summary"]:
            raise RuntimeError("empty")
        REPORTS[rid].update(status="done", result=out, t=time.time())
        # 만들어진 리포트 세기(2026-12-13 어플관리앱 요청): 성공했을 때만, 날짜(KST)·출처·모델별. src = app(계정 있는 앱 요청)·anon(계정 없음)·direct(게이트웨이 직접 = 시험)
        cnt = {"id": rid, "day": time.strftime("%Y-%m-%d"), "src": str(body.get("src") or "direct")[:8], "model": str(model[1])[:60], "shots": bool(body.get("shots"))}
        threading.Thread(target=lambda: _try(_spend_post, "reportmade-add", cnt), daemon=True).start()
        REPORT_AVG[0] = REPORT_AVG[0] * 0.8 + (time.time() - t_run) * 0.2
    except ValueError as e:
        REPORTS[rid].update(status="error", error="too_few" if str(e) == "too_few" else "ValueError", t=time.time())
    except Exception as e:
        REPORTS[rid].update(status="error", error=type(e).__name__, t=time.time())
    finally:
        if pro:
            with FREE_CV:
                PRO_ACTIVE[0] -= 1
                FREE_CV.notify_all()


def report_start(body):
    """학습 리포트(2026-11-26): 대화를 받아 뒤에서 분석을 시작하고 번호만 돌려준다. 앱이 /v1/report/get 으로 물어 본다.
    대화 원문은 저장하지 않는다 — 결과만 메모리에 1시간."""
    # 직접 쓴 문장이 REPORT_MIN 개는 있어야 분석한다(사용자 지시 2026-11-26 "최소 10개는 분석해야 한다. 대화 10개를 묶어서 리포트 하나로")
    turns = [t for t in (body.get("turns") or []) if isinstance(t, dict) and t.get("mine") and not t.get("sug") and not t.get("old")
             and not t.get("tr") and str(t.get("text") or "").strip()]
    if len(turns) < REPORT_MIN and not body.get("shots"):
        raise ValueError("too few")
    now = time.time()
    for k in [k for k, v in REPORTS.items() if v["status"] in ("done", "error") and now - v["t"] > 86400]:
        REPORTS.pop(k, None)
    rid = os.urandom(8).hex()
    body["_who"] = getattr(_CTX, "who", "anon")   # 리포트는 다른 스레드에서 돈다 — 호출 주체를 같이 넘긴다
    if body.get("pro"):
        REPORTS[rid] = {"t": now, "t0": now, "status": "running", "pro": True}
        threading.Thread(target=_report_run, args=(rid, body), daemon=True).start()
        return {"id": rid, "status": "running"}
    REPORTS[rid] = {"t": now, "t0": now, "status": "queued"}
    with FREE_CV:
        FREE_Q.append((rid, body))
        FREE_CV.notify()
    return dict(report_get({"id": rid}), id=rid)


def report_get(body):
    r = REPORTS.get(str(body.get("id") or ""))
    if not r:
        return {"status": "gone"}
    out = {"status": r["status"], "result": r.get("result"), "error": r.get("error"), "sec": int(time.time() - r.get("t0", r["t"]))}
    if r["status"] == "queued":   # 앞에 몇 장이 있는지와 어림 대기 시간(앱이 "만들어지면 알려 드려요"에 같이 보여 준다)
        rid = str(body.get("id") or "")
        with FREE_CV:
            ahead = next((i for i, (k, _) in enumerate(FREE_Q) if k == rid), 0)
        out["ahead"] = ahead
        out["eta"] = int((ahead / FREE_REPORT_WORKERS + 1) * REPORT_AVG[0])
    return out


def translate_text(body):
    """글 번역(2026-11-26): 앱의 번역 버튼·번역 시트. 예전에는 폰이 PC Ollama 로 직접 갔다(Tailscale 필요, 모델이 없어 실패)."""
    text = str(body.get("text") or "").strip()[:1500]
    to = str(body.get("to") or "").strip()[:40]
    src = str(body.get("from") or "").strip()[:40]
    if not text or not to:
        raise ValueError("bad request")
    src = "the source language" if src.lower() in ("", "auto") else src
    # 번역 품질 선택(2026-11-28): fast = GB10 12B 먼저(평균 1.0초), 그 밖 = GB10 27B 먼저(평균 2.1초). 2060 4B 는 둘 다 안 될 때.
    fast = str(body.get("quality") or "") == "fast"
    key = (text, to.lower())
    with TR_LOCK:
        if key in TEXT_CACHE:   # 27B 가 미리 만들어 둔 번역이 있으면 fast 요청에도 그것을 준다
            return {"text": TEXT_CACHE[key], "model": "cache", "cached": True}
        if fast and key + ("fast",) in TEXT_CACHE:
            return {"text": TEXT_CACHE[key + ("fast",)], "model": "cache", "cached": True}
    out = haiku(HAIKU_TR_SYSTEM.format(src="" if src == "the source language" else f"from {src} ", to=to), text, 1200, 25, "translate")   # 2026-12-04 부터 Haiku
    if out:
        return {"text": out, "model": "claude-haiku-5-5"}
    raise RuntimeError("no translation")


TEXT_CACHE = {}                      # (원문, 도착 언어 이름) → 번역문
PRE_SLOT = threading.Semaphore(2)    # 미리 번역은 동시에 2건까지만(대화를 밀어내지 않게)
# 앱의 Language.name(영어 이름)과 같아야 번역 버튼이 캐시에 맞는다
APP_LANG_NAME = {"ko": "Korean", "en": "English", "ja": "Japanese", "zh": "Chinese", "tw": "Chinese (TW)", "vi": "Vietnamese",
                 "mn": "Mongolian", "id": "Indonesian"}


def pretranslate(reply, native, fast=False):
    """봇 답을 보낸 직후 모국어 번역을 미리 만들어 둔다(2026-11-26 사용자 "번역이 좀 느리네") — 번역 버튼을 누르면 바로 나온다."""
    name = APP_LANG_NAME.get(str(native or "").lower().split("-")[0])
    if not name or not PRE_SLOT.acquire(blocking=False):
        return
    try:
        translate_text({"text": reply, "from": "auto", "to": name, "quality": "fast" if fast else "best"})   # 무료는 12B, Pro 는 27B(2026-11-28)
    except Exception:
        pass
    finally:
        PRE_SLOT.release()


def suggest(body):
    """문장 추천(표현 사다리) — 대화 흐름에 맞는 다음 답 하나를 A2·B1·B2 세 단계로. 쓰다 만 글(draft)이 있으면 그 뜻으로."""
    tcode = str(body.get("targetLang") or "en")
    target = LANG.get(tcode) or ALL_LANG.get(tcode) or "English"
    ncode = str(body.get("nativeLang") or "ko")
    native = LANG.get(ncode) or ALL_LANG.get(ncode) or "Korean"
    lv = str(body.get("level") or "B1")[:4]
    turns = [t for t in (body.get("history") or [])[-8:] if isinstance(t, dict) and str(t.get("text") or "").strip()]
    # 미리 만들어 둔 것(봇 답 직후 presuggest)이 있으면 바로 준다 — 쓰다 만 글이 없을 때만
    last_bot = next((str(t["text"]).strip() for t in reversed(turns) if not t.get("mine")), "")
    # 열쇠에 최근 대화 전체를 넣는다 — 봇의 마지막 말만 같고 흐름이 다른 사람에게 남의 추천이 가지 않게(2026-12-13 리뷰 5-10)
    ckey = (tcode, lv[:2], ncode, hashlib.sha1("\n".join(("m:" if t.get("mine") else "b:") + str(t["text"]).strip() for t in turns).encode()).hexdigest())
    if not str(body.get("draft") or "").strip() and last_bot and not body.get("fresh"):
        with TR_LOCK:
            hit = SUG_CACHE.get(ckey)
            ev = SUG_INFLIGHT.get(ckey)
        if hit:
            return dict(hit, cached=True)
        if ev is not None:   # 같은 것을 미리 만드는 중 — 또 만들지 말고 그 결과를 기다린다
            ev.wait(45)
            with TR_LOCK:
                hit = SUG_CACHE.get(ckey)
            if hit:
                return dict(hit, cached=True)
    mine_ev = None
    if not str(body.get("draft") or "").strip() and last_bot:
        with TR_LOCK:
            if ckey not in SUG_INFLIGHT:
                mine_ev = SUG_INFLIGHT[ckey] = threading.Event()
    try:
        return _suggest_make(body, target, native, lv, turns, ckey, last_bot)
    finally:
        if mine_ev is not None:
            with TR_LOCK:
                SUG_INFLIGHT.pop(ckey, None)
            mine_ev.set()


SUG_INFLIGHT = {}
# 추천 문장의 클라우드 경로 = Sonnet, 입력·출력은 리포트와 같은 표(cl_claude_log, kind "suggest")에 남긴다. 끄기 SUGGEST_TEACHER=0.
SUGGEST_TEACHER = os.environ.get("SUGGEST_TEACHER", "1") == "1"
SUGGEST_TEACHER_MODEL = os.environ.get("SUGGEST_TEACHER_MODEL", "claude-sonnet-5-5")


def sonnet_suggest(prompt, body, lv):
    d = anthropic_call({"model": SUGGEST_TEACHER_MODEL, "max_tokens": 500, "output_config": {"effort": "low"},
                        "system": "Return one JSON object only. No prose, no code fences.",
                        "messages": [{"role": "user", "content": prompt}]}, 30, "suggest")
    text = "".join(b.get("text", "") for b in d.get("content") or [] if b.get("type") == "text")
    a, b = text.find("{"), text.rfind("}")
    if a < 0 or b <= a:
        raise RuntimeError("no json")
    raw = json.loads(text[a:b + 1])
    if not raw.get("rungs"):
        raise RuntimeError("empty")
    mname, usage = d.get("model", SUGGEST_TEACHER_MODEL), d.get("usage") or {}
    if not body.get("nolog"):      # 빼 달라는 계정·계정 없는 요청은 Worker 가 nolog 로 알린다
        threading.Thread(target=lambda: _try(_spend_post, "claudelog-add", {
            "kind": "suggest", "model": mname, "lang": str(body.get("targetLang") or "en"), "native": str(body.get("nativeLang") or "ko"), "level": lv,
            "input": scrub(prompt), "output": scrub(json.dumps(raw, ensure_ascii=False)), "tout": usage.get("output_tokens", 0),
            "tin": usage.get("input_tokens", 0) + usage.get("cache_creation_input_tokens", 0) + usage.get("cache_read_input_tokens", 0)}, 20), daemon=True).start()
    return raw, mname


def _suggest_make(body, target, native, lv, turns, ckey, last_bot):
    chat = "\n".join(("LEARNER: " if t.get("mine") else "FRIEND: ") + str(t["text"]).strip()[:400] for t in turns) or "(the chat has just started)"
    d = str(body.get("draft") or "").strip()[:300]
    draft = ('The learner started typing (possibly in their own language): "%s". Build the ladder for THAT meaning.\n' % d.replace('"', "'")) if d else ""
    model = pick(body.get("targetLang"))
    prompt = SUGGEST_PROMPT.format(target=target, native=native, level=lv, chat=chat, draft=draft)
    if model is None:   # 로컬 모델이 없으면 Sonnet(2026-12-13 사용자 "Haiku 말고 sonnet으로 바꾸고 학습셋으로") — 안 되면 Haiku(2026-12-08)
        raw = None
        if SUGGEST_TEACHER:
            try:
                raw, mname = sonnet_suggest(prompt, body, lv)
                model = ("cloud", mname)
            except Exception as e:
                raw = None
                sys.stderr.write("%s suggest: Sonnet 실패(%s) -> Haiku\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), e))
        if raw is None:
            raw, model = haiku_json(prompt, 400, kind="suggest"), ("cloud", "claude-haiku-5-5")
    else:
        req = json.dumps(no_think(model[1], {"model": model[1], "stream": False, "format": "json", "keep_alive": -1,
                          "options": {"temperature": 0.7, "num_predict": 220, "num_ctx": ctx(model[0])},
                          "messages": [{"role": "user", "content": prompt}]})).encode()
        with urllib.request.urlopen(urllib.request.Request(model[0] + "/api/chat", req, {"Content-Type": "application/json"}), timeout=40) as r:
            raw = json.loads((json.load(r).get("message") or {}).get("content") or "{}")
    rungs = []
    for x in (raw.get("rungs") or [])[:3]:
        band, text = str((x or {}).get("band") or "")[:2].upper(), " ".join(str((x or {}).get("text") or "").split())[:200]
        if band in ("A2", "B1", "B2") and text:
            rungs.append({"band": band, "text": text})
    if not rungs:
        raise RuntimeError("empty")
    out = {"intent": " ".join(str(raw.get("intent") or "").split())[:80], "rungs": rungs, "model": model[1]}
    if not d and last_bot:
        with TR_LOCK:
            if len(SUG_CACHE) > 2000:
                SUG_CACHE.clear()
            SUG_CACHE[ckey] = out
    return out


SUG_CACHE = {}                       # (학습 언어 코드, 레벨, 봇의 마지막 말) → 추천 3단계
# 처리량 개선(2026-11-26 사용자 "처리량 개선 좋다"): 추천 미리 만들기는 기본 꺼짐 — 메시지마다 약 100토큰을 써서 GB10 한 대가
# 받는 사용자 수를 절반으로 줄였다(메시지당 160 → 약 70토큰). ✦ 를 누를 때만 만든다. 다시 켜려면 run_llm_gateway.sh 에 PRESUGGEST=1.
PRESUGGEST = os.environ.get("PRESUGGEST", "0") == "1"
SUG_SLOT = threading.Semaphore(1)    # 미리 만들기는 한 번에 한 건
try:   # 앱 언어 55개의 영어 이름(build_personas.py 가 만든 표) — LANG 에 없는 언어의 추천이 영어로 나오던 것을 막는다
    ALL_LANG = {x["code"]: x["en"] for x in json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "data", "persona_langs.json"), encoding="utf-8"))}
except Exception:
    ALL_LANG = {}
# 화면 언어로만 있는 코드(학습 언어 표에 없음) — 빠지면 설명이 기본값 언어로 나온다(2026-12-26 일기 앱 세션 보고).
for _c, _n in {"kk": "Kazakh", "km": "Khmer", "lo": "Lao", "mn": "Mongolian", "ms": "Malay", "my": "Burmese", "uz": "Uzbek",
               "nl": "Dutch", "fa": "Persian", "fil": "Filipino", "ar": "Arabic", "es": "Spanish", "pt": "Portuguese", "fr": "French"}.items():
    ALL_LANG.setdefault(_c, _n)


def presuggest(system, messages, reply, lang, native):
    """봇 답을 보낸 직후 다음 답 추천을 미리 만들어 둔다(2026-11-26) — ✦ 를 누르면 바로 나온다. 친구 방만(코치 방은 문제 풀이라 쓰지 않음)."""
    if not SUG_SLOT.acquire(blocking=False):
        return
    try:
        m = re.search(r"CEFR ([A-C][12])", system)
        hist = [{"mine": x["role"] == "user", "text": x["content"]} for x in messages[-7:]] + [{"mine": False, "text": reply}]
        suggest({"targetLang": lang, "nativeLang": native, "level": m.group(1) if m else "B1", "history": hist, "fresh": True})
    except Exception:
        pass
    finally:
        SUG_SLOT.release()


SCRIPT_RANGES = {
    "hangul": ((0x1100, 0x11FF), (0x3130, 0x318F), (0xAC00, 0xD7A3)),
    "kana": ((0x3040, 0x30FF),),
    "han": ((0x4E00, 0x9FFF), (0x3400, 0x4DBF)),
    "cyrillic": ((0x0400, 0x04FF),),
    "arabic": ((0x0600, 0x06FF), (0x0750, 0x077F)),
    "hebrew": ((0x0590, 0x05FF),),
    "greek": ((0x0370, 0x03FF),),
    "thai": ((0x0E00, 0x0E7F),),
    "devanagari": ((0x0900, 0x097F),),
    "bengali": ((0x0980, 0x09FF),),
    "gurmukhi": ((0x0A00, 0x0A7F),),
    "gujarati": ((0x0A80, 0x0AFF),),
    "tamil": ((0x0B80, 0x0BFF),),
    "telugu": ((0x0C00, 0x0C7F),),
    "kannada": ((0x0C80, 0x0CFF),),
    "malayalam": ((0x0D00, 0x0D7F),),
}
LANG_SCRIPT = {"ko": "hangul", "ja": "kana", "zh": "han", "tw": "han", "ru": "cyrillic", "uk": "cyrillic", "bg": "cyrillic",
               "sr": "cyrillic", "ar": "arabic", "fa": "arabic", "ur": "arabic", "he": "hebrew", "el": "greek", "th": "thai",
               "hi": "devanagari", "mr": "devanagari", "bn": "bengali", "pa": "gurmukhi", "gu": "gujarati", "ta": "tamil",
               "te": "telugu", "kn": "kannada", "ml": "malayalam"}
NATIVE_NAME = {"ko": "Korean", "ja": "Japanese", "zh": "Chinese", "tw": "Chinese", "ru": "Russian", "uk": "Ukrainian",
               "ar": "Arabic", "fa": "Persian", "ur": "Urdu", "he": "Hebrew", "el": "Greek", "th": "Thai", "hi": "Hindi",
               "bn": "Bengali", "bg": "Bulgarian", "sr": "Serbian", "mr": "Marathi", "pa": "Punjabi", "gu": "Gujarati",
               "ta": "Tamil", "te": "Telugu", "kn": "Kannada", "ml": "Malayalam"}
TR_CACHE = {}   # (원문, 학습 언어) → 번역문. 지난 턴의 메시지는 매 요청에 다시 오므로 다시 번역하지 않는다.
TR_LOCK = threading.Lock()


def script_of(code):
    return LANG_SCRIPT.get(str(code or "").lower().split("-")[0])


def in_script(ch, script):
    o = ord(ch)
    return any(a <= o <= b for a, b in SCRIPT_RANGES[script])


def written_in_native(text, native, lang):
    """모국어 문자로 쓴 메시지인가. 확실할 때만 True."""
    ns, ts = script_of(native), script_of(lang)
    if not ns or ns == ts:
        return False
    letters = [c for c in text if c.isalpha()]
    if len(letters) < 2:
        return False
    hit = sum(1 for c in letters if in_script(c, ns))
    if ns == "kana":  # 일본어는 한자가 섞인다 — 가나가 조금만 있어도 일본어(단, 학습 언어가 한자권이 아닐 때는 한자도 센다)
        if ts != "han":
            hit += sum(1 for c in letters if in_script(c, "han"))
        return sum(1 for c in letters if in_script(c, "kana")) >= 1 and hit / len(letters) >= 0.5
    return hit / len(letters) >= 0.6


def translate_to_target(text, native, target, limits=(3, 2)):
    key = (text, target)
    with TR_LOCK:
        if key in TR_CACHE:
            return TR_CACHE[key]
    src = NATIVE_NAME.get(str(native).lower().split("-")[0], "the source language")
    prompt = (f"You are a professional translator into {target}. Accurately convey the meaning and nuances of the original text "
              f"while adhering to {target} grammar, vocabulary, and cultural sensitivities. Produce only the {target} translation, "
              f"without any additional explanations or commentary. Please translate the following text from {src} into {target}:\n\n\n{text}")
    out = ""
    try:   # 2026-12-04 부터 Haiku(로컬 번역 모델은 지웠다). 대화 전체가 8초 한도 — 오래 기다리지 않는다
        out = " ".join(haiku(HAIKU_TR_SYSTEM.format(src=f"from {src} " if src != "the source language" else "", to=target), text, 600, limits[0], "voice_tr").split())
    except Exception:
        pass
    if not out:
        raise RuntimeError("no translation")
    with TR_LOCK:
        if len(TR_CACHE) > 5000:
            TR_CACHE.clear()
        TR_CACHE[key] = out
    return out


def tag_translated(messages, native, lang, target):
    """모국어로 쓴 학습자 메시지를 번역+표시로 바꾼다. 캐시에 없는 것은 최근 2개까지만 새로 번역(8초 한도), 실패하면 원문 그대로."""
    if not target or not script_of(native) or script_of(native) == script_of(lang):
        return messages, 0
    src = NATIVE_NAME.get(str(native).lower().split("-")[0], "another language")
    budget, n = 2, 0
    for m in reversed(messages):
        if m["role"] != "user" or not written_in_native(m["content"], native, lang):
            continue
        key = (m["content"], target)
        with TR_LOCK:
            cached = TR_CACHE.get(key)
        if cached is None:
            if budget <= 0:
                continue
            budget -= 1
            try:
                cached = translate_to_target(m["content"][:600], native, target)
            except Exception as e:
                sys.stderr.write("%s translate-tag failed: %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), type(e).__name__))
                budget = 0
                continue
        m["content"] = f"[translated from {src}] {cached}"
        n += 1
    return messages, n



def no_think(mdl, body):
    """Gemma 4 는 생각(thinking) 기능이 있다 — 켜지면 60토큰을 생각에 다 쓴다. 대화·메모·점검은 끈다."""
    if mdl.startswith("gemma4"):
        body["think"] = False
    return body


def ollama_stream(system, messages, max_tokens, temperature, model, limit=12):
    """글자가 만들어지는 대로 내준다(2026-11-28 스트리밍). limit = 첫 조각까지·조각 사이의 기다림 한도."""
    body = json.dumps(no_think(model[1], {
        "model": model[1], "stream": True, "keep_alive": -1,
        "options": {"temperature": temperature, "num_predict": max_tokens, "num_ctx": ctx(model[0])},
        "messages": [{"role": "system", "content": system}] + messages,
    })).encode()
    req = urllib.request.Request(model[0] + "/api/chat", body, {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=limit) as r:
        for line in r:
            if not line.strip():
                continue
            d = json.loads(line)
            piece = (d.get("message") or {}).get("content") or ""
            if piece:
                yield piece
            if d.get("done"):
                return


def ollama_chat(system, messages, max_tokens, temperature, model, limit=12):
    body = json.dumps(no_think(model[1], {
        "model": model[1],
        "stream": False,
        "keep_alive": -1,  # 2060 HDD 첫 로딩이 ~60초 — 내리지 않는다
        "options": {"temperature": temperature, "num_predict": max_tokens, "num_ctx": ctx(model[0])},
        "messages": [{"role": "system", "content": system}] + messages,
    })).encode()
    req = urllib.request.Request(model[0] + "/api/chat", body, {"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=limit) as r:  # Worker 는 8초(코치 20초)에 포기한다 — 오래 붙잡지 않는다
            return json.load(r)
    except Exception:
        if limit <= 12:
            BAD[model] = time.time() + 120  # 다음 요청은 다른 모델로. warmer 점검이 통과하면 바로 풀린다
        raise


LOADED = set()      # 마지막으로 확인한 "2060 에 올라와 있는 모델"
LOADED_AT = {}        # 서버 주소 → 마지막 확인 시각
RETRY_AFTER = {}    # 모델 → 다음 로딩 시도 시각
BAD = {}            # 모델 → 이 시각까지 쓰지 않음(올라와 있다고 나오지만 답을 못 내는 상태 — 2026-11-23 llama 러너가 밤새 멈춰 있었다)
FAILS = {}          # 모델 → 연속 점검 실패 횟수


def usable(m):
    return m in LOADED and time.time() >= BAD.get(m, 0)


def probe(h):
    """올라와 있는 모델이 실제로 답하는지 한 토큰으로 확인. 두 번 연속 실패하면 내렸다가(keep_alive 0) 다음 주기에 다시 올린다."""
    url, mdl = h
    body = json.dumps(no_think(mdl, {"model": mdl, "stream": False, "keep_alive": -1, "options": {"num_predict": 1, "num_ctx": ctx(url)},
                       "messages": [{"role": "user", "content": "hi"}]})).encode()
    try:
        urllib.request.urlopen(urllib.request.Request(url + "/api/chat", body, {"Content-Type": "application/json"}), timeout=45).read()
        FAILS.pop(h, None); BAD.pop(h, None)
        return
    except Exception:
        pass
    FAILS[h] = FAILS.get(h, 0) + 1
    BAD[h] = time.time() + (60 if FAILS[h] < 3 else 300)  # 2026-11-27: GB10 을 다른 작업과 같이 쓸 때 한 번 늦었다고 5분씩 빼면 대화가 통째로 멈췄다
    sys.stderr.write("%s warmer: %s loaded but not answering (%d)\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), mdl, FAILS[h]))
    if FAILS[h] >= 4:
        try:
            body = json.dumps({"model": mdl, "keep_alive": 0, "prompt": "", "stream": False}).encode()
            urllib.request.urlopen(urllib.request.Request(url + "/api/generate", body, {"Content-Type": "application/json"}), timeout=60).read()
            sys.stderr.write("%s warmer: unloaded stuck %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), mdl))
            FAILS.pop(h, None); LOADED.discard(h)
        except Exception as e:
            sys.stderr.write("%s warmer: unload %s failed %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), mdl, type(e).__name__))


def refresh(url, timeout=3):
    try:
        with urllib.request.urlopen(url + "/api/ps", timeout=timeout) as r:
            names = {m.get("name") for m in json.load(r).get("models", [])}
        for h in [h for h in LOADED if h[0] == url]:
            LOADED.discard(h)
        LOADED.update((url, n) for n in names)
        LOADED_AT[url] = time.time()
        return True
    except Exception:
        return False


def pick(lang=None):
    """대화·메모 모델. GB10 주력이 올라와 답하면 그것, 아니면 2060 보조, 둘 다 없으면 None(→ 503).
    이미 올라와 있는 모델로만 보낸다 — 안 올라온 모델로 보내면 요청이 끊길 때 Ollama 가 진행 중인 로딩까지 취소한다(2026-11-22 사고).
    로딩은 warmer 만 길게 기다리며 한다."""
    for h in (CHAT, CHAT_SECOND, CHAT_BACKUP):
        if h is None:
            continue
        if time.time() - LOADED_AT.get(h[0], 0) > 20:
            refresh(h[0])  # 실패하면 마지막으로 본 목록을 그대로 쓴다
        if usable(h):
            return h
    return None


def warmer(url, handles):
    """2분마다 이 서버에 모델이 올라와 있는지 보고, 없으면 올린다(서버마다 스레드 하나). 로딩은 15분까지 기다리고 실패하면 5분 뒤 다시."""
    tag = name_of(url)
    while True:
        try:
            if refresh(url, 10):
                for h in (handles() if callable(handles) else handles):
                    mdl = h[1]
                    if h in LOADED:
                        probe(h)
                        continue
                    if time.time() < RETRY_AFTER.get(h, 0):
                        continue
                    RETRY_AFTER[h] = time.time() + 300
                    sys.stderr.write("%s warmer[%s]: %s not loaded -> loading\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), tag, mdl))
                    body = json.dumps({"model": mdl, "keep_alive": -1, "prompt": "", "stream": False}).encode()
                    urllib.request.urlopen(urllib.request.Request(url + "/api/generate", body,
                                           {"Content-Type": "application/json"}), timeout=900).read()
                    RETRY_AFTER.pop(h, None); LOADED.add(h); LOADED_AT[url] = time.time()
                    sys.stderr.write("%s warmer[%s]: loaded %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), tag, mdl))
            else:
                sys.stderr.write("%s warmer[%s]: ps timeout\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), tag))
        except Exception as e:
            sys.stderr.write("%s warmer[%s]: %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), tag, type(e).__name__))
        time.sleep(120)


class Handler(BaseHTTPRequestHandler):
    server_version = "chatlish-llm/1"

    def log_message(self, fmt, *args):  # 본문·키는 남기지 않는다
        sys.stderr.write("%s %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), fmt % args))

    def _send(self, code, obj):
        data = json.dumps(obj, ensure_ascii=False).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def _authed(self):
        got = self.headers.get("Authorization", "")
        return bool(KEY) and hmac.compare_digest(got, "Bearer " + KEY)

    def do_GET(self):
        if self.path == "/health":
            return self._send(200, {"ok": True})
        if self.path == "/v1/backends":   # 어느 일이 어느 서버로 가는지와 지금 상태(운영 점검용)
            if not self._authed():
                return self._send(401, {"error": "unauthorized"})
            row = lambda h: {"server": name_of(h[0]), "model": h[1], "loaded": h in LOADED, "usable": usable(h), "ctx": ctx(h[0])}
            return self._send(200, {
                "chat": [row(h) for h in (CHAT, CHAT_SECOND, CHAT_BACKUP) if h],
                "translate": [row(h) for h in (TR, TR_FAST, TR_BACKUP)],
                "report": [dict(row(r["h"]), par=r["par"], busy=r["busy"]) for r in REPORT_HANDLES] or "chat 모델로 한 번에 한 장"})
        # 지도 타일(2026-11-26, 직접 운영): /v1/tiles/z/x/y.
        #   먼저 GB10 의 전 세계 전체 지도(planet.pmtiles, 줌 0~15, pmtiles serve 100.84.94.23:8796)를 보고,
        #   없거나 실패하면 줌 11 까지는 M6 의 world_z11(127.0.0.1:8794)로 대신한다. 없는 타일은 204.
        m = re.match(r"^/v1/tiles/(\d{1,2})/(\d{1,7})/(\d{1,7})$", self.path)
        if m:
            if not self._authed():
                return self._send(401, {"error": "unauthorized"})
            z = int(m.group(1))
            # 2026-12-11: 지도는 도시 수준(줌 11)까지만 — GB10 의 world_z11.pmtiles. 전체 지도(planet)는 PC E:\\backup\\chatlish_tiles 로 옮기고 지웠다.
            srcs = [TILES_GB10 + "/world_z11/%s/%s/%s.mvt" % m.groups()] if z <= 11 else []
            data, enc, code, src = b"", None, 204, ""
            for i, u in enumerate(srcs):
                try:
                    req = urllib.request.Request(u, headers={"Accept-Encoding": "gzip"})
                    with urllib.request.urlopen(req, timeout=4 if i == 0 else 8) as r:
                        data, enc, code, src = r.read(), r.headers.get("Content-Encoding"), 200, ("gb10" if i == 0 else "m6")
                    break
                except urllib.error.HTTPError as e:
                    # GB10 에 파일이 아직 없으면 404 — 다음 출처로. 파일은 있는데 그 타일만 없으면(바다 등) 204.
                    code = 204 if e.code in (204, 404) else 502
                    if e.code == 204:
                        break
                except Exception:
                    code = 502
            if not data and code == 200:
                code = 204
            self.send_response(code)
            self.send_header("Content-Type", "application/x-protobuf")
            if src:
                self.send_header("X-Tile-Source", src)
            if enc and data:
                self.send_header("Content-Encoding", enc)
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            if data:
                self.wfile.write(data)
            return
        self._send(404, {"error": "not found"})

    def do_POST(self):
        if not self._authed():
            return self._send(401, {"error": "unauthorized"})
        w = self.headers.get("x-who") or ""
        _CTX.who = w if w in ("app", "test") else "anon"
        if self.path not in ("/v1/chat", "/v1/flashcards", "/v1/memory", "/v1/suggest", "/v1/transcribe", "/v1/translate", "/v1/report", "/v1/report/get", "/v1/verify/photo", "/v1/face/detect", "/v1/teach", "/v1/units/find", "/v1/units/drill", "/v1/units/prep", "/v1/diary/prompts", "/v1/diary/correct"):
            return self._send(404, {"error": "not found"})
        n = int(self.headers.get("Content-Length") or 0)
        if n <= 0 or n > (MAX_AUDIO_BODY if self.path == "/v1/transcribe" else MAX_PHOTO_BODY if self.path in ("/v1/verify/photo", "/v1/face/detect", "/v1/report") else MAX_BODY):
            return self._send(413, {"error": "bad size"})
        if self.path in ("/v1/report", "/v1/report/get"):
            try:
                body = json.loads(self.rfile.read(n))
                return self._send(200, report_start(body) if self.path == "/v1/report" else report_get(body))
            except ValueError:
                return self._send(400, {"error": "too few turns"})
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
        if self.path in ("/v1/diary/prompts", "/v1/diary/correct"):
            # 외국어 일기(2026-12-25 자산화 7일차): 글감 고르기(모델 없음) · 교정(Sonnet, 저장하지 않음)
            try:
                b = json.loads(self.rfile.read(n))
                lang = str(b.get("lang") or "")[:8].lower()
                if self.path == "/v1/diary/prompts":
                    return self._send(200, diary.pick(lang, str(b.get("level") or "A2")[:2], str(b.get("tp") or "")[:20] or None, str(b.get("kind") or "")[:12] or None,
                                                      str(b.get("seed") or "")[:80], b.get("n") or 3, [str(x)[:12] for x in (b.get("done") or [])[:400]]))
                return self._send(200, diary_correct(b))
            except ValueError as e:
                return self._send(400, {"error": str(e)[:40]})
            except Exception as e:
                return self._send(502, {"error": "diary: " + type(e).__name__})
        if self.path in ("/v1/units/find", "/v1/units/drill", "/v1/units/prep"):
            # 태그로 단원 찾기·약점 처방 문제(2026-12-24). 모델을 부르지 않는다 — 파일에서 고른다.
            try:
                b = json.loads(self.rfile.read(n))
                lang, seed = str(b.get("lang") or "")[:8], str(b.get("seed") or "")[:80]
                if self.path == "/v1/units/prep":      # 대화 전 준비 카드(2026-12-25): 상대 관심사에 맞는 단원에서 써 볼 표현
                    return self._send(200, units.prep(lang, str(b.get("level") or "A2")[:2], str(b.get("bot") or "")[:40], seed))
                if self.path == "/v1/units/drill":
                    return self._send(200, units.drill(lang, str(b.get("level") or "A2")[:2], b.get("wk"), b.get("n") or 5, seed, bool(b.get("voice"))))
                free = b.get("free")
                return self._send(200, units.find(lang, lv=b.get("lv"), wk=b.get("wk"), tp=b.get("tp"), sk=str(b.get("sk") or "")[:20] or None,
                                                  fn=b.get("fn"), qt=b.get("qt"), reg=str(b.get("reg") or "")[:12] or None, bd=b.get("bd"),
                                                  coach=str(b.get("coach") or "")[:60] or None, ex=str(b.get("ex") or "")[:12] or None,
                                                  voice=bool(b.get("voice")), free=None if free is None else bool(free),
                                                  limit=b.get("limit") or 10, seed=seed, items=b.get("items") is not False))
            except Exception as e:
                return self._send(502, {"error": "units: " + type(e).__name__})
        if self.path == "/v1/teach":
            # 클라우드 예비 경로용(2026-11-28): 코치 단원·친구 방 연습 초점 글만 내준다 — Worker 가 Haiku 로 넘길 때 붙인다.
            try:
                body = json.loads(self.rfile.read(n))
                system, target = str(body.get("system") or "")[:6000], str(body.get("target") or "English")[:40]
                seed, turns = str(body.get("seed") or "")[:120], body.get("turns")
                coach = str(body.get("coach") or "")[:60]
                if coach and teach.has(coach):
                    return self._send(200, {"block": teach.block(coach, seed, turns, target, system), "coach": True})
                if body.get("focus"):
                    return self._send(200, {"block": teach.focus_block(str(body.get("focus"))[:60], seed, turns, target, system, str(body.get("lang") or "")[:8]), "coach": False})
                return self._send(200, {"block": "", "coach": False})
            except Exception as e:
                return self._send(502, {"error": "teach: " + type(e).__name__})
        if self.path == "/v1/face/detect":
            try:
                return self._send(200, face_detect(json.loads(self.rfile.read(n))))
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
        if self.path == "/v1/verify/photo":
            try:
                return self._send(200, verify_photo(json.loads(self.rfile.read(n))))
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
        if self.path == "/v1/translate":
            try:
                body = json.loads(self.rfile.read(n))
                t0 = time.time()
                out = translate_text(body)
                out["ms"] = int((time.time() - t0) * 1000)
                return self._send(200, out)
            except ValueError:
                return self._send(400, {"error": "bad request"})
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
        if self.path == "/v1/transcribe":
            try:
                body = json.loads(self.rfile.read(n))
            except Exception:
                return self._send(400, {"error": "bad request"})
            t0 = time.time()
            try:
                out = transcribe(body)
                out["ms"] = int((time.time() - t0) * 1000)
                return self._send(200, out)
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
        if self.path == "/v1/flashcards":
            try:
                body = json.loads(self.rfile.read(n))
            except Exception:
                return self._send(400, {"error": "bad request"})
            if not CARD_SLOTS.acquire(timeout=30):
                return self._send(503, {"error": "busy"})
            t0 = time.time()
            try:
                cards = card_extract(body)
                return self._send(200, {"cards": cards, "model": CARD_USED[0], "ms": int((time.time() - t0) * 1000)})
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
            finally:
                CARD_SLOTS.release()
        if self.path == "/v1/suggest":
            try:
                body = json.loads(self.rfile.read(n))
            except Exception:
                return self._send(400, {"error": "bad request"})
            if not SLOTS.acquire(timeout=6):
                return self._send(503, {"error": "busy"})
            t0 = time.time()
            try:
                out = suggest(body)
                out["ms"] = int((time.time() - t0) * 1000)
                return self._send(200, out)
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
            finally:
                SLOTS.release()
        if self.path == "/v1/memory":
            try:
                body = json.loads(self.rfile.read(n))
            except Exception:
                return self._send(400, {"error": "bad request"})
            if not SLOTS.acquire(timeout=20):  # 대화와 같은 2060 슬롯 — 급하지 않으니 더 오래 줄 선다
                return self._send(503, {"error": "busy"})
            t0 = time.time()
            try:
                out = memory_extract(body)
                out["ms"] = int((time.time() - t0) * 1000)
                return self._send(200, out)
            except Exception as e:
                return self._send(502, {"error": "upstream: " + type(e).__name__})
            finally:
                SLOTS.release()
        try:
            body = json.loads(self.rfile.read(n))
            system = str(body.get("system") or "")[:6000]
            messages = [
                {"role": "assistant" if m.get("role") == "assistant" else "user",
                 "content": str(m.get("content") or "")[:2000]}
                for m in (body.get("messages") or [])[-MAX_MESSAGES:]
            ]
            max_tokens = max(16, min(int(body.get("max_tokens") or 90), MAX_TOKENS))
            temperature = max(0.0, min(float(body.get("temperature") or 0.8), 1.2))
            model = pick(body.get("lang"))
            native, lang, target = str(body.get("native") or "")[:8], str(body.get("lang") or "en")[:8], str(body.get("target") or "")[:40]
            if not messages:
                raise ValueError("no messages")
            # 코치 방: 자체 커리큘럼의 학습 항목을 붙여 문제를 내게 한다(teach.py·curriculum.py, 2026-11-27 — 책 조각은 TEACH_SOURCE=books 일 때만)
            limit = 12
            coach = str(body.get("coach") or "")[:60]
            if coach and teach.has(coach):
                system += teach.block(coach, str(body.get("seed") or "")[:120], body.get("turns"), target or "English", system)
                max_tokens, limit = 170, 28   # 문제를 읽어 줘야 해서 길다
            elif body.get("focus"):   # 나라별 AI 친구 방: 같은 커리큘럼의 항목을 대화 속에 녹인다(문제는 내지 않음, 2026-11-27)
                system += teach.focus_block(str(body.get("focus"))[:60], str(body.get("seed") or "")[:120], body.get("turns"), target or "English", system, lang)
        except Exception:
            return self._send(400, {"error": "bad request"})
        if model is None or not SLOTS.acquire(timeout=4):
            # 로컬 모델이 없거나 4초 넘게 밀리면 여기서 바로 Haiku 로(2026-12-08) — 코치 단원·연습 초점이 붙은 지시문 그대로 간다.
            # (전에는 503 을 돌려 Worker 가 Haiku 를 불렀는데, 그 길에는 단원이 없어 코치가 즉석 문제를 냈다.) 실패하면 예전처럼 503.
            t0 = time.time()
            try:
                reply = haiku_chat(system + ("" if coach and teach.has(coach) else FRIEND_CLOUD_RULE), messages, max(max_tokens, 120) if not coach else 400, kind="coach" if coach else "chat")
                if not reply:
                    raise RuntimeError("empty")
            except Exception as e:
                sys.stderr.write("%s cloud chat failed: %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), type(e).__name__))
                return self._send(503, {"error": "warming up" if model is None else "busy"})
            out = {"reply": reply, "model": "claude-haiku-5-5", "backend": "cloud", "translated": False, "ms": int((time.time() - t0) * 1000)}
            if body.get("stream"):
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream; charset=utf-8")
                self.send_header("Cache-Control", "no-cache")
                self.end_headers()
                try:
                    for o in ({"d": reply}, dict(out, done=True)):
                        self.wfile.write(b"data: " + json.dumps(o, ensure_ascii=False).encode() + b"\n\n")
                    self.wfile.flush()
                except (BrokenPipeError, ConnectionResetError):
                    pass
                return
            return self._send(200, out)
        t0 = time.time()
        try:
            original = messages[-1]["content"] if messages[-1]["role"] == "user" else ""
            messages, translated = tag_translated(messages, native, lang, target)
            seen = messages[-1]["content"]
            if original and lookup.SERVE:  # 룩업 서빙(기본 꺼짐): 검수 통과한 답이 맞으면 참고로 붙인다
                system += lookup.reference(system, original, seen, lang)
            if body.get("stream"):
                # 스트리밍: 한 줄에 사건 하나(SSE). d = 글자 조각, 마지막에 done + 전체 답.
                self.send_response(200)
                self.send_header("Content-Type", "text/event-stream; charset=utf-8")
                self.send_header("Cache-Control", "no-cache")
                self.end_headers()
                def ev(o):
                    self.wfile.write(b"data: " + json.dumps(o, ensure_ascii=False).encode() + b"\n\n")
                    self.wfile.flush()
                parts = []
                try:
                    for piece in ollama_stream(system, messages, max_tokens, temperature, model, limit):
                        parts.append(piece)
                        ev({"d": piece})
                    reply = " ".join("".join(parts).split())
                    if not reply:
                        raise RuntimeError("empty")
                    ev({"done": True, "reply": reply, "model": model[1], "translated": translated, "ms": int((time.time() - t0) * 1000)})
                except (BrokenPipeError, ConnectionResetError):
                    return
                except Exception as e:
                    try:
                        ev({"error": "upstream: " + type(e).__name__})
                    except Exception:
                        pass
                    return
            else:
              d = ollama_chat(system, messages, max_tokens, temperature, model, limit)
              reply = " ".join((d.get("message") or {}).get("content", "").split())  # 줄바꿈·겹공백 정리
              if not reply:
                raise RuntimeError("empty")
              self._send(200, {"reply": reply, "model": model[1], "backend": name_of(model[0]), "tokens": d.get("eval_count", 0), "translated": translated,
                             "ms": int((time.time() - t0) * 1000)})
            pass   # 미리 번역은 2026-12-04 끔 — 번역이 Haiku(0.8초)라 버튼을 누를 때 만든다
            if PRESUGGEST and not coach:
                threading.Thread(target=presuggest, args=(system, messages, reply, lang, native), daemon=True).start()
            if original:  # 파서 라우팅·룩업 수집 — 응답을 보낸 뒤 뒤에서(대화 지연 없음)
                threading.Thread(target=lookup.observe, args=(system, original, seen, reply, lang, target), daemon=True).start()
        except Exception as e:
            self._send(502, {"error": "upstream: " + type(e).__name__})
        finally:
            SLOTS.release()


if __name__ == "__main__":
    if not KEY:
        sys.exit("CHATLISH_LLM_KEY 가 없음 — Doppler keys/prd 에서 주입해 실행")
    for _ in range(FREE_REPORT_WORKERS):
        threading.Thread(target=_free_worker, daemon=True).start()
    warm = {}   # 서버 주소 → 올려 둘 모델들(서버마다 스레드 하나)
    for h in [CHAT, CHAT_SECOND] + [r["h"] for r in REPORT_HANDLES]:   # 번역 모델은 2026-12-04 지움(Haiku)
        if h and h[0] != BACKUP_UPSTREAM and h not in warm.setdefault(h[0], []):
            warm[h[0]].append(h)
    for url, hs in warm.items():
        threading.Thread(target=warmer, args=(url, tuple(hs)), daemon=True).start()
    # 2060 은 6GB 라 한 번에 한 모델만 올라간다(2026-11-27 재설치, MAX_LOADED_MODELS=1) — 대화 보조만 올려 두고,
    # 번역 보조는 쓸 때 올라온다(그때 대화 보조가 밀려나고, 2분 안에 warmer 가 다시 올린다).
    # 2026-11-28: 평소에는 빠른 번역용 translategemma:4b 를 올려 두고, GB10 대화 모델이 안 될 때만 대화 보조(gemma3:4b)로 바꿔 올린다.
    threading.Thread(target=warmer, args=(BACKUP_UPSTREAM, (CHAT_BACKUP,)), daemon=True).start()  # 빠른 번역이 GB10 12B 로 정해져 2060 은 다시 대화 보조만 올려 둔다(번역 보조 4B 는 쓸 때 올라온다)
    ThreadingHTTPServer.request_queue_size = 128  # 기본 5 는 동시 8건에서 연결이 끊긴다(2026-11-22 부하 시험)
    ThreadingHTTPServer.daemon_threads = True
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
