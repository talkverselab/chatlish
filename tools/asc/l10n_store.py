"""스토어 문구·스크린샷을 언어별로 넣기(2026-12-10). 버전이 고칠 수 있는 상태여야 한다(심사 중이면 먼저 제출을 거둔다).
  python3 l10n_store.py text      — tools/l10n/out/<언어>.json 의 store 를 새 로케일로(이름·부제·설명·키워드, 구독 이름·설명, 구독 그룹 이름)
  python3 l10n_store.py shots     — ~/chatlish-data/store_shots/v59/{iphone,ipad}/<언어>/ 를 로케일마다(있던 세트는 지우고 다시)
fa·fil 은 App Store 에 로케일이 없어 건너뛴다."""
import asc, json, os, sys, glob, hashlib, subprocess
APP='6840123062'; V=os.environ.get('ASC_V','6579d9f4-5d88-4554-a850-21672066f5ab'); GROUP='22677311'
SUBS={'6844383290':'sub_yearly_name','6844383334':'sub_monthly_name'}
LOC={'ar':'ar-SA','de':'de-DE','el':'el','es':'es-MX','fr':'fr-FR','hi':'hi','hu':'hu','id':'id','it':'it','pl':'pl','pt':'pt-BR','ru':'ru','th':'th','tr':'tr','vi':'vi','ms':'ms'}
OLD={'ko':'ko','en':'en-US','ja':'ja','zh':'zh-Hans','tw':'zh-Hant'}
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def ok(s,d,what):
    print(what,s,'' if s<300 else json.dumps(d,ensure_ascii=False)[:300],flush=True); return s<300
def text():
    s,d=asc.iris('GET',f'/apps/{APP}/appInfos'); ai=[x for x in d['data'] if x['attributes'].get('state')!='READY_FOR_DISTRIBUTION' or len(d['data'])==1][0]['id']
    s,d=asc.iris('GET',f'/appInfos/{ai}/appInfoLocalizations?limit=50'); il={x['attributes']['locale']:x['id'] for x in d['data']}
    en=json.load(open(ROOT+'/l10n/store_en.json'))['en']
    s,d=asc.iris('GET',f'/appStoreVersions/{V}/appStoreVersionLocalizations?limit=50'); vl={x['attributes']['locale']:x['id'] for x in d['data']}
    s,d=asc.iris('GET',f'/subscriptionGroups/{GROUP}/subscriptionGroupLocalizations?limit=50'); gl={x['attributes']['locale'] for x in d['data']}
    sl={}
    for sub in SUBS:
        s,d=asc.iris('GET',f'/subscriptions/{sub}/subscriptionLocalizations?limit=50'); sl[sub]={x['attributes']['locale'] for x in d['data']}
    for l,loc in LOC.items():
        st=json.load(open(f'{ROOT}/l10n/out/{l}.json'))['store']
        a={'name':st['name'],'subtitle':st['subtitle'],'privacyPolicyUrl':en['privacyPolicyUrl']}
        if loc in il: ok(*asc.iris('PATCH',f'/appInfoLocalizations/{il[loc]}',{'data':{'type':'appInfoLocalizations','id':il[loc],'attributes':a}}),f'{loc} info patch')
        else: ok(*asc.iris('POST','/appInfoLocalizations',{'data':{'type':'appInfoLocalizations','attributes':{**a,'locale':loc},'relationships':{'appInfo':{'data':{'type':'appInfos','id':ai}}}}}),f'{loc} info')
        a={'description':st['description'],'keywords':st['keywords'],'supportUrl':en['supportUrl'],'marketingUrl':en['marketingUrl']}
        if loc in vl: ok(*asc.iris('PATCH',f'/appStoreVersionLocalizations/{vl[loc]}',{'data':{'type':'appStoreVersionLocalizations','id':vl[loc],'attributes':a}}),f'{loc} version patch')
        else: ok(*asc.iris('POST','/appStoreVersionLocalizations',{'data':{'type':'appStoreVersionLocalizations','attributes':{**a,'locale':loc},'relationships':{'appStoreVersion':{'data':{'type':'appStoreVersions','id':V}}}}}),f'{loc} version')
        if loc not in gl: ok(*asc.iris('POST','/subscriptionGroupLocalizations',{'data':{'type':'subscriptionGroupLocalizations','attributes':{'name':'chatlish+','locale':loc},'relationships':{'subscriptionGroup':{'data':{'type':'subscriptionGroups','id':GROUP}}}}}),f'{loc} group')
        for sub,key in SUBS.items():
            if loc not in sl[sub]: ok(*asc.iris('POST','/subscriptionLocalizations',{'data':{'type':'subscriptionLocalizations','attributes':{'name':st[key],'description':st['sub_description'],'locale':loc},'relationships':{'subscription':{'data':{'type':'subscriptions','id':sub}}}}}),f'{loc} sub {key}')
ORDER=['06_ai_suggestion','04_friend_chat','05_friend_chat_translation','07_coach_lesson','02_learn','03_friend_profile','01_welcome']  # 추천 문장(사다리)이 맨 앞
SETS={'APP_IPHONE_67':'iphone','APP_IPAD_PRO_3GEN_129':'ipad'}
def put(ops,path):
    data=open(path,'rb').read()
    for op in ops:
        tmp=path+'.part'; open(tmp,'wb').write(data[op['offset']:op['offset']+op['length']])
        cmd=['curl','-s','-o','/dev/null','-w','%{http_code}','-X',op['method'],'--data-binary','@'+tmp]
        for h in op['requestHeaders']: cmd+=['-H',f"{h['name']}: {h['value']}"]
        code=subprocess.run(cmd+[op['url']],capture_output=True,text=True).stdout; os.remove(tmp)
        if code not in('200','201','204'): raise SystemExit(f'PUT {code} {path}')
def upload(sid,path):
    s,d=asc.iris('POST','/appScreenshots',{'data':{'type':'appScreenshots','attributes':{'fileName':os.path.basename(path),'fileSize':os.path.getsize(path)},'relationships':{'appScreenshotSet':{'data':{'type':'appScreenshotSets','id':sid}}}}})
    if s!=201: raise SystemExit(f'reserve {s} {d}')
    i=d['data']['id']; put(d['data']['attributes']['uploadOperations'],path)
    s,d=asc.iris('PATCH',f'/appScreenshots/{i}',{'data':{'type':'appScreenshots','id':i,'attributes':{'uploaded':True,'sourceFileChecksum':hashlib.md5(open(path,'rb').read()).hexdigest()}}})
    if s>=300: print('  commit',s,json.dumps(d)[:200])
def shots(only=None):
    base=os.path.expanduser('~/chatlish-data/store_shots/'+os.environ.get('SHOTS_DIR','v59'))
    s,d=asc.iris('GET',f'/appStoreVersions/{V}/appStoreVersionLocalizations?limit=50'); vl={x['attributes']['locale']:x['id'] for x in d['data']}
    for l,loc in {**OLD,**LOC}.items():
        if only and l not in only: continue
        if loc not in vl: print(loc,'no localization'); continue
        s,ss=asc.iris('GET',f'/appStoreVersionLocalizations/{vl[loc]}/appScreenshotSets?limit=50'); have={q['attributes']['screenshotDisplayType']:q['id'] for q in ss['data']}
        for typ,dev in SETS.items():
            files=[f'{base}/{dev}/{l}/{n}.png' for n in ORDER if os.path.exists(f'{base}/{dev}/{l}/{n}.png')]
            if len(files)<5: print(loc,dev,'only',len(files),'shots — skipped'); continue
            if typ in have: asc.iris('DELETE',f'/appScreenshotSets/{have[typ]}')
            s,d=asc.iris('POST','/appScreenshotSets',{'data':{'type':'appScreenshotSets','attributes':{'screenshotDisplayType':typ},'relationships':{'appStoreVersionLocalization':{'data':{'type':'appStoreVersionLocalizations','id':vl[loc]}}}}})
            if s!=201: print(loc,typ,'set',s,json.dumps(d)[:200]); continue
            for f in files: upload(d['data']['id'],f)
            print(loc,dev,len(files),'uploaded',flush=True)
if __name__=='__main__':
    {'text':text,'shots':lambda: shots(sys.argv[2:] or None)}[sys.argv[1]]()
