"""코치 수업 단원 합치기(2026-11-27). 단원 = 우리가 새로 쓴 학습 항목 + 요점 + 문제 3개(답·이유).

쓰기 작업의 결과(<작업 폴더>/course_out/<코치>_<번호>.jsonl)를 검사해 app/server/course/<코치>.jsonl 로 합친다.
검사: 형식, 그리고 책 표본(~/chatlish-data/teach/samples)과 겹치는 긴 구절이 있는 문제는 버린다(베낀 문장 걸러 내기).
사용: python3 course_build.py [course_out 폴더]   (기본 ~/chatlish-data/teach/course_out — 모든 회차의 결과를 같이 합친다)
"""
import glob, json, os, re, sys

SAMPLES = os.path.expanduser("~/chatlish-data/teach/samples")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "course")
LV = {"A1": 0, "A2": 1, "B1": 2, "B2": 3, "C1": 4}


def norm(s):
    return re.sub(r"[\W_]+", " ", str(s).lower(), flags=re.UNICODE).strip()


def grams(text, cjk):
    """겹침 비교 단위: 띄어 쓰는 언어는 낱말 7개 연속, 한중일·태국어는 글자 14개 연속."""
    t = norm(text)
    if cjk:
        t = t.replace(" ", "")
        return {t[i:i + 14] for i in range(max(0, len(t) - 13))}
    w = t.split()
    return {" ".join(w[i:i + 7]) for i in range(max(0, len(w) - 6))}


def main(src):
    os.makedirs(OUT, exist_ok=True)
    by = {}
    for f in sorted(glob.glob(os.path.join(src, "*.jsonl"))):
        coach, part = os.path.basename(f)[:-6].rsplit("_", 1)
        by.setdefault(coach, []).append((f, part))
    total = 0
    # 2026-11-29 사용자 "저작권과 같은 문제가 안생기게 … 점검": 표본뿐 아니라 그 코치에 묶인 책 글 전체(chunks.json)와도 대조한다.
    cp = os.path.expanduser("~/chatlish-data/teach/chunks.json")
    allchunks = json.load(open(cp, encoding="utf-8")) if os.path.exists(cp) else {}
    for coach, files in sorted(by.items()):
        cjk = any(x in coach for x in ("-ja-", "-zh-", "-th-"))
        units, bad, copied, seen = [], 0, 0, set()
        bookg = set()
        for x in allchunks.get(coach, []):
            bookg |= grams(x["t"], cjk)
        for f, part in files:
            sample = ""
            sp = os.path.join(SAMPLES, f"{coach}_{part}.txt")
            if os.path.exists(sp):
                sample = open(sp, encoding="utf-8").read()
            sg = grams(sample, cjk)
            for line in open(f, encoding="utf-8"):
                line = line.strip()
                if not line:
                    continue
                try:
                    u = json.loads(line)
                    pt, tip, lv = str(u["pt"]).strip(), str(u.get("tip") or "").strip(), str(u.get("lv") or "A2").strip().upper()
                    items = [{"q": str(i["q"]).strip(), "a": str(i["a"]).strip(), "why": str(i.get("why") or "").strip()} for i in u["items"]]
                except Exception:
                    bad += 1
                    continue
                keep = []
                for i in items:
                    if not i["q"] or not i["a"] or len(i["q"]) > 700:
                        bad += 1
                    elif (grams(i["q"], cjk) | grams(i["a"], cjk)) & sg or (grams(i["q"], cjk) | grams(i["a"], cjk) | grams(i["why"], cjk)) & bookg:
                        copied += 1
                    else:
                        keep.append(i)
                if coach == "coach-toeic-speaking" and re.search(r"propos\w* a solution", pt, re.I):
                    continue        # 지금 시험 형식에 없는 과제(해결책 제안)
                key = norm(pt)
                if not pt or not keep or key in seen:
                    continue
                seen.add(key)
                if grams(tip, cjk) & bookg:
                    tip = ""
                units.append({"lv": lv if lv in LV else "A2", "pt": pt[:240], "tip": tip[:400], "items": keep})
        units.sort(key=lambda u: LV[u["lv"]])
        with open(os.path.join(OUT, coach + ".jsonl"), "w", encoding="utf-8") as o:
            for u in units:
                o.write(json.dumps(u, ensure_ascii=False) + "\n")
        n = sum(len(u["items"]) for u in units)
        total += n
        print(f"{coach}: 단원 {len(units)} · 문제 {n} · 형식 오류 {bad} · 책과 겹쳐 버림 {copied}")
    print("문제 합계", total)
    # 수준은 Fable 판단(course_tags 의 lvx)을 다시 입힌다 — tools/course_tags/apply_levels.py
    import subprocess
    subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools", "course_tags", "apply_levels.py")], check=False)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/chatlish-data/teach/course_out"))
