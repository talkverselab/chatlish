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
ANGLES = ['slightly bad angle', "arm's length", 'a bit too close', 'slightly off-center']
RAW = os.path.expanduser('~/chatlish-data/avatars/raw')
CITY = json.load(open(os.path.join(HERE, 'city_en.json'), encoding='utf-8'))
bots = json.load(open(os.path.join(HERE, '../../assets/data/personas.json'), encoding='utf-8'))
w = csv.writer(sys.stdout); w.writerow(['id', 'prompt'])
for b in bots:
    if os.path.exists(f"{RAW}/{b['id']}.jpg"): continue
    who, p = ('woman', 'her') if b['gender'] == 'F' else ('man', 'his')
    h = int(hashlib.md5(b['id'].encode()).hexdigest(), 16)
    age, pl = b.get('age'), ns['PLACES'][h % len(ns['PLACES'])]
    age = max(19, b.get('age', 27) - 5 + (h >> 16) % 11)
    city = CITY.get(b.get('city'), b.get('city'))
    if b.get('kind') == 'coach':
        age = 22 + (h >> 16) % 29
        if (h >> 24) % 4 == 0: pl = ns['COACH_PLACES'][h % len(ns['COACH_PLACES'])]
    w.writerow([b['id'], f"Front camera selfie of {'an' if False else 'a'} {(MOOD.get(b.get('mbti', '')) + ' ') if MOOD.get(b.get('mbti', '')) else ''}{age} year old {who} from {(city + ', ') if city else ''}{(b.get('countryEn') or 'the United States')if city else (b.get('countryEn') or 'the United States')} {pl.format(p=p)}, {ANGLES[(h >> 8) % len(ANGLES)]}."])
