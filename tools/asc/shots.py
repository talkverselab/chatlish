"""스크린샷·구독 심사용 화면 올리기. python3 shots.py — 이미 있는 세트는 건너뛴다."""
import asc, os, hashlib, subprocess, sys, time
V='6579d9f4-5d88-4554-a850-21672066f5ab'; LOC='28a32035-ebdc-4443-b6c1-a277f9ba45b5'  # ko
BASE=os.path.expanduser('~/chatlish-data/store_shots/ios')
ORDER=['04_friend_chat','05_friend_chat_translation','06_ai_suggestion','07_coach_lesson','02_learn','03_friend_profile','01_welcome']
SETS={'APP_IPHONE_67':'iphone69','APP_IPAD_PRO_3GEN_129':'ipad13'}
SUBS=['6844383290','6844383334']
def put(ops, path):
    data=open(path,'rb').read()
    for op in ops:
        chunk=data[op['offset']:op['offset']+op['length']]
        tmp=path+'.part'; open(tmp,'wb').write(chunk)
        cmd=['curl','-s','-o','/dev/null','-w','%{http_code}','-X',op['method'],'--data-binary','@'+tmp]
        for h in op['requestHeaders']: cmd+=['-H',f"{h['name']}: {h['value']}"]
        code=subprocess.run(cmd+[op['url']],capture_output=True,text=True).stdout
        os.remove(tmp)
        if code not in ('200','201','204'): raise SystemExit(f'PUT {code} {path}')
def upload(kind, rel, path):
    name=os.path.basename(path); size=os.path.getsize(path)
    s,d=asc.iris('POST','/'+kind,{'data':{'type':kind,'attributes':{'fileName':name,'fileSize':size},'relationships':rel}})
    if s!=201: raise SystemExit(f'reserve {s} {d}')
    i=d['data']['id']; put(d['data']['attributes']['uploadOperations'],path)
    md5=hashlib.md5(open(path,'rb').read()).hexdigest()
    s,d=asc.iris('PATCH',f'/{kind}/{i}',{'data':{'type':kind,'id':i,'attributes':{'uploaded':True,'sourceFileChecksum':md5}}})
    print(kind,name,s,(d.get('data') or {}).get('attributes',{}).get('assetDeliveryState',{}).get('state'),flush=True)
    return i
s,ss=asc.iris('GET',f'/appStoreVersionLocalizations/{LOC}/appScreenshotSets?limit=50')
have={q['attributes']['screenshotDisplayType']:q['id'] for q in ss['data']}
for typ,folder in SETS.items():
    if typ in have: print('skip',typ); continue
    s,d=asc.iris('POST','/appScreenshotSets',{'data':{'type':'appScreenshotSets','attributes':{'screenshotDisplayType':typ},'relationships':{'appStoreVersionLocalization':{'data':{'type':'appStoreVersionLocalizations','id':LOC}}}}})
    if s!=201: raise SystemExit(f'set {typ} {s} {d}')
    sid=d['data']['id']
    for n in ORDER:
        upload('appScreenshots',{'appScreenshotSet':{'data':{'type':'appScreenshotSets','id':sid}}},f'{BASE}/{folder}/{n}.png')
for sub in SUBS:
    s,r=asc.iris('GET',f'/subscriptions/{sub}/appStoreReviewScreenshot')
    if r.get('data'): print('skip sub',sub); continue
    upload('subscriptionAppStoreReviewScreenshots',{'subscription':{'data':{'type':'subscriptions','id':sub}}},f'{BASE}/iphone69/08_subscription.png')
