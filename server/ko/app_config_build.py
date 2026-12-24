"""한국어 앱 설정 묶음 (자산화 10일차, 2026-12-25).

한국어를 배우는 앱(또는 챗리쉬의 한국어 전용 판)이 쓸 자산을 한 파일에 정리한다: 무엇이 어디에 얼마나 있고, 수준·말 단계를 어떻게 맞추는지.
자산 자체는 옮기지 않는다 — 이 파일은 차림표다. 단원·사다리·태그를 다시 만들면 이 스크립트도 다시 돌린다.
결과: server/ko/app_config.json
사용: python3 app_config_build.py
"""
import collections
import json
import os

HERE = os.path.dirname(os.path.abspath(__file__))
S = os.path.join(HERE, "..")
LV = ["A1", "A2", "B1", "B2", "C1"]


def jl(p):
    return [json.loads(l) for l in open(p, encoding="utf-8") if l.strip()] if os.path.exists(p) else []


def build():
    units = jl(os.path.join(S, "course", "coach-ko-book.jsonl"))
    tags = jl(os.path.join(S, "course_tags", "coach-ko-book.jsonl"))
    ladder = jl(os.path.join(HERE, "ladder.jsonl"))
    vocab = json.load(open(os.path.join(HERE, "vocab_levels.json"), encoding="utf-8"))
    partners = jl(os.path.join(S, "persona_tags", "ko.jsonl"))
    quiz = json.load(open(os.path.join(S, "quiz", "_index.json"), encoding="utf-8")).get("ko", {})
    prompts = jl(os.path.join(S, "diary", "prompts.jsonl"))
    cnt = lambda xs: {k: v for k, v in sorted(collections.Counter(xs).items())}
    by_lv = lambda xs, key="lv": {l: sum(1 for x in xs if x.get(key) == l) for l in LV if any(x.get(key) == l for x in xs)}
    wk = collections.Counter(w for t in tags for w in t.get("wk") or [])
    cfg = {
        "app": {"target": "ko", "name_note": "이름·번들은 정해지지 않음(사용자 결정 전)", "ui_langs": "챗리쉬와 같은 30개 화면 언어를 쓸 수 있다",
                "built": "app_config_build.py 가 만든다 — 손으로 고치지 말 것"},
        "levels": {"scale": LV, "topik_map": {"1급": "A1", "2급": "A2", "3급": "B1", "4급": "B2", "5급": "C1", "6급": "C1"},
                   "note": "등급 → CEFR 대응은 우리가 정한 어림. 단원 수준은 Fable 판단으로 다시 매겼다(원래 등급 = course_tags/_lv_orig.json)"},
        "speech": {"default_for_learner": "haeyo",
                   "ladder_registers": {"c": "반말(친한 사이)", "p": "해요체(가깝지 않은 사이)"},
                   "rule": "A1·A2 학습자에게는 해요체를 먼저 보여 주고 반말은 눌러서 본다. AI 상대가 반말을 쓰면 반말 줄을 먼저.",
                   "partners": cnt(p.get("sp") for p in partners)},
        "assets": {
            "ladder": {"file": "server/ko/ladder.jsonl", "meanings": len(ladder), "sentences": len(ladder) * 8,
                       "shape": "뜻마다 a1·a2·b1·b2 × {c 반말, p 해요체} + key(익힐 문형)", "rewritten_safe": sum(1 for r in ladder if r.get("x")),
                       "use": ["대화방 ✦ 추천의 기준 문장(같은 뜻을 내 수준·한 단계 위로)", "수준 올려 말하기 연습(한 단계 쉬운 문장 → 내 수준 문장)", "AI 추천 품질을 재는 기준"]},
            "course": {"file": "server/course/coach-ko-book.jsonl", "tags": "server/course_tags/coach-ko-book.jsonl", "units": len(units),
                       "exercises": sum(len(u.get("items") or []) for u in units), "by_level": by_lv(units),
                       "top_weak_points": [k for k, _ in wk.most_common(8)],
                       "use": ["코치 수업", "약점 처방 문제(/api/drill)", "대화 전 준비 카드(/api/prep)", "일기 유도 문형"]},
            "quiz": {"file": "server/quiz/ko.json", "items": quiz.get("n", 0), "types": quiz.get("types", {}), "sets_by_level": quiz.get("sets", {}),
                     "notes_ko": "server/quiz/tr_ko/ko.json", "use": ["5분 문제(폰에서 채점)"]},
            "vocab": {"file": "server/ko/vocab_levels.json", "words": len(vocab.get("words") or []), "by_level": by_lv(vocab.get("words") or []),
                      "use": ["낱말 수준 표시", "수준에 맞는 낱말로 추천 문장 거르기"]},
            "partners": {"file": "assets/data/personas.json (lang ko)", "tags": "server/persona_tags/ko.jsonl", "count": len(partners),
                         "types": cnt(p.get("type") for p in partners),
                         "fits_level": {l: sum(1 for p in partners if l in (p.get("lvl") or [])) for l in LV},
                         "use": ["AI 대화 상대", "수준·말 단계로 상대 고르기"]},
            "diary_prompts": {"file": "server/diary/prompts.jsonl", "count": len(prompts), "use": ["한국어 일기 글감(언어와 무관한 글감 + 한국어 단원을 유도 문형으로)"]},
        },
        "server": {"drill": "/api/drill", "prep": "/api/prep", "units": "/api/units/find", "diary": ["/api/diary/prompts", "/api/diary/correct"],
                   "chat": "/api/chat (학습 언어 ko)", "note": "전부 챗리쉬 Worker·게이트웨이를 같이 쓴다"},
        "credits": [vocab.get("source", ""),
                    "국립국어원 「국제 통용 한국어 표준 교육과정」 문법 등급 목록 — 학습 항목 이름·등급만 참고, 문장은 새로 씀(공공누리 제1유형, 출처표시)"],
        "missing": ["한국어 코치 봇(persona) — coaches_lang.txt 에 넣고 build_personas.py·Worker 배포·앱 빌드가 있어야 앱에 보인다",
                    "A1 에 맞는 AI 상대가 적다", "사투리 쓰는 상대 없음", "사다리·단원 모두 원어민 검수 없음",
                    "AI Hub 말뭉치로 만든 표현 빈도 목록(존디버그 세션 대기)"],
    }
    json.dump(cfg, open(os.path.join(HERE, "app_config.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return cfg


if __name__ == "__main__":
    c = build()
    a = c["assets"]
    print("사다리", a["ladder"]["meanings"], "· 단원", a["course"]["units"], a["course"]["by_level"], "· 문제", a["quiz"]["items"],
          "· 낱말", a["vocab"]["words"], "· 상대", a["partners"]["count"], a["partners"]["fits_level"], c["speech"]["partners"])
