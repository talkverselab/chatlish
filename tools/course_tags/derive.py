"""태그에서 계산으로 붙이는 칸 + 집계표 (모델 호출 없음). build.py(·business.py) 뒤에 돌린다.
- cl  : 비슷한 단원 묶음. 같은 코치·수준에서 문형 이름(pat)의 낱말이 거의 같은 단원끼리 같은 번호.
- seq : 같은 코치·수준 안의 권장 순서(1부터). 문제 평균 난이도가 낮은 것 먼저, 같으면 원래 순서. 묶음의 두 번째 단원부터는 뒤로.
- free: 1 = 무료 구간(수준 A1·A2 이고 묶음의 첫 단원). 규칙은 임시값(사용자 결정 전).
- server/course_tags/_catalog.json : 코치·언어별 수(수준·영역·약점·주제·유형·채점 방식·질문 언어·품질).
실행: python3 tools/course_tags/derive.py
"""
import json, glob, os, re, collections, pathlib
ROOT = pathlib.Path(__file__).resolve().parents[2]
COURSE, OUT = ROOT / 'server/course', ROOT / 'server/course_tags'
STOP = {'of', 'the', 'a', 'an', 'and', 'with', 'in', 'to', 'for', 'vs', 'or', 'on', 'at'}


def sig(pat):
    return frozenset(w for w in re.findall(r'[^\s,/()+]+', pat.lower()) if w not in STOP)


def lang_of(c):
    c = c.replace('coach-', '')
    return c[:-5] if c.endswith('-book') else ('ja' if c.startswith('ja-') else 'zh' if c.startswith('zh-') else 'vi' if c.startswith('vi-') else 'en')


cat = {}
for f in sorted(glob.glob(str(OUT / '*.jsonl'))):
    name = os.path.basename(f)[:-6]
    tags = [json.loads(l) for l in open(f)]
    lv = {}
    for l in open(COURSE / f'{name}.jsonl'):
        if l.strip():
            u = json.loads(l)
            import hashlib
            lv[hashlib.sha1((u['pt'] + '|' + (u['items'][0]['q'] if u['items'] else '')).encode()).hexdigest()[:12]] = u['lv']
    groups = collections.defaultdict(list)                 # (수준) → [(index, tag)]
    for i, t in enumerate(tags):
        t['lv'] = lv.get(t['k'], '')
        groups[t['lv']].append((i, t))
    ncl = 0
    for g in groups.values():
        reps = []                                          # (sig, cl)
        for i, t in g:
            s = sig(t.get('pat', ''))
            hit = next((c for r, c in reps if s and r and len(s & r) / len(s | r) >= 0.8), None)
            if hit is None:
                ncl += 1; hit = ncl; reps.append((s, hit)); t['first'] = 1
            else:
                t['first'] = 0
            t['cl'] = hit
        order = sorted(g, key=lambda x: (1 - x[1]['first'], sum(y['d'] for y in x[1]['it']) / max(1, len(x[1]['it'])), x[0]))
        for n, (i, t) in enumerate(order, 1):
            t['seq'] = n
            t['free'] = 1 if (t['lv'] in ('A1', 'A2') and t['first']) else 0
    c = collections.defaultdict(collections.Counter)
    for t in tags:
        t.pop('first', None)
        c['lv'][t['lv']] += 1; c['sk'][t['sk']] += 1; c['reg'][t['reg']] += 1; c['free'][t['free']] += 1; c['sens'][t.get('sens', 0)] += 1
        for k in ('wk', 'tp', 'fn', 'bd'):
            for v in t.get(k, []):
                c[k][v] += 1
        if t.get('ex'):
            c['ex'][t['ex']] += 1
        for it in t['it']:
            for k in ('qt', 'gm', 'al', 'ql', 'qf'):
                c[k][it[k]] += 1
            c['d'][it['d']] += 1; c['vo'][it['vo']] += 1; c['opt'][it['opt']] += 1
    with open(f, 'w') as w:
        for t in tags:
            w.write(json.dumps(t, ensure_ascii=False) + '\n')
    cat[name] = {'lang': lang_of(name), 'units': len(tags), 'items': sum(len(t['it']) for t in tags), 'clusters': ncl,
                 **{k: dict(v.most_common()) for k, v in c.items()}}
json.dump(cat, open(OUT / '_catalog.json', 'w'), ensure_ascii=False, indent=1)
tot = collections.Counter()
for v in cat.values():
    if not list(cat).__contains__('x'):
        pass
print('코치', len(cat), '단원', sum(v['units'] for v in cat.values()), '문제', sum(v['items'] for v in cat.values()))
