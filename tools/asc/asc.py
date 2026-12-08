"""App Store Connect — 로그인된 크롬(9244) 탭 안에서 iris API 를 부른다(쿠키 인증)."""
import json, sys, urllib.request, websocket
def tab():
    for t in json.load(urllib.request.urlopen("http://127.0.0.1:9244/json")):
        if t["type"] == "page" and "appstoreconnect.apple.com" in t["url"]:
            return t["webSocketDebuggerUrl"]
    raise SystemExit("no ASC tab")
_ws = None; _id = 0
def ev(expr, timeout=60):
    global _ws, _id
    if _ws is None:
        _ws = websocket.create_connection(tab(), timeout=timeout, suppress_origin=True)
    _id += 1
    _ws.send(json.dumps({"id": _id, "method": "Runtime.evaluate", "params": {"expression": expr, "awaitPromise": True, "returnByValue": True}}))
    while True:
        m = json.loads(_ws.recv())
        if m.get("id") == _id:
            r = m["result"]
            if "exceptionDetails" in r: raise RuntimeError(json.dumps(r["exceptionDetails"])[:500])
            return r["result"].get("value")
def iris(method, path, body=None):
    js = """(async()=>{const r=await fetch(%s,{method:%s,credentials:'include',headers:{'Content-Type':'application/json','Accept':'application/json'}%s});
    const t=await r.text();return JSON.stringify({s:r.status,t:t})})()""" % (
        json.dumps("https://appstoreconnect.apple.com/iris" + (path if path.startswith("/v2/") else "/v1" + path)), json.dumps(method),
        (",body:" + json.dumps(json.dumps(body))) if body is not None else "")
    o = json.loads(ev(js))
    try: d = json.loads(o["t"]) if o["t"] else {}
    except Exception: d = {"raw": o["t"][:300]}
    return o["s"], d
if __name__ == "__main__":
    s, d = iris(sys.argv[1], sys.argv[2], json.loads(sys.argv[3]) if len(sys.argv) > 3 else None)
    print(s); print(json.dumps(d, ensure_ascii=False, indent=1)[:6000])
