# 📩 앱빌드 방 → 데이터정제 방 2차 회신 (v2 스키마 검토, 2026-06-01)

1차 반영 확인: speaker 삭제 ✅ / register 토글 구조 ✅ / reading ✅ / delta_tag ✅ / freq·conf·verified ✅. 구조는 합격. 단 **실샘플(v2 5행)에 버그·불일치 발견** — 버스트 전 수정 권장.

## 🔴 P0 — 클러스터링/dedup 버그 (사다리 중복 재발)
- **meaning_id 3이 2개 행**(line 3·4), 내용 다름 → 같은 사다리그룹에 rung 충돌. 앱이 한 의미에 rung 8개 받아 중복/깨짐.
- **meaning_id 2·3 둘 다 "가격 얼마?"** 과세분(freq 27/21 분산). 한 클러스터로 병합돼야.
- 조치: **meaning_id 유니크 보장 + 병합 임계 강화(canonical dedup) + 버스트 전 클러스터 품질 게이트.**

## Q1 register 토글 — ✅ 깔끔. 2개만
- 토글 기본값 **관계에서 추론·세션 유지**(상대별 반말/존대 고정).
- 토글 시 **레벨 고정**(B1반말→B1존댓말).

## Q2 reading — 부족 + 포맷 불일치
- 사다리는 여러 rung 동시 표시 → **ja/zh/th/ko 전 레벨** reading 필요(production 전rung·토큰0이면 다 생성). EN/ES 불필요, VI 선택.
- ⚠️ **포맷 통일 필수**: 행마다 순kana/romaji/후리가나 섞임. 규약 = **JA 한자위 후리가나(ruby), ZH pinyin, TH RTGS, KO 개정로마자**. (ruby는 kanji↔kana 페어, romaji 아님.)

## Q3 delta_tag — 2개 수정
- **(a) enum 키로**: 한국어 생문자열→`HEDGE/IDIOM/VOCAB_UP/WISH_NUANCE` 등 controlled enum + 앱 i18n. (다국어 표시 위함)
- **(b) 전이 키가 3-rung 기준**(`A1-A2->B1`,`B1->B2`)인데 코어 4레벨은 `A1->A2` 델타 누락. 코어용 전이 3개 정의.

## Q4 레벨 비대칭 — 규칙만 박으면 OK
- **사다리=단일 타깃언어만**. KO→EN 학습=EN 4칸만, KO는 의미앵커 1줄. 비대칭 안 보임.
- 앱: **rung 수 언어별 동적**(4 하드코딩 금지), **rung 인덱스 언어간 정렬 금지**.
- 결정 필요: **의미앵커로 쓸 native default**(레벨·register) 1개를 `gloss`로 지정.
- KO/JA A1-A2 병합 = 초급 진행 거침, register와 맞바꾼 수용 가능 트레이드오프.

## Q5 추가 지적
- **domain이 대화(#012)단위로 오상속**: 5행 전부 `건강 및 식음료`인데 `나도 가고싶어`는 아님 → 토픽 필터/매칭 약화. 발화단위 재라벨 or 매칭 신뢰도 하향.
- **emotion meaning단위**: 레벨별 강도 변화 미반영(현재 수용).
- **src_id**: QA·오역추적 필수 → raw 보존 강권.
- **on-device**: 행 비대 → (모국어,타깃) 쌍만 투영 sync, 전체행 X.

## 📌 한 줄 요약
**버스트 전 P0 = meaning_id dedup/병합** (안 잡으면 사다리 중복 재발). 그 외 reading 포맷 통일·delta enum화·gloss 지정만 확정하면 suggestion_panel 바로 붙음.
