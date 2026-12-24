"""태그를 하위 작업(에이전트)으로 다시 붙이기 위한 준비 (2026-12-24 사용자 "하이쿠 쓰지마" · "태그는 opus 5.6 난이도배정은 fable").
언어마다 폴더 하나: ~/chatlish-data/course_tags_work/<언어>/in_NNN.txt (단원 30개씩) + BRIEF_tags.md / BRIEF_diff.md.
에이전트는 out_NNN.jsonl(태그, Opus) · d_NNN.jsonl(난이도, Fable)을 쓴다. 합치기 = agent_merge.py.
"""
import json, glob, os, pathlib, collections
from build import COURSE, TAX, EXAM, ukey, lang_of, keys

WORK = pathlib.Path.home() / 'chatlish-data/course_tags_work'
N = 30
by = collections.defaultdict(list)
for f in sorted(glob.glob(str(COURSE / 'coach-*.jsonl'))):
    coach = os.path.basename(f)[:-6]
    for l in open(f):
        if l.strip():
            by[lang_of(coach)].append((coach, json.loads(l)))

TAGS = f'''# Tagging brief (read fully before starting)

You tag language-course units so they can be searched and reused. Work through every `in_NNN.txt` file in this folder, in order.
For each input file write `out_NNN.jsonl` in the same folder (same number): one JSON object per line, one line per unit, same order.
Read each unit yourself and judge it. Do NOT write a script, regex or keyword rule to produce tags, and do not call any API or model. Do not copy tags from any existing file.
If `out_NNN.jsonl` already exists and has as many lines as the input has units, skip it. Do not stop until every input file has its output. Touch no files outside this folder.

Input format: each unit starts with `### <key> | <coach> | level <lv> | <pattern/point>`, then `idea:` and exercises `ex1: prompt => answer`.

Output line: {{"k":"<key>","sk":"..","wk":["..",".."],"tp":[],"fn":[],"reg":"..","pat":"..","sens":0,"it":[["qt","gm","al","ql","qf",0], ...]}}
(`it` has exactly one array per exercise, in order: qt, gm, al, ql, qf, opt.) Use only the keys listed below.

sk — skill area, exactly one:
{keys("sk")}

wk — the learner weakness this unit repairs, 1 or 2 keys (most specific first):
{keys("wk")}

tp — topic or situation, 0 to 2 keys. Leave EMPTY unless the unit is clearly about that topic (most grammar units are general: empty):
{keys("tp")}

fn — what the learner can DO with it in conversation, 0 to 2 keys:
{keys("fn")}

reg — register the unit practises, exactly one:
{keys("reg")}

pat — short English name of the exact pattern or word set, 2 to 6 words, lower case, canonical (e.g. "past negative of noun sentences", "dative prepositions", "food vocabulary"). Use the same name for the same pattern across units.
sens — 1 if the unit involves alcohol, dating/romance, religion, politics, violence or anything unsuitable for children, else 0.
ex — ONLY for coach coach-ja-jlpt (one of N5 N4 N3 N2 N1) and coach-zh-hsk (one of HSK1..HSK6): add "ex":"<level>" judged from the grammar/vocabulary. Omit for other coaches.

Per exercise:
qt — type:
{keys("qt")}
gm — grading:
{keys("gm")}
al — length of the expected answer:
{keys("al")}
ql — language of the prompt:
{keys("ql")}
qf — quality:
{keys("qf")}
opt — 1 if the answer options are listed inside the prompt, else 0.

When finished, reply with: number of files done, number of units, and any units you found broken or doubtful (keys only). Keep the reply short.
'''

DIFF = '''# Difficulty brief (read fully before starting)

You assign difficulty to language-course units. Work through every `in_NNN.txt` file in this folder, in order.
For each input file write `d_NNN.jsonl` (same number): one JSON object per line, one line per unit, same order.
Read each unit yourself and judge it. Do NOT write a script or rule to produce the values, and do not call any API or model. Do not look at other output files.
If `d_NNN.jsonl` already exists with as many lines as the input has units, skip it. Do not stop until every input file has its output. Touch no files outside this folder.

Input format: each unit starts with `### <key> | <coach> | level <lv> | <pattern/point>`, then `idea:` and exercises `ex1: prompt => answer`.

Output line: {"k":"<key>","lvx":"A1|A2|B1|B2|C1","d":[1,2,3]}
lvx — the CEFR level YOU judge this unit to be for a learner of the target language (grammar/vocabulary load of the point and of the answers), independent of the level printed in the header. Use C1 only when clearly beyond B2.
d — one number per exercise, in order: difficulty of that exercise relative to the unit's level. 1 = easy (recognition, one word, options given), 2 = medium, 3 = hard (free production, several steps, long or tricky answer). Use the whole range honestly; do not default to 2.

When finished, reply with: files done, units, and how many units you judged at a different level than the header. Keep the reply short.
'''

for lang, rows in sorted(by.items()):
    d = WORK / lang; d.mkdir(parents=True, exist_ok=True)
    (d / 'BRIEF_tags.md').write_text(TAGS.replace('language-course units', f'language-course units (target language: {lang})', 1))
    (d / 'BRIEF_diff.md').write_text(DIFF.replace('language-course units', f'language-course units (target language: {lang})', 1))
    for c in range(0, len(rows), N):
        s = ''
        for coach, u in rows[c:c + N]:
            s += f'### {ukey(u)} | {coach} | level {u["lv"]} | {u["pt"]}\nidea: {u.get("tip", "")[:300]}\n'
            for j, it in enumerate(u['items']):
                s += f'ex{j + 1}: {it["q"][:320]}  => {it["a"][:160]}\n'
            s += '\n'
        (d / f'in_{c // N + 1:03d}.txt').write_text(s)
    print(lang, len(rows), 'units', (len(rows) + N - 1) // N, 'files')
