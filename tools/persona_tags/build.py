"""AI 친구 관심사 태그 만들기 (2026-12-11, 사용자 "페르소나 별로 태그들도 넣어줘").

personas.json 의 취미·직업(영어 원문 약 4,800개)을 Haiku 5.5 가 아래 CATS 중 0~2개로 나누고,
봇마다 겹치지 않게 모아 assets/data/persona_tags.json ({봇 id: [태그 키…]}) 을 만든다.
태그 이름(21개 언어)은 앱 lib/data/persona_tags.dart 에 있다 — 키를 바꾸면 거기도 같이.
분류 결과는 cache.json 에 남겨 다시 돌릴 때 새 문구만 묻는다.

실행: <anthropic 설치된 python> tools/persona_tags/build.py   (키 = Doppler ANTHROPIC_API_KEY)
"""
import json, os, pathlib, subprocess, sys
import anthropic

ROOT = pathlib.Path(__file__).resolve().parents[2]
CACHE = pathlib.Path(__file__).with_name('cache.json')
CATS = {
    'sports': 'sports, ball games, gym, running, martial arts, cycling',
    'outdoor': 'hiking, camping, nature, gardening, fishing, beach, surfing',
    'travel': 'travel, backpacking, road trips, languages and cultures abroad',
    'food': 'cooking, baking, cafes, coffee, tea, street food, restaurants, wine, beer',
    'music': 'playing or listening to music, concerts, singing, K-pop, DJ',
    'movies': 'films, TV dramas, series, comedy, theater, musicals',
    'books': 'reading, writing, poetry, journaling, literature',
    'art': 'drawing, painting, crafts, design, architecture, pottery, DIY',
    'photo': 'photography, video making, vlogging, content creation',
    'games': 'video games, board games, puzzles, chess, esports',
    'anime': 'anime, manga, comics, cosplay',
    'tech': 'IT, software, coding, gadgets, AI, engineering',
    'science': 'science, research, astronomy, math, medicine as a field of study',
    'business': 'business, startups, finance, marketing, investing, economics',
    'education': 'teaching, studying, education jobs, tutoring',
    'health': 'yoga, meditation, wellness, healthcare jobs, nursing, fitness coaching',
    'fashion': 'fashion, beauty, makeup, shopping, thrifting',
    'animals': 'pets, dogs, cats, animals, veterinary',
    'dance': 'dancing of any kind',
    'history': 'history, museums, traditional culture, religion, philosophy',
    'social': 'volunteering, community, activism, hosting parties, socializing',
    'cars': 'cars, motorcycles, driving, mechanics',
}


def key():
    k = os.environ.get('ANTHROPIC_API_KEY')
    if k:
        return k
    return subprocess.run(['doppler', 'secrets', 'get', 'ANTHROPIC_API_KEY', '-p', 'keys', '-c', 'prd', '--plain',
                           '--no-check-version'], capture_output=True, text=True, check=True).stdout.strip()


def classify(client, items):
    cats = '\n'.join(f'- {k}: {v}' for k, v in CATS.items())
    prompt = (f'Categories:\n{cats}\n\nFor each numbered hobby or job below, pick 0 to 2 category keys that clearly fit '
              '(0 if none fits). Answer with only a JSON object mapping the number (as a string) to a list of keys.\n\n'
              + '\n'.join(f'{i}. {t}' for i, t in enumerate(items)))
    r = client.messages.create(model='claude-haiku-5-5', max_tokens=8000,
                               messages=[{'role': 'user', 'content': prompt}],
                               extra_body={'output_config': {'effort': 'low'}})
    txt = ''.join(b.text for b in r.content if b.type == 'text').strip()
    txt = txt[txt.find('{'):txt.rfind('}') + 1]
    got = json.loads(txt)
    return {items[int(i)]: [c for c in v if c in CATS][:2] for i, v in got.items() if int(i) < len(items)}


def main():
    personas = json.loads((ROOT / 'assets/data/personas.json').read_text())
    cache = json.loads(CACHE.read_text()) if CACHE.exists() else {}
    want = sorted({t for p in personas if p.get('kind') != 'coach' for t in [p.get('job', ''), *p.get('hobbies', [])] if t})
    todo = [t for t in want if t not in cache]
    client = anthropic.Anthropic(api_key=key())
    for i in range(0, len(todo), 120):
        part = todo[i:i + 120]
        for attempt in range(3):
            try:
                cache.update(classify(client, part))
                break
            except Exception as e:  # 형식이 깨지면 한 번 더
                print('retry', i, e, file=sys.stderr)
        for t in part:
            cache.setdefault(t, [])
        CACHE.write_text(json.dumps(cache, ensure_ascii=False, indent=0, sort_keys=True))
        print(f'{min(i + 120, len(todo))}/{len(todo)}', file=sys.stderr)
    out = {}
    for p in personas:
        if p.get('kind') == 'coach':
            continue
        tags = []
        for t in [*p.get('hobbies', []), p.get('job', '')]:
            for c in cache.get(t, []):
                if c not in tags:
                    tags.append(c)
        out[p['id']] = tags[:5]
    (ROOT / 'assets/data/persona_tags.json').write_text(json.dumps(out, ensure_ascii=False, separators=(',', ':')))
    n = sum(1 for v in out.values() if v)
    print(f'봇 {len(out)}명 중 태그 있는 봇 {n}, 문구 {len(want)} 중 분류 안 된 것 {sum(1 for t in want if not cache.get(t))}')


main()
