"""App Store 다운로드 수 읽기 — 로그인된 9244 크롬의 ASC 분석 화면이 쓰는 주소(웹 전용, 로그인 만료 시 401).
  python3 downloads.py [시작 YYYY-MM-DD] [끝 YYYY-MM-DD]   → JSON(날짜별 최초 다운로드·재다운로드·노출·페이지 보기·전환율, 국가별 최초 다운로드)
애플 집계는 이틀쯤 늦다. 숫자는 '최초 다운로드'(units)라 계정 수(cl_accounts)와 다르다."""
import asc, json, sys, datetime
APP = "6840123062"
def post(path, body):
    js = """(async()=>{const r=await fetch('https://appstoreconnect.apple.com/analytics/api/v1/data/%s',{method:'POST',credentials:'include',headers:{'Content-Type':'application/json','Accept':'application/json','X-Requested-By':'dev.apple.com'},body:%s});return JSON.stringify({s:r.status,t:await r.text()})})()""" % (path, json.dumps(json.dumps(body)))
    o = json.loads(asc.ev(js))
    if o["s"] != 200: raise SystemExit("ASC %s: %s" % (o["s"], o["t"][:200]))
    return json.loads(o["t"])
def main():
    today = datetime.date.today()
    a = sys.argv[1] if len(sys.argv) > 1 else "2026-12-11"
    b = sys.argv[2] if len(sys.argv) > 2 else today.isoformat()
    rng = {"adamId": [APP], "startTime": a + "T00:00:00Z", "endTime": b + "T00:00:00Z", "frequency": "day"}
    m = post("app/detail/measures", dict(rng, measures=["units", "redownloads", "conversionRate", "impressionsTotal", "pageViewCount", "updates"]))
    days = {}
    for r in m["results"]:
        for x in r.get("data", []): days.setdefault(x["date"][:10], {})[r["measure"]] = x.get("value")
    c = post("app/detail/dimensions", dict(rng, measure="units", dimensions=["storefront"], dimensionFilters=[], limit=200, hideEmptyValues=True))
    countries = [{"country": x["title"], "units": x["value"]} for x in c["results"][0].get("data", [])] if c.get("results") else []
    print(json.dumps({"app": "Chatlish", "from": a, "to": b, "totals": {r["measure"]: r.get("total") for r in m["results"]}, "days": days, "countries": countries}, ensure_ascii=False))
if __name__ == "__main__": main()
