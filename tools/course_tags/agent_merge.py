"""에이전트가 쓴 태그(out_NNN.jsonl, Opus)와 난이도(d_NNN.jsonl, Fable)를 검사해 cache.json 으로 합친다.
실행: python3 agent_merge.py [--apply]   (--apply 없으면 빠진 것·잘못된 것만 센다)
그 뒤: build.py --write-only → derive.py
"""
import json, glob, os, sys, pathlib, collections
from build import COURSE, TAX, EXAM, CACHE, ukey, lang_of, clean

WORK = pathlib.Path.home() / 'chatlish-data/course_tags_work'
units = {}
for f in sorted(glob.glob(str(COURSE / 'coach-*.jsonl'))):
    coach = os.path.basename(f)[:-6]
    for l in open(f):
        if l.strip():
            u = json.loads(l); units[ukey(u)] = (coach, u)

def rows(pat):
    for f in sorted(glob.glob(str(WORK / '*' / pat))):
        for l in open(f):
            l = l.strip()
            if l:
                try:
                    yield f, json.loads(l)
                except Exception:
                    bad[os.path.basename(os.path.dirname(f))] += 1

bad = collections.Counter(); cache = {}; diff = {}
for f, r in rows('out_*.jsonl'):
    k = r.get('k')
    if k not in units:
        bad[f.split('/')[-2]] += 1; continue
    coach, u = units[k]
    r['it'] = [dict(zip(('qt', 'gm', 'al', 'ql', 'qf', 'opt'), x)) if isinstance(x, list) else x for x in r.get('it', [])]
    c = clean(coach, u, r)
    if c:
        c['by'] = 'opus'; cache[k] = c
    else:
        bad[f.split('/')[-2]] += 1
for f, r in rows('d_*.jsonl'):
    k = r.get('k'); d = r.get('d')
    if k in units and isinstance(d, list) and len(d) == len(units[k][1]['items']) and all(x in (1, 2, 3) for x in d):
        diff[k] = (d, r.get('lvx') if r.get('lvx') in ('A1', 'A2', 'B1', 'B2', 'C1') else '')
    else:
        bad[f.split('/')[-2] + ':d'] += 1
miss = collections.Counter(lang_of(units[k][0]) for k in units if k not in cache)
missd = collections.Counter(lang_of(units[k][0]) for k in units if k not in diff)
print('단원', len(units), '태그', len(cache), '난이도', len(diff))
print('태그 빠짐', dict(miss)); print('난이도 빠짐', dict(missd)); print('버린 줄', dict(bad))
if '--apply' in sys.argv:
    for k, c in cache.items():
        if k in diff:
            for x, v in zip(c['it'], diff[k][0]):
                x['d'] = v
            c['lvx'] = diff[k][1]; c['dby'] = 'fable'
    json.dump(cache, open(CACHE, 'w'), ensure_ascii=False)
    print('cache.json 다시 씀', len(cache))
