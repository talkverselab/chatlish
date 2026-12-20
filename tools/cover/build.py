#!/usr/bin/env python3
"""표지 그림(인사말 세계지도)을 코드로 그린다 — 낱말은 cover.html 의 R·BIG 표에 있는 실제 인사말만.
python3 tools/cover/build.py  → assets/images/welcome_hero.jpg
땅 모양 = Natural Earth 110m(퍼블릭 도메인), 글꼴 = Source Serif 4·Noto Serif(OFL)."""
import base64, io, os, re, subprocess, sys, tempfile
from PIL import Image
D = os.path.dirname(os.path.abspath(__file__))
out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(D, '../../assets/images/welcome_hero.jpg')
with tempfile.TemporaryDirectory() as t:
    html = open(f'{D}/cover.html').read().replace('/*LAND*/null', open(f'{D}/land.json').read())
    open(f'{t}/c.html', 'w').write(html)
    r = subprocess.run(['/Applications/Google Chrome.app/Contents/MacOS/Google Chrome', '--headless=new', '--disable-gpu',
                        f'--user-data-dir={t}/p', '--virtual-time-budget=60000', '--timeout=150000', '--dump-dom', f'file://{t}/c.html'],
                       capture_output=True, text=True, timeout=240)
print(re.findall(r'(?:LOG|ERR) .*', r.stdout)[:2] or r.stderr[-500:])
m = re.search(r'PNG data:image/png;base64,([^ ]+) END', r.stdout)
im = Image.open(io.BytesIO(base64.b64decode(m[1]))).convert('RGB')
im = im.resize((1536, round(im.height * 1536 / im.width)), Image.LANCZOS)
im.save(out, quality=90, subsampling=0)
print(out, im.size, os.path.getsize(out))
