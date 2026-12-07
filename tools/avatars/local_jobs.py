#!/usr/bin/env python3
"""사진이 없는 봇의 지시문 목록(CSV)을 만든다 — 로컬 모델(FLUX.2 klein base 4B, PC 3090)로 그릴 때 쓴다(2026-12-03).
지시문은 gen_faces.py 와 같은 한 줄 셀카 문장이고, 봇마다 자기 나이를 쓴다.
'phone held a bit low' 각도는 뺐다(로컬 모델이 손에 든 폰을 그려 넣음).
같은 나라 사람끼리 얼굴이 닮게 나와서(사용자 2026-12-03 "프롬프터의 나이를 다 바꿔버리고 그 지역을 넣어봐")
사진 나이는 앱에 보이는 나이에서 위아래 5살 안에서 흩고(최소 19), 봇의 도시(영어 표기 city_en.json)를 나라 앞에 넣고,
성격 한 낱말을 붙인다.
쓰기: python3 tools/avatars/local_jobs.py > jobs_all.csv
"""
import csv, hashlib, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, 'gen_faces.py'), encoding='utf-8').read()
ns = {}
for name in ('PLACES', 'COACH_PLACES'):
    i = src.index(name + ' = ['); exec(src[i:src.index(']', i) + 1], ns)
# 성격 한 낱말(MBTI 에서) — 사용자 2026-12-03 "나이와 지역 성격 이렇게 3개만 넣어도 다양할것 같은데"
MOOD = {'INTJ': 'serious', 'INTP': 'thoughtful', 'ENTJ': 'confident', 'ENTP': 'witty', 'INFJ': 'gentle', 'INFP': 'dreamy', 'ENFJ': 'warm', 'ENFP': 'bubbly',
        'ISTJ': 'reserved', 'ISFJ': 'kind', 'ESTJ': 'no-nonsense', 'ESFJ': 'friendly', 'ISTP': 'laid-back', 'ISFP': 'shy', 'ESTP': 'bold', 'ESFP': 'playful'}
# 겉모습 직접 적기 — 사용자 2026-12-03 "겉모습을 직접 적기 - 이방법밖에 없네"(나이·도시·성격만으로는 같은 나라 얼굴이 그대로 닮았다).
# 예쁘다/잘생겼다 같은 평가는 넣지 않고, 봇 id 로 고른 중립적인 특징만 붙인다. 머리쓰개는 적지 않는다(모델이 나라에 맞춰 알아서 그림).
FACE = ['a round face', 'a long narrow face', 'a square jaw', 'a soft chubby face', 'a thin angular face', 'a wide face with full cheeks', 'an oval face', 'a heart-shaped face']
BUILD = ['slim', 'average build', 'stocky', 'heavyset', 'lanky', 'broad-shouldered', 'petite' , 'average build']
HAIR_M = ['buzz cut', 'short messy hair', 'curly hair', 'wavy medium-length hair', 'receding hairline', 'side-parted hair', 'shaved head', 'thick hair pushed back', 'short hair with a fringe', 'long hair tied back']
HAIR_F = ['long straight hair', 'shoulder-length wavy hair', 'short bob', 'curly hair', 'hair in a ponytail', 'hair in a messy bun', 'pixie cut', 'long hair with bangs', 'braided hair', 'chin-length hair tucked behind the ears']
BEARD = ['clean-shaven', 'clean-shaven', 'light stubble', 'a full beard', 'a moustache', 'a goatee', 'clean-shaven', 'a patchy beard']
EXTRA = ['', '', '', 'glasses', 'round glasses', '', 'freckles', '', 'a small mole on the cheek', 'thick eyebrows', '', 'glasses', 'dimples', '', 'a gap between the front teeth', '']
# 옷(2026-12-04 시험에서 거의 다 검은 티셔츠로 나와 넣음). 봇 id 해시의 다른 자리로 고른다.
CLOTHES = ['a grey hoodie', 'a white t-shirt', 'a striped shirt', 'a denim jacket', 'a knit sweater', 'a plaid shirt', 'a green t-shirt',
           'a beige cardigan', 'a polo shirt', 'a plain red sweatshirt', 'a button-up shirt', 'a navy jacket', 'a patterned blouse', 'a plain navy sweatshirt',
           'a yellow t-shirt', 'a light blue shirt']
# 2026-12-07 검토: 'a sports jersey'·'a red sweatshirt' 가 깨진 글자·가짜 상표가 찍힌 옷으로 나와(41장) 무늬 없는 옷으로 바꿈.
# 나라 이름만으로는 모델이 그 나라 사람을 못 그리는 곳(2026-12-04 1차 1,053장 검토: 케냐·탄자니아·남아공 96장이 거의 다 라틴계·지중해계로 나옴)
# — 그 나라 사람으로 적는다. 다른 나라는 지금처럼 나라 이름만.
PEOPLE = {'Kenya': 'Black Kenyan', 'Tanzania': 'Black Tanzanian', 'South Africa': 'Black South African'}
# 케냐·탄자니아·남아공 남자는 곧은·물결 머리를 적으면 남아시아계로 그려졌다(2026-12-04 다시 그린 96장 중 9장) — 곱슬 머리 목록을 쓴다.
HAIR_M_AFR = ['buzz cut', 'short afro', 'shaved head', 'short twists', 'fade haircut', 'short dreadlocks', 'close-cropped hair', 'high-top fade', 'short curly afro', 'receding hairline']
def looks(b, h):
    g = h >> 40
    hm = HAIR_M_AFR if b.get('countryEn') in PEOPLE else HAIR_M
    parts = [FACE[g % 8], (HAIR_F if b['gender'] == 'F' else hm)[(g >> 3) % 10]]
    if b['gender'] != 'F': parts.append(BEARD[(g >> 8) % 8])
    if EXTRA[(g >> 12) % 16]: parts.append(EXTRA[(g >> 12) % 16])
    cl = CLOTHES[(g >> 20) % 16]
    if b['gender'] != 'F' and cl == 'a patterned blouse': cl = 'a patterned shirt'
    parts.append('wearing ' + cl)
    bd = BUILD[(g >> 17) % 8]
    return ('short' if bd == 'petite' and b['gender'] != 'F' else bd), ', '.join(parts)
ANGLES = ['slightly bad angle', "arm's length", 'a bit too close', 'slightly off-center']
RAW = os.path.expanduser('~/chatlish-data/avatars/raw')
CITY = json.load(open(os.path.join(HERE, 'city_en.json'), encoding='utf-8'))
bots = json.load(open(os.path.join(HERE, '../../assets/data/personas.json'), encoding='utf-8'))
SALT = os.environ.get('SEED_SALT', '')   # 다시 그릴 때 다른 얼굴이 나오게 시드를 바꾼다(실행 스크립트가 id+salt 로 시드를 만든다)
ONLY = set(open(os.environ['ONLY']).read().split()) if os.environ.get('ONLY') else None   # 다시 그릴 봇 id 목록 파일
w = csv.writer(sys.stdout); w.writerow(['id', 'prompt'])
for b in bots:
    if ONLY is not None:
        if b['id'] not in ONLY: continue
    elif os.path.exists(f"{RAW}/{b['id']}.jpg"): continue
    who, p = ('woman', 'her') if b['gender'] == 'F' else ('man', 'his')
    h = int(hashlib.md5(b['id'].encode()).hexdigest(), 16)
    age, pl = b.get('age'), ns['PLACES'][h % len(ns['PLACES'])]
    age = max(19, b.get('age', 27) - 5 + (h >> 16) % 11)
    city = CITY.get(b.get('city'), b.get('city'))
    if b.get('kind') == 'coach':
        age = 22 + (h >> 16) % 29
        if (h >> 24) % 4 == 0: pl = ns['COACH_PLACES'][h % len(ns['COACH_PLACES'])]
    build, lk = looks(b, h)
    mood = MOOD.get(b.get('mbti', ''), '')
    nat = PEOPLE.get(b.get('countryEn'), '')
    w.writerow([b['id'], f"Front camera selfie of a {(mood + ' ') if mood else ''}{build} {age} year old {(nat + ' ') if nat else ''}{who} with {lk}, from {(city + ', ') if city else ''}{(b.get('countryEn') or 'the United States')if city else (b.get('countryEn') or 'the United States')} {pl.format(p=p)}, {ANGLES[(h >> 8) % len(ANGLES)]}."])
