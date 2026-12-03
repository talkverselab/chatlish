#!/usr/bin/env python3
"""베트남어 OPI·OPIc 코치(coach-vi-opi) 단원 만들기.

원본 = 베트남어 유니버스 세션(vi)이 새로 쓴 답안 틀(책에서 옮긴 것 아님, Gemini 문법 검수 1회, 사용자 리뷰 전).
vi 가 파일을 갱신했다고 알리면: python3 server/course_vi_opi.py [md 경로] → course/coach-vi-opi.jsonl (게이트웨이는 파일이 바뀌면 다시 읽는다).
흐름: 시험관 질문에 대해 문장 틀을 하나씩 자기 정보로 채워 말하기 → 마지막에 답안 전체를 한 번에 말하기.
기본 문장 = A2 단원, 업그레이드 문장 = B1 단원. 코치는 베트남어로만 말한다(한국어 뜻은 앱의 번역 버튼).
"""
import json, os, re, sys

SRC = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser("~/tts_work/vi/opi/opi_practice_for_chatlish.md")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "course", "coach-vi-opi.jsonl")
SLOT = re.compile(r"\{([a-z0-9_]+)\}")


def fill(s, slots, pick=0):
    def rep(m):
        opts = slots.get(m.group(1)) or []
        v = opts[min(pick, len(opts) - 1)] if opts else "Minsu"
        return v[:1].upper() + v[1:] if m.start() == 0 else v
    return SLOT.sub(rep, s)


def parse(text):
    topics, cur, tier = [], None, None
    for raw in text.split("\n"):
        line = raw.strip()
        if line.startswith("## "):
            cur = {"name": line[3:], "q": "", "slots": {}, "tiers": {}}
            topics.append(cur); tier = None
        elif cur is None:
            continue
        elif line.startswith("질문:"):
            cur["q"] = line[3:].split(" — ")[0].strip()
        elif line.startswith("- 칸 {"):
            m = re.match(r"- 칸 \{([a-z0-9_]+)\}.*?」:\s*(.*)$", line)
            opts = [o.split(" = ", 1)[1].strip() for o in m.group(2).split(" / ") if " = " in o]
            cur["slots"][m.group(1)] = opts
        elif line.startswith("### "):
            tier = "A2" if "기본" in line else "B1"
            cur["tiers"][tier] = []
        elif tier and re.match(r"\d+\.\s", line):
            cur["tiers"][tier].append(line.split(". ", 1)[1].strip())
    return topics


def units(topics):
    out = []
    for t in topics:
        for lv, sents in t["tiers"].items():
            items = []
            for s in sents:
                names = SLOT.findall(s)
                if not names:
                    continue
                ex = []
                for n in dict.fromkeys(names):
                    o = t["slots"].get(n) or []
                    ex.append(", ".join(o[:4]) if o else "tên của bạn")
                frame = SLOT.sub("___", s)
                items.append({
                    "q": f"Giám khảo hỏi: «{t['q']}» Câu mẫu: «{frame}» Hãy điền thông tin của bạn vào chỗ trống (ví dụ: {' / '.join(ex)}) và nói cả câu.",
                    "a": f"{fill(s, t['slots'])} (any true detail of the learner's own is fine, e.g. {fill(s, t['slots'], 1)})",
                    "why": "The learner should keep the frame exactly and change only the blank; fix word order, classifiers and tone marks.",
                })
            full = " ".join(fill(s, t["slots"]) for s in sents)
            items.append({
                "q": f"Bây giờ hãy trả lời giám khảo bằng cả đoạn, khoảng {len(sents)} câu, không nhìn lại: «{t['q']}»",
                "a": full,
                "why": "A full answer strings the practised sentences together in this order, with the learner's own details; praise what is complete and add the one sentence that is missing.",
            })
            out.append({
                "lv": lv,
                "pt": f"OPI/OPIc answer — {t['q']} ({'basic sentences' if lv == 'A2' else 'upgraded sentences with reasons and connectors'})",
                "tip": "Build the answer one sentence frame at a time with the learner's own details, then have them say the whole answer from memory. Model answer: " + full,
                "items": items,
            })
    return out


if __name__ == "__main__":
    us = units(parse(open(SRC, encoding="utf-8").read()))
    with open(OUT, "w", encoding="utf-8") as f:
        for u in us:
            f.write(json.dumps(u, ensure_ascii=False) + "\n")
    print(len(us), "units,", sum(len(u["items"]) for u in us), "items →", OUT)
