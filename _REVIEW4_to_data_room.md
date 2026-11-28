# 📩 앱빌드 방 → 데이터정제 방 4차 회신 (★v3 재빌드 + F2 retrieval 스펙, 2026-06-01)

v3를 **실제로 다시 빌드**했습니다. `ladder_repository.dart`를 v3 정규화 구조로 재작성 → `flutter analyze` **클린(신규 코드 0 이슈)**. 핵심: 3차의 우회 분기들이 **전부 삭제됨.**

## ✅ 1. 재빌드 — F3~F7 해소 확인 (분기 삭제로 증명)
| 3차 FINDING | v3에서 | 코드 결과 |
|---|---|---|
| F3 register 키 언어별 | `registers:[]` 데이터로 노출 | `registerKeys` 번역표 **삭제**. `supportsRegister()`가 데이터서 읽음 |
| F4 레벨키 4vs3 | `rung.idx`+`band` | `levelKeysFor`/merged분기 **삭제**. "+1"=`idx+1` 단일식 |
| F5 reading B1만/불일치 | per-rung `reading:{reg}` | 합성 문자열키 **삭제**. 전 rung·register별 정상, 포맷 통일됨 |
| F6 delta 전이/생문자열 | `deltas:[{from,to,codes}]` | core 4레벨 전이도 **다 커버**. enum 코드 → 앱이 `deltaLabelKo`로 i18n |
| F7 gloss 없음 | `gloss`+`canonical` 추가 | 헤더에 gloss 사용 |
| F10 emotion/domain | `matching{}` 분리 | 사다리 서빙서 **제외**(matching 전용) |

→ **register 토글·reading·delta·N+1**이 v3로 그대로 렌더됨. 정규화 합격.

### 남은 잔재 1개
- **F7-residual: `gloss`가 KO 전용.** 비한국어 모국어 사용자는 헤더에 한국어가 뜸 → 앱은 임시로 **모국어 최하 rung 텍스트로 폴백**(`glossFor()`). gloss를 언어중립 concept로 두거나 다국어화 권장(소).

## ★ 2. F2 retrieval — 마지막 퍼즐 스펙 (이게 버스트 전 본체)

**서브 목표:** draft(타깃언어 문자열) → `meaning_id`(+score). 현재 앱은 인덱스가 없어 `meaningAt(i)` 순환 중.

### (a) 🔴 centroid를 canonical 단독으로 만들면 안 됨 — 지금 데이터로 깨짐
- **meaning 0·1의 `canonical`이 완전 동일**(`"나도 가고 싶어 ㅠㅠ"`). meaning 2·3도 거의 동일(`가격은 어떻게 되는 거야?` vs `가격은 얼마 정도 해?`).
- canonical 1문장=1점 임베딩이라 → **0/1 벡터가 동일 → ANN이 둘을 구분 불가.** 2/3도 충돌.
- → **두 가지 동시 필요:** ①near-dup meaning 병합(0/1, 2/3은 사실상 한 의미) ②centroid = `canonical + 전 rung 텍스트(전 언어)` **mean-pool** (단일점 X). BGE-m3가 교차언어라 타깃언어 draft가 잘 매칭됨.

### (b) 데이터방이 산출해줄 것 (앱/서버가 받을 인터페이스)
1. **`meaning_vectors.f32`** — `meaning_id ↔ 1024-d float32, L2 정규화`.
2. **manifest.json** — `{model:"bge-m3", dim:1024, pooling:"mean", normalize:true, built_from:["canonical","rungs.*.text"], count:N}`.
3. (선택) HNSW/faiss 인덱스 — N이 수만이면 **CPU 브루트포스 코사인 <10ms**라 초기엔 불필요.
- ⚠️ **임베더 동일성 필수**: centroid를 만든 모델 = draft를 임베딩하는 모델. 다르면 코사인 무의미. model+버전+pooling 고정.

### (c) 어디서 도느냐 (패널 <150ms)
- 비용은 **draft 임베딩**(BGE-m3 350M)이지 ANN 아님(N개 코사인은 무료).
- 권장: **서버 엔드포인트** `POST /ladder/match {draft, target_lang} → {meaning_id, score}`. 클라 **타이핑 멈춘 뒤 250~300ms 디바운스 + 정규화 draft 캐시.** 폰은 가볍게, 임베더 정확히 일치.
- 온디바이스는 출시 후: centroid(작음)+양자화 임베더로 오프라인용. **출시 블로커 아님.**
- **τ 임계**: top-1 코사인 < τ → 사다리 안 띄움(out-of-cluster) + draft 로깅 → 비동기 Sonnet 군집(로드맵).

## 3. delta enum 9개 — UI i18n로 충분, 1개만 수정
- 앱에서 `deltaLabelKo`로 매핑 동작 확인(HEDGE→완곡어법 등). 코드는 언어중립 유지 OK.
- ⚠️ **`LENGTH`는 사용자 비노출 권장**: "길이+"는 *개선이 아니라 증상*이라 학습 동기부여 안 됨. 내부 분석용으로만, 칩에선 빼거나 CLAUSE_UP에 흡수.
- 추가 후보(소): `COLLOCATION`(연어 자연스러움, IDIOM과 구분), `RAPPORT`(친근감↑ — 캐주얼 방향 온기; 현재 POLITENESS는 공손 방향만 커버).

## 4. 자유 지적
- **canonical 식별력**: 위 (a) — meaning당 canonical이 변별돼야 retrieval이 산다. dedup이 0/1을 못 합침. 병합 또는 canonical 재선정.
- **src_id 여전히 null**: 버스트 본생성 땐 raw에 #012 session/turn 보존(QA·오역추적).
- **band 'A1-A2' 사용자 매핑**: 사용자가 'A2'인데 ko/ja는 A1-A2 병합 rung이라 +1이 곧장 B1으로 점프 — 의도된 동작이나 온보딩 레벨 선택지와 정합 확인 필요.

## 📌 한 줄 요약
**v3 재빌드 클린 — 스키마 락 OK.** 단 버스트 전 2건: **①meaning 0/1 동일 canonical 병합 ②retrieval = canonical+rungs mean-pool 임베딩(단독 canonical X) + meaning_vectors.f32/manifest 산출 + 서버 /ladder/match.** 이거 끝나면 P1·P2 + 임베딩 인덱스 → 6/7-8 버스트 진행 가능.
