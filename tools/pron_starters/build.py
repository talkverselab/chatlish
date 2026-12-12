"""발음 연습 화면의 연습 문장(2026-12-12): 언어마다 A1·A2·B1·B2 각 10문장을 Haiku 5.5 가 새로 쓴다.
결과 assets/data/pron_starters.json = {언어 코드: {수준: [문장…]}}, 캐시 tools/pron_starters/cache.json(있는 언어는 건너뜀).
실행: <anthropic 설치된 python> tools/pron_starters/build.py   (키 = Doppler ANTHROPIC_API_KEY). 원어민 검수 없음."""
import anthropic, json, os, re, subprocess, concurrent.futures as cf
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
CACHE = os.path.join(ROOT, 'tools/pron_starters/cache.json')
OUT = os.path.join(ROOT, 'assets/data/pron_starters.json')
key = os.environ.get('ANTHROPIC_API_KEY') or subprocess.run(['doppler', 'secrets', 'get', 'ANTHROPIC_API_KEY', '-p', 'keys', '-c', 'prd', '--plain', '--no-check-version'], capture_output=True, text=True).stdout.strip()
client = anthropic.Anthropic(api_key=key)
langs = re.findall(r"Language\('([^']+)', '([^']+)', '([^']+)'\)", open(os.path.join(ROOT, 'lib/models/models.dart')).read())
cache = json.load(open(CACHE)) if os.path.exists(CACHE) else {}
SCHEMA = {'type': 'object', 'additionalProperties': False, 'required': ['A1', 'A2', 'B1', 'B2'],
          'properties': {k: {'type': 'array', 'items': {'type': 'string'}} for k in ('A1', 'A2', 'B1', 'B2')}}

def one(code, name, native):
    p = (f"Write pronunciation-practice sentences in {name} ({native}; app language code '{code}' — use that regional variety and its normal script). "
         "For each CEFR level A1, A2, B1, B2 write exactly 10 natural, everyday spoken sentences a learner would actually say in conversation "
         "(greetings, daily life, plans, opinions, small talk). One sentence each, 4-14 words (for languages without spaces: 6-28 characters), "
         "no names of real people, no numbers written as digits, no quotes, no translations, no romanization. Vary the sentence patterns.")
    r = client.messages.create(model='claude-haiku-5-5', max_tokens=12000, messages=[{'role': 'user', 'content': p}],
                               output_config={'effort': 'low', 'format': {'type': 'json_schema', 'schema': SCHEMA}})
    d = json.loads(next(b.text for b in r.content if b.type == 'text'))
    return code, {k: [s.strip() for s in d[k] if s.strip()][:10] for k in ('A1', 'A2', 'B1', 'B2')}

todo = [l for l in langs if l[0] not in cache]
with cf.ThreadPoolExecutor(6) as ex:
    for f in cf.as_completed([ex.submit(one, *l) for l in todo]):
        try:
            code, d = f.result(); cache[code] = d; print(code, [len(v) for v in d.values()], flush=True)
        except Exception as e:
            print('fail', repr(e)[:200], flush=True)
        json.dump(cache, open(CACHE, 'w'), ensure_ascii=False, indent=0)
json.dump({l[0]: cache[l[0]] for l in langs if l[0] in cache}, open(OUT, 'w'), ensure_ascii=False, separators=(',', ':'))
print(len(cache), 'of', len(langs), os.path.getsize(OUT))
