"""[2026-12-24 사용자 "하이쿠 쓰지마" · "태그는 opus 5.6 난이도배정은 fable"] 이 파일의 API 호출 경로(Haiku)는 더 쓰지 않는다.
태그 = agent_prep.py → Opus 하위 작업 → agent_merge.py --apply → build.py --write-only → derive.py (난이도·수준 lvx 는 Fable 하위 작업).

비즈니스 단원에만 세부 도메인(bd) 붙이기 (2026-12-24 사용자 "비지니스 부분은 세부도메인이 필요하긴해").
대상 = 비즈니스 코치 3개의 모든 단원 + 다른 코치에서 주제(tp)가 business·work 인 단원. build.py 를 먼저 돌린 뒤 실행.
결과는 cache_bd.json 과 server/course_tags/<코치>.jsonl 의 bd 칸.
실행: ~/chatlish-data/tagger_venv/bin/python tools/course_tags/business.py
"""
import json, glob, os, pathlib, concurrent.futures as cf
import anthropic
from build import COURSE, OUT, TAX, ukey, api_key, keys

CACHE = pathlib.Path(__file__).with_name('cache_bd.json')
BIZ = {'coach-business', 'coach-ja-business', 'coach-interview'}


def ask(client, units, cache):
    s = (f'Each numbered unit below is a business-language lesson. Give its business sub-domain: 1 or 2 keys from\n{keys("bd")}\n\n'
         'Answer with only a JSON object mapping the number (string) to a list of keys.\n')
    for i, u in enumerate(units):
        s += f'\n[{i}] {u["pt"]} — {u.get("tip", "")[:160]}\n   e.g. {u["items"][0]["q"][:200] if u["items"] else ""}\n'
    for _ in range(3):
        try:
            r = client.messages.create(model='claude-haiku-5-5', max_tokens=6000, messages=[{'role': 'user', 'content': s}],
                                       extra_body={'output_config': {'effort': 'low'}})
            txt = ''.join(b.text for b in r.content if b.type == 'text')
            for i, v in json.loads(txt[txt.find('{'):txt.rfind('}') + 1]).items():
                v = [x for x in (v if isinstance(v, list) else [v]) if x in TAX['bd']][:2]
                if v and i.isdigit() and int(i) < len(units):
                    cache[ukey(units[int(i)])] = v
            return
        except Exception as e:                                       # noqa
            err = e
    print('실패', str(err)[:100])


def main():
    cache = json.load(open(CACHE)) if CACHE.exists() else {}
    todo, files = [], {}
    for f in sorted(glob.glob(str(OUT / '*.jsonl'))):
        name = os.path.basename(f)[:-6]
        tags = [json.loads(l) for l in open(f)]
        units = {ukey(u): u for u in (json.loads(l) for l in open(COURSE / f'{name}.jsonl') if l.strip())}
        files[name] = tags
        for t in tags:
            if (name in BIZ or set(t.get('tp', [])) & {'business', 'work'}) and t['k'] in units and t['k'] not in cache:
                todo.append(units[t['k']])
    todo = list({ukey(u): u for u in todo}.values())
    print('물을 단원', len(todo), flush=True)
    client = anthropic.Anthropic(api_key=api_key())
    with cf.ThreadPoolExecutor(8) as ex:
        list(ex.map(lambda b: ask(client, b, cache), [todo[i:i + 25] for i in range(0, len(todo), 25)]))
    json.dump(cache, open(CACHE, 'w'), ensure_ascii=False)
    n = 0
    for name, tags in files.items():
        with open(OUT / f'{name}.jsonl', 'w') as w:
            for t in tags:
                if t['k'] in cache and (name in BIZ or set(t.get('tp', [])) & {'business', 'work'}):
                    t['bd'] = cache[t['k']]; n += 1
                w.write(json.dumps(t, ensure_ascii=False) + '\n')
    print('bd 붙은 단원', n)


if __name__ == '__main__':
    main()
