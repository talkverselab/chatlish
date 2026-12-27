#!/usr/bin/env python3
"""AI 친구·코치가 지도에서 놓일 자리(설정 도시의 좌표)를 만든다 → assets/data/bot_places.json  { 봇 id: [위도, 경도] }

좌표 출처 = GeoNames cities15000 (CC BY 4.0, https://download.geonames.org/export/dump/cities15000.zip).
  python3 tools/bot_places/build.py <cities15000.txt>
도시를 못 찾은 봇(코치는 도시가 없다)은 그 나라에서 가장 큰 도시에 둔다. 같은 도시의 봇은 서로 겹치지 않게 조금씩 흩는다(도시 안 약 3km).
personas.json 이 바뀌면 다시 돌린다."""
import json, math, sys, unicodedata, hashlib, os
HERE = os.path.dirname(os.path.abspath(__file__)); APP = os.path.join(HERE, '..', '..')

def norm(s):
    s = unicodedata.normalize('NFKD', s or '').casefold()
    return ''.join(ch for ch in s if ch.isalnum() and not unicodedata.combining(ch))

# 페르소나의 country 는 봇 묶음 이름이라 나라 코드가 아닌 것이 있다 → 영어 나라 이름으로 찾는다.
NAME_CC = {}
by_name, by_cc = {}, {}
for line in open(sys.argv[1], encoding='utf-8'):
    f = line.rstrip('\n').split('\t')
    name, ascii_, alts, lat, lng, cc, pop = f[1], f[2], f[3], float(f[4]), float(f[5]), f[8], int(f[14] or 0)
    row = (pop, lat, lng, cc)
    for n in {name, ascii_, *alts.split(',')}:
        k = norm(n)
        if k: by_name.setdefault(k, []).append(row)
    if cc not in by_cc or by_cc[cc][0] < pop: by_cc[cc] = row

CC_BY_EN = {'the United States': 'US', 'the United Kingdom': 'GB', 'South Korea': 'KR', 'Korea': 'KR', 'the Philippines': 'PH', 'the Netherlands': 'NL',
            'the Czech Republic': 'CZ', 'Czechia': 'CZ', 'Türkiye': 'TR', 'Turkey': 'TR', 'Russia': 'RU', 'Vietnam': 'VN', 'Iran': 'IR', 'Taiwan': 'TW',
            'the UAE': 'AE', 'the United Arab Emirates': 'AE', 'Tanzania': 'TZ', 'Laos': 'LA', 'Myanmar': 'MM', 'Catalonia': 'ES', 'Spain (Catalonia)': 'ES', 'Hong Kong': 'HK'}
try:
    import pycountry  # 있으면 쓴다
except Exception:
    pycountry = None
def cc_of(b):
    en = (b.get('countryEn') or '').strip()
    if en in CC_BY_EN: return CC_BY_EN[en]
    if pycountry:
        try: return pycountry.countries.lookup(en.replace('the ', '')).alpha_2
        except Exception: pass
    fl = (b.get('flag') or '').upper()
    if len(fl) == 2 and fl in by_cc and fl != 'EN': return fl
    c = (b.get('country') or '').upper()
    return c if c in by_cc else ''

bots = json.load(open(os.path.join(APP, 'assets/data/personas.json'), encoding='utf-8'))
out, miss, nocc = {}, [], set()
for b in bots:
    cc = cc_of(b)
    if not cc: nocc.add((b.get('country'), b.get('countryEn')))
    city = b.get('city') or ''
    # "서울 강남"·"東京の下北沢"·"the Gold Coast" 처럼 동네가 붙은 이름은 앞·뒤 조각으로도 찾는다.
    import re
    tries = [city, re.sub(r'^the ', '', city)] + [t for t in re.split(r'[\s,の的·/]+', city) if len(t) > 1]
    cands = []
    for t in tries:
        cands = by_name.get(norm(t), [])
        if [r for r in cands if r[3] == cc] or (cands and not cc): break
    same = [r for r in cands if r[3] == cc]
    r = max(same) if same else (max(cands) if cands and not cc else None)
    if r is None:
        if cands and cc: miss.append((b['id'], b.get('city'), cc, 'other country only'))
        elif b.get('city'): miss.append((b['id'], b.get('city'), cc, 'not found'))
        r = by_cc.get(cc)
        if r is None: continue
    h = hashlib.sha1(b['id'].encode()).digest()
    ang, dist = h[0] / 255 * 2 * math.pi, 0.006 + h[1] / 255 * 0.022   # 도 단위, 약 0.7~3km
    lat = r[1] + math.sin(ang) * dist
    lng = r[2] + math.cos(ang) * dist / max(0.2, math.cos(math.radians(r[1])))
    out[b['id']] = [round(lat, 4), round(lng, 4)]
json.dump(out, open(os.path.join(APP, 'assets/data/bot_places.json'), 'w'), separators=(',', ':'))
print('bots', len(bots), 'placed', len(out), 'city not matched', len(miss), 'no country', sorted(nocc, key=str))
for m in miss[:40]: print('  ', m)
