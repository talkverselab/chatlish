#!/usr/bin/env python3
"""사진이 없는 봇의 지시문 목록(CSV)을 만든다 — 로컬 모델(FLUX.2 klein base 4B, PC 3090)로 그릴 때 쓴다(2026-12-03).
지시문은 gen_faces.py 와 같은 한 줄 셀카 문장이고, 봇마다 자기 나이를 쓴다.
'phone held a bit low' 각도는 뺐다(로컬 모델이 손에 든 폰을 그려 넣음).
쓰기: python3 tools/avatars/local_jobs.py > jobs_all.csv
"""
import csv, hashlib, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
src = open(os.path.join(HERE, 'gen_faces.py'), encoding='utf-8').read()
ns = {}
for name in ('PLACES', 'COACH_PLACES'):
    i = src.index(name + ' = ['); exec(src[i:src.index(']', i) + 1], ns)
ANGLES = ['slightly bad angle', "arm's length", 'a bit too close', 'slightly off-center']
RAW = os.path.expanduser('~/chatlish-data/avatars/raw')
bots = json.load(open(os.path.join(HERE, '../../assets/data/personas.json'), encoding='utf-8'))
w = csv.writer(sys.stdout); w.writerow(['id', 'prompt'])
for b in bots:
    if os.path.exists(f"{RAW}/{b['id']}.jpg"): continue
    who, p = ('woman', 'her') if b['gender'] == 'F' else ('man', 'his')
    h = int(hashlib.md5(b['id'].encode()).hexdigest(), 16)
    age, pl = b.get('age'), ns['PLACES'][h % len(ns['PLACES'])]
    if b.get('kind') == 'coach':
        age = 22 + (h >> 16) % 29
        if (h >> 24) % 4 == 0: pl = ns['COACH_PLACES'][h % len(ns['COACH_PLACES'])]
    w.writerow([b['id'], f"Front camera selfie of a {age} year old {who} from {b.get('countryEn') or 'the United States'} {pl.format(p=p)}, {ANGLES[(h >> 8) % len(ANGLES)]}."])
