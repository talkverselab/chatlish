"""단원 수준(lv)을 Fable 이 판단한 수준(lvx)으로 바꾼다 (2026-12-24 사용자 "응 fable 로 돌려").
course_tags/<코치>.jsonl 의 lvx → server/course/<코치>.jsonl 의 lv. 바뀐 단원의 원래 수준은 course_tags/_lv_orig.json 에 남긴다.
course_build.py 가 단원 파일을 다시 쓴 뒤에도 불러서 같은 판단을 다시 입힌다. 여러 번 돌려도 같다."""
import glob, hashlib, json, os, pathlib
ROOT = pathlib.Path(__file__).resolve().parents[2]
COURSE, TAGS = ROOT / 'server/course', ROOT / 'server/course_tags'
OK = ('A1', 'A2', 'B1', 'B2', 'C1')
ORD = {v: i for i, v in enumerate(OK)}


def ukey(u):
    return hashlib.sha1((u['pt'] + '|' + (u['items'][0]['q'] if u['items'] else '')).encode()).hexdigest()[:12]


def main():
    op = TAGS / '_lv_orig.json'
    orig = json.load(open(op)) if op.exists() else {}
    tot = 0
    for f in sorted(glob.glob(str(TAGS / 'coach-*.jsonl'))):
        name = os.path.basename(f)[:-6]
        lvx = {t['k']: t['lvx'] for t in (json.loads(l) for l in open(f)) if t.get('lvx') in OK}
        cp = COURSE / f'{name}.jsonl'
        units = [json.loads(l) for l in open(cp, encoding='utf-8') if l.strip()]
        n = 0
        for u in units:
            k = ukey(u)
            if k in lvx and u.get('lv') != lvx[k]:
                orig.setdefault(name, {}).setdefault(k, u.get('lv'))
                u['lv'] = lvx[k]; n += 1
        if n:
            units.sort(key=lambda u: ORD.get(u['lv'], 1))      # 파이썬 정렬은 안정적 — 같은 수준 안의 순서는 그대로
            with open(cp, 'w', encoding='utf-8') as o:
                for u in units:
                    o.write(json.dumps(u, ensure_ascii=False) + '\n')
            tot += n
    json.dump(orig, open(op, 'w'), ensure_ascii=False, indent=0, sort_keys=True)
    print('수준 바꾼 단원', tot, '· 원래 수준 기록', sum(len(v) for v in orig.values()))


if __name__ == '__main__':
    main()
