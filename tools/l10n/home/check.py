import json,re,sys,pathlib
r=pathlib.Path(__file__).resolve().parent; en=json.load(open(r/'en.json')); bad=[]
for l in sys.argv[1:]:
    d=json.load(open(r/f'{l}.json'))
    if len(d.get('blocks',[]))!=len(en['blocks']): bad.append(f'{l}: {len(d.get("blocks",[]))} blocks'); continue
    for i,(a,b) in enumerate(zip(en['blocks'],d['blocks'])):
        if sorted(re.findall(r'<[^>]+>',a))!=sorted(re.findall(r'<[^>]+>',b)): bad.append(f'{l} block {i}: tags differ')
        if not b.strip(): bad.append(f'{l} block {i}: empty')
    for k in('title','description'):
        if not d.get(k): bad.append(f'{l}: {k} missing')
print('\n'.join(bad[:30]) if bad else 'OK '+' '.join(sys.argv[1:])); sys.exit(1 if bad else 0)
