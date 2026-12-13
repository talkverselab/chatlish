"""1.0.2: 추천 문장(사다리)을 스토어에서도 맨 앞에.
  python3 v102.py text   — 버전 1.0.2 만들기(없으면)·빌드 연결·설명 맨 위에 사다리 문단·홍보 문구·새 기능 글
  python3 v102.py submit — 제출(승인 후 자동 출시)
스크린샷은 l10n_store.py shots (V·ORDER·폴더를 환경변수로) 로 올린다."""
import asc, json, os, sys, re
APP='6840123062'; PREV=os.environ.get('ASC_PREV','cf440858-421e-4f4b-af96-8314c0fd1b88'); VER=os.environ.get('ASC_VER','1.0.2'); BUILD=os.environ.get('ASC_BUILD','68')   # 다음 판: ASC_PREV=<앞 버전 id> ASC_VER=1.0.3 ASC_BUILD=69 python3 v102.py text|submit
LOC={'ko':'ko','en':'en-US','ja':'ja','zh':'zh-Hans','tw':'zh-Hant','ar':'ar-SA','de':'de-DE','el':'el','es':'es-MX','fr':'fr-FR','hi':'hi','hu':'hu','id':'id','it':'it','pl':'pl','pt':'pt-BR','ru':'ru','th':'th','tr':'tr','vi':'vi'}
HOME=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),'l10n','home')
KO=['한 번 누르면, 같은 말이 세 단계로.','대화하다 말이 막힐 일이 없습니다. AI가 대화를 읽고 내가 다음에 할 말을 쉬운 문장부터 수준 높은 문장까지 써 줍니다.']
def lead(l):
    if l=='ko': return KO
    b=json.load(open(f'{HOME}/{l}.json'))['blocks']; return [re.sub(r'<[^>]+>','',b[8]), re.sub(r'<[^>]+>','',b[9])]
def version():
    s,d=asc.iris('GET',f'/apps/{APP}/appStoreVersions?limit=5')
    for v in d['data']:
        if v['attributes']['versionString']==VER: return v['id']
    s,d=asc.iris('POST','/appStoreVersions',{'data':{'type':'appStoreVersions','attributes':{'platform':'IOS','versionString':VER,'releaseType':'AFTER_APPROVAL'},'relationships':{'app':{'data':{'type':'apps','id':APP}}}}})
    print('create',s, '' if s<300 else d); return d['data']['id']
def text():
    V=version(); print('version',V)
    s,d=asc.iris('GET',f'/builds?filter[app]={APP}&filter[version]={BUILD}&limit=5')
    b=[x for x in d['data'] if x['attributes'].get('processingState')=='VALID']
    if b: print('build',asc.iris('PATCH',f'/appStoreVersions/{V}/relationships/build',{'data':{'type':'builds','id':b[0]['id']}})[0])
    else: print('build not ready',[x['attributes'].get('processingState') for x in d['data']])
    s,p=asc.iris('GET',f'/appStoreVersions/{PREV}/appStoreVersionLocalizations?limit=50'); prev={x['attributes']['locale']:x['attributes'] for x in p['data']}
    s,d=asc.iris('GET',f'/appStoreVersions/{V}/appStoreVersionLocalizations?limit=50'); cur={x['attributes']['locale']:x['id'] for x in d['data']}
    for l,loc in LOC.items():
        h,t=lead(l); old=prev[loc]['description']
        if old.startswith(h): desc=old
        else:
            ps=old.split('\n\n'); desc='\n\n'.join([h,t,ps[3],ps[0],ps[1],ps[2]]+ps[4:])
        promo=(h+' '+t); promo=promo if len(promo)<=170 else (t if len(t)<=170 else h)
        a={'description':desc,'promotionalText':promo,'whatsNew':prev[loc].get('whatsNew') or 'Improvements and bug fixes.'}
        assert len(desc)<=4000 and '✦' not in desc+promo,(loc,len(desc))
        s,r=asc.iris('PATCH',f'/appStoreVersionLocalizations/{cur[loc]}',{'data':{'type':'appStoreVersionLocalizations','id':cur[loc],'attributes':a}})
        print(loc,s,len(desc),len(promo),'' if s<300 else json.dumps(r,ensure_ascii=False)[:300],flush=True)
def submit():
    V=version()
    s,d=asc.iris('POST','/reviewSubmissions',{'data':{'type':'reviewSubmissions','attributes':{'platform':'IOS'},'relationships':{'app':{'data':{'type':'apps','id':APP}}}}})
    print('submission',s, '' if s<300 else d); sid=d['data']['id']
    print('item',asc.iris('POST','/reviewSubmissionItems',{'data':{'type':'reviewSubmissionItems','relationships':{'reviewSubmission':{'data':{'type':'reviewSubmissions','id':sid}},'appStoreVersion':{'data':{'type':'appStoreVersions','id':V}}}}})[0])
    s,d=asc.iris('PATCH',f'/reviewSubmissions/{sid}',{'data':{'type':'reviewSubmissions','id':sid,'attributes':{'submitted':True}}}); print('submit',s,sid, '' if s<300 else d)
if __name__=='__main__': {'text':text,'submit':submit}[sys.argv[1]]()
