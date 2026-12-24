"""[2026-12-24 사용자 "하이쿠 쓰지마" · "태그는 opus 5.6 난이도배정은 fable"] 이 파일의 API 호출 경로(Haiku)는 더 쓰지 않는다.
태그 = agent_prep.py → Opus 하위 작업 → agent_merge.py --apply → build.py --write-only → derive.py (난이도·수준 lvx 는 Fable 하위 작업).

코치 단원에 태그 붙이기 (2026-12-24, 사용자 "우리 자산을 최대한 활용할 수 있게 태그들을 붙이고 … 자산화").

server/course/<코치>.jsonl 의 단원마다 모델이 server/course_tags/_taxonomy.json 의 키로
영역(sk)·약점(wk)·주제(tp)·말하기 기능(fn)·말투(reg)·문제 유형(qt, 문제마다)·시험 급수(ex, JLPT·HSK 코치만)를 고른다.
결과는 단원 파일을 건드리지 않고 옆 파일 server/course_tags/<코치>.jsonl 에 둔다(course_build.py 가 단원 파일을 다시 써도 남는다).
단원 열쇠 = sha1(학습 항목 + 첫 문제)[:12]. 분류 결과는 cache.json 에 남아 다시 돌리면 새 단원만 묻는다.
원어민·사람 검수 없음(모든 태그는 모델 판단).

실행: ~/chatlish-data/tagger_venv/bin/python tools/course_tags/build.py [코치 이름 …] [--limit N]
"""
import json, os, sys, glob, hashlib, pathlib, subprocess, threading, concurrent.futures as cf
import anthropic

ROOT = pathlib.Path(__file__).resolve().parents[2]
COURSE = ROOT / 'server/course'
OUT = ROOT / 'server/course_tags'
CACHE = pathlib.Path(__file__).with_name('cache.json')
TAX = json.load(open(OUT / '_taxonomy.json'))
VOICE = {'translate', 'transform', 'qa', 'produce', 'order', 'correct'}     # 말로 문장을 답하는 유형
EXAM = {'coach-ja-jlpt': ['N5', 'N4', 'N3', 'N2', 'N1'], 'coach-zh-hsk': ['HSK1', 'HSK2', 'HSK3', 'HSK4', 'HSK5', 'HSK6']}
BATCH = 12
lock = threading.Lock()


def ukey(u):
    return hashlib.sha1((u['pt'] + '|' + (u['items'][0]['q'] if u['items'] else '')).encode()).hexdigest()[:12]


def api_key():
    return os.environ.get('ANTHROPIC_API_KEY') or subprocess.run(
        ['doppler', 'secrets', 'get', 'ANTHROPIC_API_KEY', '-p', 'keys', '-c', 'prd', '--plain', '--no-check-version'],
        capture_output=True, text=True, check=True).stdout.strip()


def lang_of(coach):
    c = coach.replace('coach-', '')
    if c.endswith('-book'):
        return c[:-5]
    if c.startswith('ja-'):
        return 'ja'
    if c.startswith('zh-'):
        return 'zh'
    if c.startswith('vi-'):
        return 'vi'
    return 'en'


def keys(name):
    return '\n'.join(f'  {k}: {v}' for k, v in TAX[name].items())


def prompt(coach, units):
    ex = EXAM.get(coach)
    s = ('You are tagging language-course units so they can be searched and reused. '
         f'Target language of these units: {lang_of(coach)}.\n\nUNIT TAGS\n'
         f'sk — skill area, exactly one:\n{keys("sk")}\n\n'
         f'wk — the learner weakness this unit repairs, 1 or 2 keys (most specific first):\n{keys("wk")}\n\n'
         f'tp — topic or situation, 0 to 2 keys. Leave EMPTY unless the unit is clearly about that topic (most grammar units are general: empty):\n{keys("tp")}\n\n'
         f'fn — what the learner can DO with it in conversation, 0 to 2 keys:\n{keys("fn")}\n\n'
         f'reg — register the unit practises, exactly one:\n{keys("reg")}\n\n'
         'pat — a short English name of the exact pattern or word set, 2 to 6 words, lower case, canonical (e.g. "past negative of noun sentences", "dative prepositions", "food vocabulary").\n'
         'sens — 1 if the unit involves alcohol, dating/romance, religion, politics, violence or anything unsuitable for children, else 0.\n\n')
    if ex:
        s += f'ex — the exam level this unit belongs to, exactly one of {ex} (judge from the grammar/vocabulary difficulty).\n\n'
    s += ('EXERCISE TAGS — "it" is a list with one object per exercise, in order:\n'
          f'qt — type:\n{keys("qt")}\n'
          f'gm — grading:\n{keys("gm")}\n'
          f'al — length of the expected answer:\n{keys("al")}\n'
          f'ql — language of the prompt:\n{keys("ql")}\n'
          'd — difficulty inside this unit\'s level: 1 easy, 2 medium, 3 hard.\n'
          f'qf — quality:\n{keys("qf")}\n'
          'opt — 1 if the answer options are listed inside the prompt, else 0.\n\n'
          'Answer with only a JSON object mapping each unit number (string) to '
          '{"sk": "...", "wk": [...], "tp": [...], "fn": [...], "reg": "...", "pat": "...", "sens": 0, '
          + ('"ex": "...", ' if ex else '') +
          '"it": [{"qt": "...", "gm": "...", "al": "...", "ql": "...", "d": 1, "qf": "...", "opt": 0}, ...]}. '
          'Use only the keys listed above.\n\nUNITS\n')
    for i, u in enumerate(units):
        s += f'\n[{i}] level {u["lv"]} — {u["pt"]}\n  idea: {u.get("tip", "")[:240]}\n'
        for j, it in enumerate(u['items']):
            s += f'  ex{j + 1}: {it["q"][:260]}  => {it["a"][:120]}\n'
    return s


def clean(coach, u, t):
    def pick(name, v, lo, hi):
        v = [x for x in (v if isinstance(v, list) else [v]) if x in TAX[name]]
        return v[:hi] if len(v) >= lo else None
    sk = pick('sk', t.get('sk'), 1, 1); wk = pick('wk', t.get('wk', []), 1, 2); reg = pick('reg', t.get('reg', 'neutral'), 1, 1)
    its = t.get('it') or []
    if not sk or not wk or len(its) != len(u['items']) or not all(isinstance(x, dict) for x in its):
        return None
    def one(x, name, dflt):
        return x.get(name) if x.get(name) in TAX[name] else dflt
    it = [{'qt': one(x, 'qt', 'qa'), 'gm': one(x, 'gm', 'multi'), 'al': one(x, 'al', 'sentence'), 'ql': one(x, 'ql', 'mixed'),
           'd': x.get('d') if x.get('d') in (1, 2, 3) else 2, 'qf': one(x, 'qf', 'ok'), 'opt': 1 if x.get('opt') else 0} for x in its]
    r = {'sk': sk[0], 'wk': wk, 'tp': pick('tp', t.get('tp', []), 0, 2) or [], 'fn': pick('fn', t.get('fn', []), 0, 2) or [],
         'reg': (reg or ['neutral'])[0], 'pat': str(t.get('pat', ''))[:60].lower().strip(), 'sens': 1 if t.get('sens') else 0, 'it': it}
    if coach in EXAM:
        r['ex'] = t.get('ex') if t.get('ex') in EXAM[coach] else ''
    return r


def ask(client, coach, units, cache):
    for attempt in range(3):
        try:
            r = client.messages.create(model='claude-haiku-5-5', max_tokens=12000,
                                       messages=[{'role': 'user', 'content': prompt(coach, units)}],
                                       extra_body={'output_config': {'effort': 'low'}})
            txt = ''.join(b.text for b in r.content if b.type == 'text')
            got = json.loads(txt[txt.find('{'):txt.rfind('}') + 1])
            n = 0
            with lock:
                for i, t in got.items():
                    if i.isdigit() and int(i) < len(units):
                        c = clean(coach, units[int(i)], t)
                        if c:
                            cache[ukey(units[int(i)])] = c; n += 1
                USE[0] += r.usage.input_tokens; USE[1] += r.usage.output_tokens
            return n
        except Exception as e:                                      # noqa
            err = e
    print('  실패', coach, type(err).__name__, str(err)[:120], flush=True)
    return 0


USE = [0, 0]


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    limit = int(sys.argv[sys.argv.index('--limit') + 1]) if '--limit' in sys.argv else 0
    cache = json.load(open(CACHE)) if CACHE.exists() else {}
    files = sorted(glob.glob(str(COURSE / '*.jsonl')))
    courses = {}
    for f in files:
        name = os.path.basename(f)[:-6]
        if args and name not in args:
            continue
        courses[name] = [json.loads(l) for l in open(f) if l.strip()]
    client = None if '--write-only' in sys.argv else anthropic.Anthropic(api_key=api_key())
    for rnd in range(0 if '--write-only' in sys.argv else 2):                                             # 두 번째 바퀴 = 빠진 것만 다시
        jobs = []
        for name, units in courses.items():
            if name.startswith('level-'):
                continue                                             # 레벨 튜터는 다른 파일의 단원(같은 열쇠)과 사다리 단원
            todo = [u for u in units if ukey(u) not in cache]
            if limit:
                todo = todo[:limit]
            jobs += [(name, todo[i:i + BATCH]) for i in range(0, len(todo), BATCH)]
        if not jobs:
            break
        print(f'{rnd + 1}바퀴: 묶음 {len(jobs)}개', flush=True)
        with cf.ThreadPoolExecutor(8) as ex:
            done = 0
            for n in ex.map(lambda j: ask(client, j[0], j[1], cache), jobs):
                done += 1
                if done % 40 == 0:
                    with lock:
                        json.dump(cache, open(CACHE, 'w'), ensure_ascii=False)
                    print(f'  {done}/{len(jobs)}  토큰 {USE}', flush=True)
        json.dump(cache, open(CACHE, 'w'), ensure_ascii=False)
        if limit:
            break
    miss = 0
    for name, units in courses.items():
        with open(OUT / f'{name}.jsonl', 'w') as w:
            for u in units:
                k = ukey(u); t = cache.get(k)
                if not t and name.startswith('level-'):              # 표현 사다리 단원(같은 뜻을 수준에 맞게 바꿔 말하기)
                    t = {'sk': 'expression', 'wk': ['vocab_choice'], 'tp': [], 'fn': [], 'reg': 'neutral', 'pat': 'say it at another level', 'sens': 0, 'src': 'ladder',
                         'it': [{'qt': 'transform', 'gm': 'multi', 'al': 'sentence', 'ql': 'en', 'd': 2, 'qf': 'ok', 'opt': 0} for _ in u['items']]}
                if not t:
                    miss += 1; continue
                row = {'k': k, **{a: ([dict(x) for x in b] if a == 'it' else b) for a, b in t.items()}}
                for x in row['it']:
                    x['vo'] = 1 if x['qt'] in VOICE else 0
                w.write(json.dumps(row, ensure_ascii=False) + '\n')
    print(f'끝. 코치 {len(courses)} · 태그 없는 단원 {miss} · 토큰 입력 {USE[0]} 출력 {USE[1]}')


if __name__ == '__main__':
    main()
