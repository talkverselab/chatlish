#!/usr/bin/env python3
"""AI 친구·코치 얼굴 사진을 Grok(브라우저)으로 받는다 — 2026-11-28 사용자 "AI 챗봇 이미지를 그록에게 받아줘 · 실제 인간처럼 · 미남미녀 귀여운애들로".
  python3 tools/avatars/gen_faces.py coach            # 코치 41명
  python3 tools/avatars/gen_faces.py en ja zh          # 그 언어의 친구들
결과: ~/chatlish-data/avatars/raw/<봇 id>.jpg (있는 것은 건너뜀 — 이어 돌릴 수 있다).
한 번에 4장씩 받는다(사용자 "4명정도를 한번에 요청해"): 같은 나라·성별의 봇을 나이순으로 4명씩 묶어 한 요청에 서로 다른 사람 4명을 받고 한 장씩 나눠 준다. 4장에 약 1분.
전제: 이 세션 전용 크롬(--remote-debugging-port=9244 --user-data-dir=~/chrome-grok-chatlish)에 Grok 로그인. 끝나면 크롬을 끈다.
모두 지어낸 사람이다. 실제 인물 이름을 프롬프트에 넣지 않는다. 앱에서는 항상 "AI" 표시와 함께 보인다."""
import os, sys, time, base64, json
os.environ['GROK_CDP_PORT'] = '9244'
sys.path.insert(0, os.path.expanduser('~/Hanja/tools'))
import grok_cdp as G

# 2026-11-30 사용자 "사진을 더 인간처럼 만들자 예쁘고 밝게 말고 평범하게" — 예전의 "미남미녀·인플루언서" 지시를 뒤집었다.
BASE = ('An ordinary, unposed snapshot of a fictional everyday person, the kind of photo a friend takes on a mid-range phone and never edits. '
        'Plain average looks: an ordinary face you would pass on the street, not a model, not an influencer, not glamorous. '
        'Real unretouched skin with pores, small blemishes, uneven tone and slight under-eye shadows; ordinary slightly messy hair; little or no makeup; plain everyday clothes. '
        'Relaxed neutral expression or only a faint, slightly awkward smile, eyes roughly toward the camera. '
        'Flat ordinary indoor or overcast light, muted natural colors, no golden-hour glow, no studio or ring light, no bokeh showcase, no beauty filter, no smoothing. '
        'Slightly off-center amateur framing, head and shoulders. '
        'Background: a mundane, cluttered real place shot at phone depth of field, so the background stays mostly IN FOCUS with ordinary detail visible - '
        'a plain apartment wall with a shelf or a door, a kitchen, a hallway, an office desk, a bus stop, a parked-car street, a supermarket aisle, a stairwell. '
        'NOT a blurred backdrop: no creamy background blur, no city skyline, no waterfront, no beach, no landmark, no tree-lined avenue, no charming cafe terrace, no postcard or travel-photo scenery. '
        'The person is simply standing or sitting where they happen to be, not posed in front of a view. '
        'Square 1:1. No text, no watermark, no logo, no frame. '
        'Each image must show a clearly different person (different face, age look, hairstyle, outfit and background). Person: ')
OUT = os.path.expanduser('~/chatlish-data/avatars/raw')
HERE = os.path.dirname(os.path.abspath(__file__))
bots = json.load(open(os.path.join(HERE, '../../assets/data/personas.json'), encoding='utf-8'))
want = set(sys.argv[1:])
IMG = "[...document.querySelectorAll('img')].filter(i=>i.naturalWidth>=1000&&(i.currentSrc||i.src).includes('/generated/')&&i.offsetParent)"


def group_desc(g):
    b = g[0]
    who = 'woman' if b['gender'] == 'F' else 'man'
    lo, hi = min(x['age'] for x in g), max(x['age'] for x in g)
    age = f"{lo}" if lo == hi else f"between {lo} and {hi}"
    place = b.get('countryEn') or 'the United States'
    if b.get('kind') == 'coach':
        return f"a {who} from {place}, {age} years old, a language teacher, plain work clothes, in an ordinary classroom, small office or living room with everyday clutter in focus behind; each of the four in a different room."
    return f"a {who} from {place}, {age} years old, photographed indoors or on a dull ordinary side street in {place}; each of the four in a different mundane place."


CL = "['pointerdown','pointerup'].forEach(t=>b.dispatchEvent(new PointerEvent(t,{bubbles:true})));b.click()"


def set_count4(c):
    """이미지 개수를 ×4 로(설정이 남아 있으면 그대로)."""
    c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(x=>(x.getAttribute('aria-label')||'')=='Image options');if(b){%s}})()" % CL); time.sleep(1.5)
    cur = c.ev("(()=>{const m=[...document.querySelectorAll('[role=menuitem]')].find(x=>/^Counts/.test((x.innerText||'').trim()));return m?m.innerText:''})()")
    if '×4' not in str(cur):
        c.ev("(()=>{const b=[...document.querySelectorAll('[role=menuitem]')].find(x=>/^Counts/.test((x.innerText||'').trim()));if(b){%s;b.focus()}})()" % CL); time.sleep(1)
        for t in ('keyDown', 'keyUp'):
            c.call('Input.dispatchKeyEvent', type=t, key='ArrowRight', code='ArrowRight', windowsVirtualKeyCode=39)
        time.sleep(1.2)
        c.ev("(()=>{const b=[...document.querySelectorAll('[role=menuitemradio],[role=menuitem],[role=option]')].find(x=>(x.innerText||'').trim()=='×4');if(b){%s}})()" % CL); time.sleep(1)
    # 메뉴 닫기: Escape 가 안 먹을 때가 있어(메뉴가 열린 채면 Enter 가 메뉴로 가서 요청이 안 나간다) 빈 곳을 실제로 누른다.
    for _ in range(4):
        if c.ev("document.querySelectorAll('[role=menuitem]').length") in (0, '0'):
            break
        for t in ('keyDown', 'keyUp'):
            c.call('Input.dispatchKeyEvent', type=t, key='Escape', code='Escape', windowsVirtualKeyCode=27)
        time.sleep(0.6)
        if c.ev("document.querySelectorAll('[role=menuitem]').length") in (0, '0'):
            break
        for t in ('mousePressed', 'mouseReleased'):
            c.call('Input.dispatchMouseEvent', type=t, x=700, y=140, button='left', clickCount=1)
        time.sleep(0.8)


def main_tab():
    """Grok 본 탭에 붙는다. 방금 닫은 그림 탭이 목록에 잠깐 남아 있어 주소가 grok.com/ 으로 시작하는 탭만 고르고, 실패하면 다시 시도한다."""
    for _ in range(6):
        for t in G.tabs():
            if t['url'].startswith('https://grok.com/'):
                try:
                    return G.CDP(t)
                except Exception:
                    pass
        time.sleep(3)
    raise SystemExit('Grok 탭 없음')


def grab(c, url, path):
    """생성된 그림을 새 탭에 띄워 화면 캡처로 저장한다(주소로 직접 받으면 403)."""
    tid = c.call('Target.createTarget', url=url).get('targetId')
    try:
        time.sleep(3)
        t = [x for x in G.tabs() if x['id'] == tid]
        if not t:
            return False
        d = G.CDP(t[0])
        for _ in range(10):
            if d.ev("(()=>{const i=document.querySelector('img');return i&&i.naturalWidth>0?1:0})()") == 1:
                break
            time.sleep(1)
        r = d.ev("(()=>{const i=document.querySelector('img');if(!i)return '';const b=i.getBoundingClientRect();return JSON.stringify([b.x,b.y,b.width,b.height])})()")
        if not r:
            return False
        x, y, w, h = json.loads(r)
        s = d.call('Page.captureScreenshot', format='jpeg', quality=90, clip={'x': x, 'y': y, 'width': w, 'height': h, 'scale': max(1, 768 / w)})
        open(path, 'wb').write(base64.b64decode(s['data']))
        return True
    finally:
        c.call('Target.closeTarget', targetId=tid)


sel = [b for b in bots if (('coach' in want and b.get('kind') == 'coach') or (b.get('kind') != 'coach' and b['lang'] in want))
       and not os.path.exists(f"{OUT}/{b['id']}.jpg")]
# 같은 종류·나라·성별끼리 나이순으로 4명씩
keyf = lambda b: (b.get('kind') == 'coach', b.get('countryEn') or '', b['gender'])
sel.sort(key=lambda b: (keyf(b), b['age']))
groups = []
for b in sel:
    if groups and keyf(groups[-1][0]) == keyf(b) and len(groups[-1]) < 4:
        groups[-1].append(b)
    else:
        groups.append([b])
groups = groups[:int(os.environ.get('MAX_GROUPS', '9999'))]   # 시험할 때: MAX_GROUPS=1
print('받을 것', len(sel), '장 ·', len(groups), '묶음', flush=True)
URLS = "JSON.stringify([...new Set([...document.querySelectorAll('img')].filter(i=>i.naturalWidth>=700&&(i.currentSrc||i.src).includes('/generated/')).map(i=>i.currentSrc||i.src))])"
fails = 0
for g in groups:
    c = main_tab()
    c.call('Page.bringToFront')
    c.call('Page.navigate', url='https://grok.com/imagine'); time.sleep(11)
    mode = c.ev("(()=>{const e=document.querySelector('[aria-label=\"Grok에게 메시지 보내기\"]');return e?e.innerText.slice(0,40):'-'})()")
    if 'Image' not in str(mode):
        print('이미지 모드가 아님:', mode, flush=True); fails += 1
        if fails >= 3: break
        continue
    set_count4(c)
    c.ev("(()=>{const e=%s;e.focus();return 1})()" % G.FIND)
    c.call('Input.insertText', text=BASE + group_desc(g)); time.sleep(1)
    for t in ('keyDown', 'keyUp'):
        c.call('Input.dispatchKeyEvent', type=t, key='Enter', code='Enter', windowsVirtualKeyCode=13, nativeVirtualKeyCode=13)
    time.sleep(3)
    if c.ev("location.pathname") == '/':      # Enter 가 안 먹었으면 제출 단추
        c.ev("(()=>{const b=document.querySelector('button[type=submit]')||[...document.querySelectorAll('button')].find(x=>/제출|Submit/.test(x.getAttribute('aria-label')||''));if(b)b.click()})()")
    t0 = time.time(); urls = []
    while time.time() - t0 < 170:      # 3분 한도
        time.sleep(6)
        try:
            urls = json.loads(c.ev(URLS))
        except Exception:
            urls = []
        if len(urls) >= min(4, len(g)) and time.time() - t0 > 20:
            time.sleep(3); urls = json.loads(c.ev(URLS)); break
    if not urls and 'out of image generations' in str(c.ev("document.body.innerText")):
        print('Grok 이미지 한도 소진 — 초기화 뒤 다시 돌릴 것', flush=True); raise SystemExit(0)
    if not urls:
        print([b['id'] for b in g], '실패(시간 초과 또는 거절)', str(c.ev("document.body.innerText.slice(-160)"))[-100:].replace('\n', ' '), flush=True); fails += 1
        if fails >= 4: break
        time.sleep(60)
        continue
    done = []
    for b, u in zip(g, urls):
        if grab(c, u, f"{OUT}/{b['id']}.jpg"):
            done.append(b['id'])
    fails = 0
    print(' '.join(done), '|', len(urls), '장', int(time.time() - t0), 's', flush=True)
print('끝', flush=True)
