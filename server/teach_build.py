#!/usr/bin/env python3
"""코치용 교재 자료 만들기(2026-11-26). 책 글(~/chatlish-data/teach/txt/<key>.txt) → 조각 → ~/chatlish-data/teach/chunks.json

사용자 지시: "이 목록안의 책의 내용을 기준으로 티처들이 대답할거야 … 해당 책의 내용을 기준으로 혹은 문제를 기준으로
문제를 내주고 답을 풀어보라는 식의 AI티칭". 책은 소장본이라 서버(M6)에만 둔다 — 앱 번들·GitHub·공개 페이지 금지.

  python3 teach_build.py            # teach_books.json 의 코치 → 책 표대로 다시 만든다
책 글 넣기: PC E:\\전자책 의 판독본(HTML·MD) 또는 텍스트 PDF 를 ~/chatlish-data/teach/src 에 받아 extract.py 로 txt 를 만든다.
"""
import json, os, re, sys

ROOT = os.path.expanduser("~/chatlish-data/teach")
BOOKS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "teach_books.json"), encoding="utf-8"))
_tp = os.path.join(ROOT, "titles.json")      # 책 제목은 저장소 밖(M6)에만 둔다
BOOKS["titles"] = json.load(open(_tp, encoding="utf-8")) if os.path.exists(_tp) else {}
SIZE = 900


def clean(t):
    t = re.sub(r"<[^>]{1,200}>", " ", t)                  # 표 태그
    t = re.sub(r"\s*\[p\.\d+\]", "", t)                    # 줄 끝 쪽 표시
    t = re.sub(r"[ \t]{2,}", " ", t)
    return t


def chunks(text):
    page, buf, n, out = "", [], 0, []
    def flush():
        nonlocal buf, n
        body = "\n".join(buf).strip()
        if body:
            out.append((page0[0], body))
        buf, n = [], 0
    page0 = [""]
    for para in re.split(r"\n\s*\n", text):
        m = re.search(r"\[\[p(\d+)\]\]|\[p\.(\d+)\]|^p\.(\d+)$", para, re.M)
        if m:
            page = next(g for g in m.groups() if g)
        para = clean(re.sub(r"\[\[p\d+\]\]", "", para)).strip()
        if not para:
            continue
        if n and n + len(para) > SIZE:
            flush()
        if not buf:
            page0[0] = page
        while len(para) > SIZE * 1.4:                       # 아주 긴 문단은 자른다
            buf.append(para[:SIZE]); n += SIZE; flush(); page0[0] = page; para = para[SIZE:]
        buf.append(para); n += len(para)
    flush()
    return out


def good(body):
    if len(body) < 280:
        return False
    letters = sum(ch.isalpha() for ch in body)
    if letters < len(body) * 0.45:                          # 숫자·기호뿐(차례·표 조각)
        return False
    if len(re.findall(r"\.{4,}|…{2,}|·{4,}", body)) >= 3:   # 차례
        return False
    return True


# ---- 다른 언어: 책 목록 CSV 의 폴더 이름과 문장 쌍 폴더 이름으로 코치를 정한다 ----
import csv, glob
CSV = os.path.expanduser("~/talkverse-m/ebook_list_foreign_20261126.csv")
# (원본 PDF 경로에 들어 있는 말, 코치 id) — 위에서부터 먼저 맞는 것
RULES = [("JLPT", "coach-ja-jlpt"), ("비지니스일본어", "coach-ja-business"), ("01.02_일본어", "coach-ja-book"),
         (".HSK", "coach-zh-hsk"), ("01.03_중국어", "coach-zh-book"),
         ("베트남어", "coach-vi-book"), ("태국어", "coach-th-book"), ("인도네시아어", "coach-id-book"), ("필리핀어", "coach-fil-book"),
         ("러시아어", "coach-ru-book"), ("폴란드어", "coach-pl-book"), ("체코", "coach-cs-book"), ("불가리아어", "coach-bg-book"),
         ("크로아티아어", "coach-hr-book"), ("프랑스어", "coach-fr-fr-book"), ("스페인어", "coach-es-mx-book"),
         ("포르투갈어", "coach-pt-br-book"), ("이탈리아어", "coach-it-book"), ("그리스어", "coach-el-book"), ("루마니아어", "coach-ro-book"),
         ("독일어", "coach-de-book"), ("네델란드어", "coach-nl-book"), ("네덜란드어", "coach-nl-book"), ("스웨덴어", "coach-sv-book"),
         ("힌디어", "coach-hi-book"), ("우루두어", "coach-ur-book"), ("아랍어", "coach-ar-eg-book"), ("터키어", "coach-tr-book"),
         ("이란어", "coach-fa-book"), ("페르시아어", "coach-fa-book"), ("히브리어", "coach-he-book")]
SKIP_STATUS = ("제외", "중복본", "정오표")
KEY_COACH = {"B1281": "coach-hu-book", "B1282": "coach-hu-book", "B1283": "coach-hu-book", "B1280": "coach-fi-book",
             "B0940": "coach-sk-book", "B1275": "coach-sr-book",
             "B1284": "coach-sw-ke-book", "B1285": "coach-sw-ke-book", "B1286": "coach-sw-ke-book", "B1287": "coach-sw-ke-book"}
if os.path.exists(CSV):
    for x in csv.DictReader(open(CSV, encoding="utf-8-sig")):
        if x["언어"].startswith("01.01") or x["상태"].startswith(SKIP_STATUS):
            continue
        if not os.path.exists(os.path.join(ROOT, "txt", x["key"] + ".txt")):
            continue
        coach = next((c for k, c in RULES if k in x["원본 PDF(PC E:)"] or k in x["언어"]), None)
        if coach:
            BOOKS["coaches"].setdefault(coach, []).append(x["key"]); BOOKS["titles"][x["key"]] = x["제목"]
        if x["key"] in KEY_COACH:   # 새 언어(2026-12-24): 폴더 이름으로는 못 가르는 책을 번호로 묶는다(예전 묶음에도 그대로 남겨 겹침 대조는 유지)
            BOOKS["coaches"].setdefault(KEY_COACH[x["key"]], []).append(x["key"]); BOOKS["titles"][x["key"]] = x["제목"]

# ---- 문장 쌍(9~10월 jsonl: {"ko":…, "<언어>":…, "usage":…, "book":…, "page":…}) → "원문 = 뜻" 줄 묶음 ----
PAIR_DIR = {"일본어": "coach-ja-book", "중국어": "coach-zh-book", "베트남어": "coach-vi-book", "태국어": "coach-th-book",
            "인도네시아어": "coach-id-book", "타갈로그어": "coach-fil-book", "러시아어": "coach-ru-book", "폴란드어": "coach-pl-book",
            "체코어": "coach-cs-book", "크로아티아어": "coach-hr-book", "프랑스어": "coach-fr-fr-book", "스페인어": "coach-es-mx-book",
            "포르투갈어": "coach-pt-br-book", "이탈리아어": "coach-it-book", "루마니아어": "coach-ro-book", "독일어": "coach-de-book",
            "네덜란드어": "coach-nl-book", "스웨덴어": "coach-sv-book", "힌디어": "coach-hi-book", "아랍어": "coach-ar-eg-book",
            "터키어": "coach-tr-book", "페르시아어": "coach-fa-book", "히브리어": "coach-he-book"}
EN_PAIR = [("토익스피킹", "coach-toeic-speaking"), ("토익", "coach-toeic"), ("TOEIC", "coach-toeic"), ("아이엘츠", "coach-ielts"), ("IELTS", "coach-ielts"),
           ("비즈니스", "coach-business"), ("EMAIL", "coach-business"), ("월스트리트", "coach-business"), ("면접", "coach-interview"), ("여행", "coach-travel")]


def pair_chunks(path):
    rows, cur, n, page0 = [], [], 0, ""
    for line in open(path, encoding="utf-8", errors="ignore"):
        try:
            d = json.loads(line)
        except Exception:
            continue
        ko = str(d.get("ko") or "").strip()
        fo = next((str(v).strip() for k, v in d.items() if k not in ("ko", "usage", "book", "page", "page_conf", "src", "note", "level", "unit") and isinstance(v, str) and v.strip()), "")
        if not ko or not fo or len(fo) > 300:
            continue
        ln = f"{fo} = {ko}"
        if n and n + len(ln) > SIZE:
            rows.append((page0, "\n".join(cur))); cur, n = [], 0
        if not cur:
            page0 = str(d.get("page") or "")
        cur.append(ln); n += len(ln) + 1
    if len(cur) >= 4:
        rows.append((page0, "\n".join(cur)))
    return rows


PAIR_MOVE = {"es_pairs_179_b175": "coach-it-book"}   # 스페인어 폴더에 들어 있는 이탈리아어 책(2026-12-25 — 다음에 이 스크립트를 돌릴 때부터 적용)
PAIRS = {}
for d in sorted(glob.glob(os.path.join(ROOT, "pairs", "*"))):
    lang = os.path.basename(d)
    for f in sorted(glob.glob(os.path.join(d, "*.jsonl"))):
        title = re.sub(r"\s*\[[^\]]*\]\s*$", "", os.path.basename(f)[:-6]).strip()
        coach = PAIR_DIR.get(lang) if lang != "영어" else next((c for k, c in EN_PAIR if k.lower() in title.lower()), None)
        if lang == "일본어" and "JLPT" in title.upper(): coach = "coach-ja-jlpt"
        if lang == "중국어" and "HSK" in title.upper(): coach = "coach-zh-hsk"
        tag = (re.search(r"\[([^\]]*)\]\s*$", os.path.basename(f)[:-6]) or [None, ""])[1]
        coach = PAIR_MOVE.get(tag, coach)     # 폴더가 잘못된 쌍 파일(파일 꼬리표로 바로잡는다)
        if coach:
            PAIRS.setdefault(coach, []).append((title, f))

out, rep = {}, []
for coach, books in BOOKS["coaches"].items():
    rows = []
    for key in books:
        p = os.path.join(ROOT, "txt", key + ".txt")
        if not os.path.exists(p):
            rep.append(f"  (없음) {coach} {key}"); continue
        cs = [(pg, b) for pg, b in chunks(open(p, encoding="utf-8").read()) if good(b)]
        title = BOOKS["titles"].get(key, key)
        rows += [{"b": title, "p": pg, "t": b} for pg, b in cs]
        rep.append(f"  {coach:28s} {key:22s} {len(cs):5d} 조각  {title}")
    if rows:
        out[coach] = rows
for coach, files in PAIRS.items():
    n = 0
    for title, f in files:
        cs = pair_chunks(f); n += len(cs)
        out.setdefault(coach, []).extend({"b": title, "p": pg, "t": "Sentence pairs from the book (target language = Korean meaning):\n" + b} for pg, b in cs)
    rep.append(f"  {coach:28s} 문장 쌍 {len(files):3d}권 {n:6d} 조각")
json.dump(out, open(os.path.join(ROOT, "chunks.json"), "w", encoding="utf-8"), ensure_ascii=False)
print("\n".join(r for r in rep if "--v" in sys.argv or "문장 쌍" in r or "없음" in r))
for c in sorted(out): print(f"  = {c:28s} {len(out[c]):6d} 조각 · 책 {len({r['b'] for r in out[c]})}권")
print("코치", len(out), "· 조각", sum(len(v) for v in out.values()))
