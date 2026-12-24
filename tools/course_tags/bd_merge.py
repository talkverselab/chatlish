"""비즈니스 세부 도메인(bd)을 태그 파일에 입힌다. cache_bd.json(Opus 하위 작업 결과, 열쇠 → bd 목록)에서 읽는다.
build.py --write-only 가 태그 파일을 다시 쓰면 bd 가 빠지므로 그 뒤, derive.py 앞에 돌린다."""
import glob, json, pathlib
HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parents[1] / 'server/course_tags'
bd = json.load(open(HERE / 'cache_bd.json'))
n = 0
for f in sorted(glob.glob(str(OUT / '*.jsonl'))):
    rows = [json.loads(l) for l in open(f)]
    with open(f, 'w') as w:
        for t in rows:
            t.pop('bd', None)
            if t['k'] in bd:
                t['bd'] = bd[t['k']]; n += 1
            w.write(json.dumps(t, ensure_ascii=False) + '\n')
print('bd 붙은 단원', n)
