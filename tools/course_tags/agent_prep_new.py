"""새로 생긴 단원만 태그 작업 폴더에 더한다 (기존 in_/out_ 파일은 건드리지 않음). 실행: python3 agent_prep_new.py
언어 폴더에 in_9NN.txt(단원 30개씩)를 쓴다. 새 언어는 지시문을 다른 언어 폴더에서 가져와 언어 이름만 바꾼다. 그 뒤는 agent_prep.py 머리말과 같다."""
import json, glob, os, pathlib, collections
from build import COURSE, ukey, lang_of
WORK = pathlib.Path.home() / 'chatlish-data/course_tags_work'
N = 30
by = collections.defaultdict(list)
for f in sorted(glob.glob(str(COURSE / 'coach-*.jsonl'))):
    coach = os.path.basename(f)[:-6]
    for l in open(f):
        if l.strip():
            by[lang_of(coach)].append((coach, json.loads(l)))
for lang, rows in sorted(by.items()):
    d = WORK / lang; d.mkdir(parents=True, exist_ok=True)
    have = set()
    for f in glob.glob(str(d / 'in_*.txt')):
        have |= {l.split(' | ')[0][4:] for l in open(f) if l.startswith('### ')}
    new = [(c, u) for c, u in rows if ukey(u) not in have]
    if not new:
        continue
    for b in ('BRIEF_tags.md', 'BRIEF_diff.md'):
        if not (d / b).exists():
            (d / b).write_text((WORK / 'nl' / b).read_text().replace('(target language: nl)', f'(target language: {lang})'))
    start = max([int(os.path.basename(f)[3:6]) for f in glob.glob(str(d / 'in_9*.txt'))] + [900]) + 1
    for c in range(0, len(new), N):
        s = ''
        for coach, u in new[c:c + N]:
            s += f'### {ukey(u)} | {coach} | level {u["lv"]} | {u["pt"]}\nidea: {u.get("tip", "")[:300]}\n'
            for j, it in enumerate(u['items']):
                s += f'ex{j + 1}: {it["q"][:320]}  => {it["a"][:160]}\n'
            s += '\n'
        (d / f'in_{start + c // N:03d}.txt').write_text(s)
    print(lang, len(new), 'new units', (len(new) + N - 1) // N, 'files from', start)
