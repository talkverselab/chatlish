#!/usr/bin/env python3
"""챗리쉬 룩업 — 파서 라우팅 → RAG (2026-11-25).

흐름
  1) 파서 라우팅(route): 학습자 메시지가 "언어 질문"(뜻·말하는 법·차이·문법·쓰임)인지 가른다.
     규칙(정규식) → 임베딩 kNN(embeddinggemma, 씨앗 문장과 비교) → 애매하면 기권 = 일반 대화.
  2) 수집(observe): 대화 응답을 보낸 뒤 뒤에서 돈다. 턴 수를 세고, 언어 질문이면 대기열에 넣는다.
     같은 언어의 앞선 질문과 얼마나 닮았는지(repeat_sim)도 같이 적는다 — "같은 질문이 다시 오는 비율" 측정용.
  3) 판별(judge, 새벽): 대기열의 질문·답 한 쌍을 주력 모델이 JUDGE_PROMPT 로 본다. general && !pii 이고
     코드 거름(기억 메모의 이름·직장 단어)도 통과한 것만 후보(candidate)로 저장. 원문은 판별 뒤 지운다.
  4) 검수(review, 새벽): LOOKUP_REVIEW_MODEL 이 후보를 다시 본다. 통과한 것만 approved. 지금은 모델 미지정(70B 보류) → 건너뜀.
  5) 서빙(reference): LOOKUP_SERVE=1 일 때만. 언어 질문에 approved 항목이 가깝게 맞으면 시스템 프롬프트에 참고 답을 붙인다.
     기본은 꺼 둔다 — 처음 2주는 저장·측정만(사용자 메모 2026-11-24).

저장 단위 = 언어 + 레벨. 만든 모델·프롬프트 버전을 항목마다 적는다.
명령: python3 lookup.py judge | review | nightly | stats | route "<문장>"
"""
import array, json, math, os, re, sqlite3, sys, threading, time, urllib.request

UPSTREAM = os.environ.get("LLM_UPSTREAM", "http://100.84.94.23:11434")
EMBED_MODEL = os.environ.get("LOOKUP_EMBED_MODEL", "embeddinggemma:300m")
JUDGE_MODEL = os.environ.get("LOOKUP_JUDGE_MODEL", "gemma4:31b-it-qat")
REVIEW_MODEL = os.environ.get("LOOKUP_REVIEW_MODEL", "")  # 비워 두면 검수를 건너뛴다 — 70B 는 일단 쓰지 않음(사용자 지시 2026-11-25)
DB = os.environ.get("LOOKUP_DB", os.path.expanduser("~/chatlish-data/lookup.db"))
SERVE = os.environ.get("LOOKUP_SERVE", "0") == "1"
JUDGE_V, REVIEW_V = "judge-v1", "review-v1"
T_EMBED = float(os.environ.get("LOOKUP_T_EMBED", "0.62"))    # 씨앗과의 유사도 하한(임베딩 라우팅)
T_MARGIN = float(os.environ.get("LOOKUP_T_MARGIN", "0.06"))  # 언어 질문 씨앗 − 일반 대화 씨앗 차이 하한
T_REPEAT = float(os.environ.get("LOOKUP_T_REPEAT", "0.85"))  # 이 이상이면 "같은 질문이 다시 옴"
T_SERVE = float(os.environ.get("LOOKUP_T_SERVE", "0.88"))    # 서빙 때 approved 항목과의 유사도 하한
T_DEDUPE = 0.93
BUSY = threading.BoundedSemaphore(2)

# ── 1) 파서 라우팅 ───────────────────────────────────────────────────────────
RULES = [re.compile(p, re.I) for p in (
    # 한국어
    r"(무슨|어떤)\s*(뜻|의미)|(뜻|의미)(이|가|은|는)?\s*(뭐|뭔|무엇|뭘까|어떻게)|어떻게\s*(말해|말하|표현|써|쓰|읽|발음)"
    r"|뭐라고\s*(해|하|말|불러|부르)|[가-힣]+어로\s*(뭐|뭔|어떻게|무엇)|차이(가|는|점이|점은)?\s*(뭐|뭔|무엇|있|알려|궁금)"
    r"|언제\s*(써|쓰|사용)|(이랑|랑|와|과|하고).{0,24}(뭐가|어느|어떤|어떻게).{0,8}(달라|다른|다르|맞)|(이|가)\s*맞(아|나|는\s*표현|아요|나요)\s*\?"
    r"|문법(이|적으로|상)|맞는\s*(표현|문장|말)",
    # 영어
    r"\bwhat (does|do(?! you mean)|is|'s|did) .{1,60}?\bmean(s|ing)?\b|\bmeaning of\b|\bhow (do|can|should|would) (you|i|we|people) (say|spell|pronounce|write)\b"
    r"|\bhow to (say|spell|pronounce)\b|\b(difference|different) between\b|\bwhat('s| is) the (difference|word for|past tense|plural|opposite)\b"
    r"|\bis (it|this|that) (correct|right|natural|okay|ok) to say\b|\bwhich (one )?is (correct|right|more natural|better)\b"
    r"|\bwhen (do|should|can) (you|i|we) use\b|\b(can|do|should) (i|you|we) say\b|\bis it ['\"“‘].{1,40}['\"”’] or ['\"“‘]|\bis ['\"“‘].{1,60}['\"”’] (correct|right|natural)\b|\bhow do (you|i) use\b",
    # 일본어
    r"(どういう|どんな)意味|意味(は|って)(何|なん)|って(何|なに|なん)(ですか|？|\?)|とは何|何と言|なんて言|どう(言|書|読|使)|違い(は|って|が)|使い分け|正しい(です)?か|文法",
    # 중국어
    r"什么意思|什麼意思|啥意思|怎么说|怎麼說|怎么读|怎麼讀|怎么用|怎麼用|有什么(区别|不同)|有什麼(區別|不同)|的区别|的區別|语法|語法",
    # 유럽어·동남아어·러시아어·태국어
    r"qu[eé] significa|c[oó]mo se (dice|escribe|pronuncia|usa)|diferencia entre|significado de",
    r"que (veut dire|signifie)|[çc]a veut dire quoi|comment (dit-on|on dit|dire|écrire|prononcer)|diff[ée]rence entre",
    r"was (bedeutet|heißt)\b|wie sagt man|wie (schreibt|spricht) man|unterschied zwischen",
    r"o que significa|como se (diz|escreve|pronuncia)|diferen[çc]a entre|cosa (significa|vuol dire)|come si (dice|scrive|pronuncia)|differenza tra",
    r"nghĩa là gì|nói (thế|như thế) nào|khác (nhau|gì)|apa artinya|artinya apa|apa arti\b|bagaimana (cara )?(bilang|mengatakan)|apa bedanya|perbedaan antara",
    r"что (значит|означает)|как (сказать|пишется|произносится)|в ч[её]м разница|разница между|แปลว่าอะไร|หมายความว่า(อะไร|ยังไง)|พูดว่า(อย่างไร|ยังไง)|ต่างกัน(อย่างไร|ยังไง)",
)]
SEED_Q = [
    "What does this word mean?", "How do you say this in English?", "What is the difference between these two words?",
    "Is this sentence grammatically correct?", "When do you use this expression?", "Which of these two expressions is right?",
    "How do you pronounce this word?", "What is the past tense of this verb?",
    "이 단어 무슨 뜻이야?", "이거 영어로 어떻게 말해?", "두 표현의 차이가 뭐야?", "이 문장 문법이 맞아?",
]
SEED_CHAT = [
    "I had ramen for lunch today.", "This weekend I will ride bikes by the river with my friend.", "What did you do yesterday?",
    "I am so tired because I worked overtime.", "Do you like movies?", "Where do you live?", "What do you mean? Are you serious?",
    "오늘 야근해서 너무 피곤해.", "주말에 뭐 할 거야?", "나는 음악 듣는 걸 좋아해.", "What is your job?", "Tell me about your city.",
]
_SEEDS = {}


def embed(texts, timeout=6):
    """정규화한 벡터 목록. embeddinggemma 는 과제 머리말을 붙여야 한다 — 질문끼리 비교이므로 양쪽 다 같은 머리말."""
    body = json.dumps({"model": EMBED_MODEL, "keep_alive": -1,
                       "input": ["task: sentence similarity | query: " + t[:500] for t in texts]}).encode()
    with urllib.request.urlopen(urllib.request.Request(UPSTREAM + "/api/embed", body, {"Content-Type": "application/json"}), timeout=timeout) as r:
        out = []
        for v in json.load(r)["embeddings"]:
            n = math.sqrt(sum(x * x for x in v)) or 1.0
            out.append(array.array("f", (x / n for x in v)))
        return out


def cos(a, b):
    return sum(x * y for x, y in zip(a, b))


def _seeds():
    if not _SEEDS:
        vs = embed(SEED_Q + SEED_CHAT, timeout=20)
        _SEEDS["q"], _SEEDS["c"] = vs[:len(SEED_Q)], vs[len(SEED_Q):]
    return _SEEDS


def route(texts, vec=None):
    """→ (route, score). route = 'langq_rule' | 'langq_embed' | 'chat'. texts = 같은 메시지의 원문·번역문."""
    for t in texts:
        if t and any(r.search(t) for r in RULES):
            return "langq_rule", 1.0
    if vec is None:
        return "chat", 0.0
    s = _seeds()
    q, c = max(cos(vec, v) for v in s["q"]), max(cos(vec, v) for v in s["c"])
    if q >= T_EMBED and q - c >= T_MARGIN:
        return "langq_embed", round(q, 3)
    return "chat", round(q, 3)  # 애매하면 기권


# ── 저장소 ──────────────────────────────────────────────────────────────────
def db():
    os.makedirs(os.path.dirname(DB), exist_ok=True)
    c = sqlite3.connect(DB, timeout=15)
    c.execute("PRAGMA journal_mode=WAL")
    c.executescript("""
    CREATE TABLE IF NOT EXISTS turns(day TEXT, lang TEXT, level TEXT, route TEXT, n INTEGER, PRIMARY KEY(day,lang,level,route));
    CREATE TABLE IF NOT EXISTS queue(id INTEGER PRIMARY KEY, ts REAL, lang TEXT, target TEXT, level TEXT, route TEXT, score REAL,
      learner TEXT, reply TEXT, pii_terms TEXT, emb BLOB, repeat_sim REAL, status TEXT DEFAULT 'pending', verdict TEXT);
    CREATE TABLE IF NOT EXISTS entries(id INTEGER PRIMARY KEY, lang TEXT, target TEXT, level TEXT, question TEXT, answer TEXT, emb BLOB,
      status TEXT DEFAULT 'candidate', seen INTEGER DEFAULT 1, hits INTEGER DEFAULT 0, reason TEXT, review_reason TEXT,
      judge_model TEXT, judge_prompt TEXT, review_model TEXT, review_prompt TEXT, created REAL, reviewed REAL);
    CREATE INDEX IF NOT EXISTS entries_ls ON entries(lang, level, status);
    CREATE INDEX IF NOT EXISTS queue_ls ON queue(lang, status);
    """)
    return c


def _vec(blob):
    a = array.array("f"); a.frombytes(blob); return a


LEVEL_RE = re.compile(r"CEFR ([A-C][12])")
SLOT_RE = re.compile(r"^- (?:Name|Work / school now|Lives in|People and pets): (.+)$", re.M)
STOP = set("the and for with from that this she her his him they them their works work working lives live living student school company "
           "university friend friends mother father mom dad sister brother wife husband dog cat pet years old team office".split())


def pii_terms(system):
    """Worker 가 시스템 프롬프트에 붙인 기억 메모(우선 칸)에서 이름·직장·사는 곳·주변 사람 단어를 뽑는다(코드 거름용)."""
    out = set()
    for val in SLOT_RE.findall(system or ""):
        for w in re.findall(r"[^\W\d_]{2,}", val):
            if w.isascii():
                if len(w) >= 3 and w[0].isupper() and w.lower() not in STOP:
                    out.add(w.lower())
            else:
                out.add(w.lower())
    return sorted(out)


def has_pii(terms, *texts):
    blob = " ".join(t.lower() for t in texts if t)
    return any((re.search(r"\b" + re.escape(t) + r"\b", blob) if t.isascii() else t in blob) for t in terms)


TAG_RE = re.compile(r"^\[translated from [^\]]+\]\s*")


# ── 2) 수집 ─────────────────────────────────────────────────────────────────
def observe(system, original, seen, reply, lang, target):
    """대화 응답을 보낸 뒤 뒤에서 호출. 실패해도 대화에는 영향이 없다."""
    if not BUSY.acquire(blocking=False):
        return
    try:
        seen = TAG_RE.sub("", seen or "")
        m = LEVEL_RE.search(system or "")
        level = m.group(1) if m else "B1"
        vec = None
        r, score = route((original, seen))
        if r == "chat" and len(seen) <= 200 and ("?" in seen or "？" in seen or "?" in (original or "")):
            try:  # 규칙에 안 걸린 물음표 문장만 임베딩으로 한 번 더 본다
                vec = embed([seen])[0]
                r, score = route((), vec)
            except Exception:
                pass
        c = db()
        with c:
            c.execute("INSERT INTO turns VALUES(?,?,?,?,1) ON CONFLICT(day,lang,level,route) DO UPDATE SET n=n+1",
                      (time.strftime("%Y-%m-%d"), lang, level, r))
            if r != "chat":
                if vec is None:
                    vec = embed([seen])[0]
                rep = 0.0
                for (b,) in c.execute("SELECT emb FROM queue WHERE lang=? AND emb IS NOT NULL ORDER BY id DESC LIMIT 3000", (lang,)):
                    rep = max(rep, cos(vec, _vec(b)))
                c.execute("INSERT INTO queue(ts,lang,target,level,route,score,learner,reply,pii_terms,emb,repeat_sim) VALUES(?,?,?,?,?,?,?,?,?,?,?)",
                          (time.time(), lang, target, level, r, score, seen[:600], reply[:600], json.dumps(pii_terms(system), ensure_ascii=False),
                           vec.tobytes(), round(rep, 4)))
        c.close()
    except Exception as e:
        sys.stderr.write("%s lookup observe failed: %s\n" % (time.strftime("%Y-%m-%d %H:%M:%S"), type(e).__name__))
    finally:
        BUSY.release()


# ── 5) 서빙(기본 꺼짐) ──────────────────────────────────────────────────────
def reference(system, original, seen, lang):
    """approved 항목이 가깝게 맞으면 시스템 프롬프트에 붙일 문단을, 아니면 ''. LOOKUP_SERVE=1 일 때만 동작."""
    if not SERVE:
        return ""
    try:
        seen = TAG_RE.sub("", seen or "")
        vec = embed([seen], timeout=1.5)[0]
        r, _ = route((original, seen), vec)
        if r == "chat":
            return ""
        m = LEVEL_RE.search(system or "")
        level = m.group(1) if m else "B1"
        c = db()
        best, row = 0.0, None
        for rid, q, a, b in c.execute("SELECT id,question,answer,emb FROM entries WHERE lang=? AND level=? AND status='approved'", (lang, level)):
            s = cos(vec, _vec(b))
            if s > best:
                best, row = s, (rid, q, a)
        if row and best >= T_SERVE:
            with c:
                c.execute("UPDATE entries SET hits=hits+1 WHERE id=?", (row[0],))
            c.close()
            return ("\n\nREFERENCE — a checked answer to the language question the learner just asked:\nQ: %s\nA: %s\n"
                    "Use this content for your one-sentence answer (rule 7), in your own voice, then ask your question." % (row[1], row[2]))
        c.close()
    except Exception:
        pass
    return ""


# ── 3) 판별 · 4) 검수 ───────────────────────────────────────────────────────
JUDGE_PROMPT = """You review one exchange from a language-practice chat and decide whether it can be reused as a general Q&A entry.

INPUT
- target_language: {target}
- level: {level}
- learner_message: {learner}
- partner_reply: {reply}

An exchange is GENERAL only if ALL of these are true:
1. The learner asked a language question: what a word or phrase means, how to say something, the difference between two expressions, a grammar point, or when an expression is used.
2. The correct answer would be the same for any learner, without knowing the earlier conversation.
3. Neither the question nor the answer contains personal information: names, workplaces, schools, places the learner lives or visits, dates, health, family, or anything from the learner's own life.

If any condition fails, or you are unsure, it is NOT general.

When it is general, rewrite it:
- canonical_question: the question in neutral wording, in {target}, with no chat context and no personal details.
- canonical_answer: the answer in at most 2 short sentences, in {target}, at CEFR {level}, with no persona voice and no follow-up question.

Reply with JSON only, no other text:
{{"general": true or false, "pii": true or false, "canonical_question": "...", "canonical_answer": "...", "reason": "one short phrase"}}
When general is false, leave canonical_question and canonical_answer as empty strings."""

REVIEW_PROMPT = """You are the final checker for reusable Q&A entries in a {target} learning app. Approve an entry only when you are sure it is correct.

ENTRY
- target_language: {target}
- level: {level}
- question: {question}
- answer: {answer}

Approve only if ALL of these are true:
1. The question is a language question about {target} (meaning, how to say something, difference between expressions, grammar, usage) and makes sense with no chat context.
2. The answer is factually correct about {target} and would be the same for any learner.
3. Question and answer are written in natural, grammatical {target} (quoted words from another language are fine). The answer is at most 2 short sentences and a CEFR {level} learner can read it.
4. There is no personal information, no persona voice, and no follow-up question.

If any condition fails, or you are not sure the answer is correct, do not approve.

Reply with JSON only, no other text:
{{"approve": true or false, "reason": "one short phrase"}}"""


def ask_json(model, prompt, timeout, keep_alive=-1):
    body = {"model": model, "stream": False, "format": "json", "keep_alive": keep_alive,
            "options": {"temperature": 0, "num_predict": 300, "num_ctx": int(os.environ.get("LLM_CTX", "8192"))},
            "messages": [{"role": "user", "content": prompt}]}
    if model.startswith("gemma4"):
        body["think"] = False
    req = urllib.request.Request(UPSTREAM + "/api/chat", json.dumps(body).encode(), {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(json.load(r)["message"]["content"])


def loaded(model):
    try:
        with urllib.request.urlopen(UPSTREAM + "/api/ps", timeout=5) as r:
            return any(m.get("name") == model for m in json.load(r).get("models", []))
    except Exception:
        return False


def judge(limit=500):
    c = db()
    rows = c.execute("SELECT id,lang,target,level,learner,reply,pii_terms FROM queue WHERE status='pending' ORDER BY id LIMIT ?", (limit,)).fetchall()
    kept = 0
    for qid, lang, target, level, learner, reply, terms in rows:
        try:
            v = ask_json(JUDGE_MODEL, JUDGE_PROMPT.format(target=target, level=level, learner=learner, reply=reply), 120)
        except Exception as e:
            print("judge", qid, "failed:", type(e).__name__)
            continue  # pending 으로 남겨 다음 새벽에 다시
        q, a = str(v.get("canonical_question") or "").strip()[:300], str(v.get("canonical_answer") or "").strip()[:400]
        verdict = "not_general"
        if v.get("general") is True and v.get("pii") is not True and q and a:
            if has_pii(json.loads(terms or "[]"), learner, reply, q, a):
                verdict = "pii_code"  # 모델은 통과시켰지만 기억 메모의 단어가 들어 있다
            else:
                vec = embed([q], timeout=20)[0]
                best, dup = 0.0, None
                for eid, b in c.execute("SELECT id,emb FROM entries WHERE lang=? AND level=? AND status!='rejected'", (lang, level)):
                    s = cos(vec, _vec(b))
                    if s > best:
                        best, dup = s, eid
                with c:
                    if dup and best >= T_DEDUPE:
                        c.execute("UPDATE entries SET seen=seen+1 WHERE id=?", (dup,)); verdict = "duplicate"
                    else:
                        c.execute("INSERT INTO entries(lang,target,level,question,answer,emb,reason,judge_model,judge_prompt,created) VALUES(?,?,?,?,?,?,?,?,?,?)",
                                  (lang, target, level, q, a, vec.tobytes(), str(v.get("reason") or "")[:120], JUDGE_MODEL, JUDGE_V, time.time()))
                        verdict = "candidate"; kept += 1
        elif v.get("pii") is True:
            verdict = "pii_model"
        with c:  # 판별이 끝난 원문은 지운다 — 통계용 숫자만 남긴다
            c.execute("UPDATE queue SET status='judged', verdict=?, learner=NULL, reply=NULL, pii_terms=NULL WHERE id=?", (verdict, qid))
    print("judge: %d건 판별, 후보 %d건" % (len(rows), kept))
    c.close()


def review(limit=500):
    if not REVIEW_MODEL:
        print("review: 검수 모델 미지정 — 건너뜀(후보는 candidate 로 남는다)"); return
    c = db()
    rows = c.execute("SELECT id,target,level,question,answer FROM entries WHERE status='candidate' ORDER BY id LIMIT ?", (limit,)).fetchall()
    if not rows:
        print("review: 후보 없음"); return
    keep = -1 if loaded(REVIEW_MODEL) else 0  # 우리가 올린 70B 는 끝나면 내린다(번역 모델이 밀려나지 않게)
    ok = 0
    for i, (eid, target, level, q, a) in enumerate(rows):
        try:
            v = ask_json(REVIEW_MODEL, REVIEW_PROMPT.format(target=target, level=level, question=q, answer=a),
                         900 if i == 0 else 180, keep_alive=keep if i == len(rows) - 1 else -1)
        except Exception as e:
            print("review", eid, "failed:", type(e).__name__)
            continue
        st = "approved" if v.get("approve") is True else "rejected"
        ok += st == "approved"
        with c:
            c.execute("UPDATE entries SET status=?, review_reason=?, review_model=?, review_prompt=?, reviewed=? WHERE id=?",
                      (st, str(v.get("reason") or "")[:120], REVIEW_MODEL, REVIEW_V, time.time(), eid))
    print("review: %d건 검수, 통과 %d건" % (len(rows), ok))
    c.close()


def stats():
    c = db()
    print("언어  레벨  턴수  언어질문  비율   (규칙/임베딩)")
    for lang, level, total, r, e in c.execute(
            "SELECT lang,level,SUM(n),SUM(CASE WHEN route='langq_rule' THEN n ELSE 0 END),SUM(CASE WHEN route='langq_embed' THEN n ELSE 0 END) "
            "FROM turns GROUP BY lang,level ORDER BY 3 DESC"):
        print("%-5s %-4s %5d %7d  %5.1f%%  (%d/%d)" % (lang, level, total, r + e, 100.0 * (r + e) / total, r, e))
    n, rep = c.execute("SELECT COUNT(*), SUM(repeat_sim>=?) FROM queue", (T_REPEAT,)).fetchone()
    print("언어 질문 %d건 중 다시 온 질문 %d건 (유사도 %.2f 이상)" % (n, rep or 0, T_REPEAT))
    print("판별:", dict(c.execute("SELECT COALESCE(verdict,'pending'),COUNT(*) FROM queue GROUP BY 1").fetchall()))
    print("항목:", dict(c.execute("SELECT status,COUNT(*) FROM entries GROUP BY 1").fetchall()), "| 서빙", "켜짐" if SERVE else "꺼짐")
    c.close()


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "stats"
    if cmd == "judge":
        judge()
    elif cmd == "review":
        review()
    elif cmd == "nightly":
        judge(); review(); stats()
    elif cmd == "route":
        t = sys.argv[2]
        r = route((t,))
        print(r if r[0] != "chat" else route((), embed([t])[0]))
    else:
        stats()
