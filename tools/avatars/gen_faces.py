#!/usr/bin/env python3
"""AI 친구·코치 얼굴 사진을 Grok(브라우저)으로 받는다 — 2026-11-28 사용자 "AI 챗봇 이미지를 그록에게 받아줘 · 실제 인간처럼 · 미남미녀 귀여운애들로".
  python3 tools/avatars/gen_faces.py coach            # 코치 41명
  python3 tools/avatars/gen_faces.py en ja zh          # 그 언어의 친구들
결과: ~/chatlish-data/avatars/raw/<봇 id>.jpg (있는 것은 건너뜀 — 이어 돌릴 수 있다).
한 번에 4장씩 받는다(사용자 "4명정도를 한번에 요청해"): 같은 나라·성별의 봇을 나이순으로 4명씩 묶어 한 요청에 서로 다른 사람 4명을 받고 한 장씩 나눠 준다. 4장에 약 1분.
전제: 이 세션 전용 크롬(--remote-debugging-port=9244 --user-data-dir=~/chrome-grok-chatlish)에 Grok 로그인. 끝나면 크롬을 끈다.
모두 지어낸 사람이다. 실제 인물 이름을 프롬프트에 넣지 않는다. 앱에서는 항상 "AI" 표시와 함께 보인다."""
import os, sys, time, base64, json, hashlib
os.environ['GROK_CDP_PORT'] = '9244'
sys.path.insert(0, os.path.expanduser('~/Hanja/tools'))
import grok_cdp as G

# 2026-12-01 사용자 "D(셀카)가 제일 자연스럽네 · 최대한 간단하게 용모에 대해서 이야기안해야 자연스러운것 같아":
# 지시문은 한 줄 — 누가(나이·나라) 어디서 찍은 셀카인지만. 생김새·피부·표정·조명 품질·금지어는 쓰지 않는다(예전의 긴 지시문·"미남미녀" 지시 모두 폐기, 다시 넣지 말 것).
PLACES = ['in {p} bedroom, ceiling light on', 'in the kitchen in the evening', 'on the couch at home, lamp on', 'in a parked car, daytime',
          'at {p} desk at work', 'on a bus, window seat', 'in an apartment stairwell', 'on a small balcony, overcast day',
          'in a supermarket aisle', 'in a university library', 'on a residential street, cloudy day', 'in an elevator',
          'at a laundromat', 'in the living room, TV on', 'in a hallway at home', 'at a bus stop in the morning',
          'in a small office break room', 'in a dorm room', 'at a kitchen table, breakfast time', 'in a train carriage']
COACH_PLACES = ['in an empty classroom', 'in a staff room', 'at a home office desk', 'in a classroom after class', 'in a small tutoring room', 'at {p} desk at home, bookshelf behind']
ANGLES = ['slightly bad angle', "arm's length", 'phone held a bit low', 'a bit too close', 'slightly off-center']
OUT = os.path.expanduser('~/chatlish-data/avatars/raw')
HERE = os.path.dirname(os.path.abspath(__file__))
bots = json.load(open(os.path.join(HERE, '../../assets/data/personas.json'), encoding='utf-8'))
want = set(sys.argv[1:])
IMG = "[...document.querySelectorAll('img')].filter(i=>i.naturalWidth>=1000&&(i.currentSrc||i.src).includes('/generated/')&&i.offsetParent)"


def group_desc(g):
    b = g[0]
    who, p = ('woman', 'her') if b['gender'] == 'F' else ('man', 'his')
    age = sorted(x['age'] for x in g)[len(g) // 2]
    place = b.get('countryEn') or 'the United States'
    h = int(hashlib.md5(b['id'].encode()).hexdigest(), 16)
    if b.get('kind') == 'coach':
        age = 22 + (h >> 16) % 29      # 사용자 2026-12-01 "선생님 나이는 다양하게" — 사진 나이만 22~50 으로 흩는다(앱에 코치 나이는 안 보임)
        # 사용자 "무조건 선생님으로 프롬프터를 넣지마 다양하게" — "teacher" 라는 말은 쓰지 않고, 넷 중 하나만 교실·교무실, 나머지는 친구와 같은 생활 장소
        pl = COACH_PLACES[h % len(COACH_PLACES)] if (h >> 24) % 4 == 0 or os.environ.get('COACH_DESK') else PLACES[h % len(PLACES)]
        return f"Front camera selfie of a {age} year old {who} from {place} {pl.format(p=p)}, {ANGLES[(h >> 8) % len(ANGLES)]}."
    return f"Front camera selfie of a {age} year old {who} from {place} {PLACES[h % len(PLACES)].format(p=p)}, {ANGLES[(h >> 8) % len(ANGLES)]}."


CL = "['pointerdown','pointerup'].forEach(t=>b.dispatchEvent(new PointerEvent(t,{bubbles:true})));b.click()"


def set_count4(c, N='×4'):
    """이미지 개수를 ×4 로(설정이 남아 있으면 그대로)."""
    c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(x=>(x.getAttribute('aria-label')||'')=='Image options');if(b){%s}})()" % CL); time.sleep(1.5)
    cur = c.ev("(()=>{const m=[...document.querySelectorAll('[role=menuitem]')].find(x=>/^Counts/.test((x.innerText||'').trim()));return m?m.innerText:''})()")
    if N not in str(cur):
        c.ev("(()=>{const b=[...document.querySelectorAll('[role=menuitem]')].find(x=>/^Counts/.test((x.innerText||'').trim()));if(b){%s;b.focus()}})()" % CL); time.sleep(1)
        for t in ('keyDown', 'keyUp'):
            c.call('Input.dispatchKeyEvent', type=t, key='ArrowRight', code='ArrowRight', windowsVirtualKeyCode=39)
        time.sleep(1.2)
        c.ev("(()=>{const b=[...document.querySelectorAll('[role=menuitemradio],[role=menuitem],[role=option]')].find(x=>(x.innerText||'').trim()=='%s');if(b){%s}})()" % (N, CL)); time.sleep(1)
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


DATA = "[...document.querySelectorAll('img')].filter(i=>i.naturalWidth>=600&&(i.currentSrc||i.src).startsWith('data:image/jpeg'))"


def imagine_v2(c, g):
    """새 Imagine 화면: 이미지 모드로 한 줄 지시문을 보내면 서로 다른 사람이 여러 장 나온다(data: 주소라 바로 저장). 세로 2:3 이라 위쪽 정사각형으로 자른다."""
    c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.offsetParent&&(x.innerText||'').trim()=='이미지');if(b&&b.getAttribute('aria-pressed')!='true'){%s}})()" % CL); time.sleep(1.5)
    if c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.offsetParent&&(x.innerText||'').trim()=='이미지');return b&&b.getAttribute('aria-pressed')=='true'?1:0})()") != 1:
        print('이미지 모드로 못 바꿈', flush=True); return False      # 동영상 모드로는 절대 보내지 않는다
    c.ev("(()=>{const b=[...document.querySelectorAll('button')].find(x=>x.offsetParent&&(x.innerText||'').trim().startsWith('품질'));if(b&&b.getAttribute('aria-pressed')!='true'){%s}})()" % CL); time.sleep(1.5)   # 속도 모델은 흑백·화보처럼 들쭉날쭉 → 품질 모델
    c.ev("(()=>{const e=document.querySelector('[aria-label=\"Grok에게 아무거나 물어보세요\"]');e.focus();return 1})()")
    c.call('Input.insertText', text=group_desc(g)); time.sleep(1)
    for t in ('keyDown', 'keyUp'):
        c.call('Input.dispatchKeyEvent', type=t, key='Enter', code='Enter', windowsVirtualKeyCode=13, nativeVirtualKeyCode=13)
    t0 = time.time(); n = 0; prev = None
    while time.time() - t0 < 170:      # 3분 한도
        time.sleep(6)
        try:
            sig = json.loads(c.ev("JSON.stringify(" + DATA + ".slice(0,%d).map(i=>i.src.length))" % len(g)))
        except Exception:
            sig = []
        n = len(sig)
        # 품질 모델은 흐린 미리보기가 먼저 뜬다 — 필요한 장수가 모두 다 그려지고(충분히 크고) 두 번 연속 같을 때까지 기다린다
        if n >= len(g) and min(sig) > 80000 and sig == prev:
            break
        prev = sig
    if n < 1:
        body = str(c.ev("document.body.innerText"))
        if any(k in body for k in ('out of image generations', '한도', 'limit reached', 'Upgrade to')) and 'Front camera' not in body[-200:]:
            return 'quota'
        print([b['id'] for b in g], '실패', body[-120:].replace('\n', ' '), flush=True); return False
    done = []
    for k, b in enumerate(g[:n]):
        u = c.ev(DATA + "[%d].src" % k)
        if not u or ',' not in u:
            continue
        path = f"{OUT}/{b['id']}.jpg"
        open(path, 'wb').write(base64.b64decode(u.split(',', 1)[1]))
        os.system(f"w=$(sips -g pixelWidth '{path}' | awk '/pixelWidth/{{print $2}}'); h=$(sips -g pixelHeight '{path}' | awk '/pixelHeight/{{print $2}}'); [ \"$h\" -gt \"$w\" ] && sips -c $w $w --cropOffset $(( (h-w)/4 )) 0 '{path}' >/dev/null 2>&1")
        done.append(b['id'])
    print(' '.join(done), '|', n, '장', int(time.time() - t0), 's', flush=True)
    return bool(done)


sel = [b for b in bots if (('coach' in want and b.get('kind') == 'coach') or (b.get('kind') != 'coach' and b['lang'] in want))
       and not os.path.exists(f"{OUT}/{b['id']}.jpg")]
# 같은 종류·나라·성별끼리 나이순으로 4명씩
keyf = lambda b: (b.get('kind') == 'coach', b.get('countryEn') or '', b['gender'])
sel.sort(key=lambda b: (keyf(b), b['age']))
groups = []
for b in sel:
    if groups and keyf(groups[-1][0]) == keyf(b) and len(groups[-1]) < int(os.environ.get('GROUP_SIZE', '4')):   # 다시 받을 때 GROUP_SIZE=1 이면 한 명씩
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
    if c.ev("document.querySelector('[aria-label=\"Grok에게 아무거나 물어보세요\"]')?1:0") == 1:   # 2026-12-02 새 Imagine 화면(계정에 따라 이 화면이 나온다)
        r = imagine_v2(c, g)
        if r == 'quota':
            print('Grok 이미지 한도 소진 — 초기화 뒤 다시 돌릴 것', flush=True); raise SystemExit(0)
        if not r:
            fails += 1
            if fails >= 4: break
            time.sleep(60)
        else:
            fails = 0
        continue
    mode = c.ev("(()=>{const e=document.querySelector('[aria-label=\"Grok에게 메시지 보내기\"]');return e?e.innerText.slice(0,40):'-'})()")
    if 'Image' not in str(mode):
        print('이미지 모드가 아님:', mode, flush=True); fails += 1
        if fails >= 3: break
        continue
    set_count4(c, '×%d' % len(g))   # 묶음 크기만큼만 받는다(한도 아끼기)
    c.ev("(()=>{const e=%s;e.focus();return 1})()" % G.FIND)
    c.call('Input.insertText', text=group_desc(g)); time.sleep(1)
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
