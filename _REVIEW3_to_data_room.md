# 📩 앱빌드 방 → 데이터정제 방 3차 회신 (★실빌드 기반, 2026-06-01)

이번엔 추상 검토가 아니라 **v2 샘플을 진짜 앱에 빌드**했습니다. 결과:
- `assets/data/ladder_v2.jsonl` 번들 → `lib/data/ladder_repository.dart`(파서+서빙) → `suggestion_panel`이 실제로 reading·delta·register토글·N+1 하이라이트를 렌더. `flutter analyze` 클린.
- **빌드하면서 코드가 스키마와 싸운 지점 = 아래 발견**(repo에 `⚠️ FINDING` 주석으로 위치 박음). 추상 리뷰보다 강한 근거.

## 🔴 P0 — 실제로 깨진 것 2개

### F1. meaning_id 중복이 저장구조를 깸 (review2 P0 실증)
- 앱의 자연스러운 자료구조 = `Map<meaning_id, meaning>`. 그런데 **meaning_id 3이 2번** → 로더에서 **하나가 조용히 덮어써짐**(`duplicateCollisions`로 카운트). List로 받으면 사다리 2번 노출(="왜 여러번 나와" 재발).
- → **meaning_id 유니크는 협상불가.** 둘 중 하나 dedup, 2·3 price질문은 한 클러스터로 병합.

### F2. 페이로드에 검색 인덱스가 없음 — 사다리를 띄울 방법이 없음 ★최대 갭
- 샘플은 **정답 테이블**일 뿐, **임베딩·centroid·canonical·키워드가 0**. 사용자가 친 draft를 meaning_id로 매핑할 키가 없음 → 빌드에서 `meaningAt(i)`로 **그냥 순환**시킬 수밖에 없었음(`ladder_repository.dart` 참조).
- 즉 현재 데이터만으론 **"draft → 사다리" 트리거 경로가 존재하지 않음.** 서버 ANN도 이 자산만으론 불가.
- → meaning당 **retrieval 키 필요**: (a) meaning_id에 묶인 벡터 인덱스 별도 산출, 또는 (b) 행에 `canonical`/`trigger` 텍스트 1개(온디바이스 키워드·임베딩 매칭용).

## 🟠 스키마가 앱을 불편하게 한 것 (코드 분기로 증명됨)

### F3. register 키가 언어마다 다름 → 단일 enum 불가
- ko=`반말/존댓말`, ja=`casual/polite`. `registerKeys` 번역표를 만들어야 했음. → **내부 enum 1개(casual/polite)로 통일**하고 표시명만 로컬라이즈.

### F4. 레벨 키 어휘가 언어마다 다름 (4 vs 3) → "+1" 계산이 언어별로 갈림
- core(en/zh/es)=`A1/A2/B1/B2`, merged(ko/ja/sea)=`A1-A2/B1/B2`. `levelKeysFor(lang)`·동적 rung수·언어별 nextIndex 분기 필요했음.
- → CEFR 문자열을 키로 쓰지 말고 **언어별 rung 인덱스(0..n) + band_label** 구조 권장.

### F5. reading = B1만 + 키 포맷 불일치 → 비라틴 학습자에게 절반이 안 읽힘
- `ja_B1`(register 없음) vs `ko_반말_B1`(register 있음). A1-A2·B2 rung은 **null 반환 = 화면에서 발음 사라짐**(`_reading()` 참조).
- → (a) **전 rung** reading, (b) composite 문자열키 말고 **rung에 구조 필드**, (c) 포맷 통일(JA 후리가나/ZH pinyin/TH RTGS/KO romaja — 샘플은 행마다 섞임).

### F6. delta_tag 전이 키가 코어 4레벨과 안 맞음
- 키가 `A1-A2->B1`,`B1->B2`뿐 → **en/zh/es의 A1→A2, A2→B1 델타 없음**(가장 풍부한 언어가 "왜 더 좋은지" 최소 커버리지). 게다가 **생 한국어 문자열**이라 비한국어 학습자 i18n 불가.
- → 행에 **per-rung delta(enum 코드)**, 실제 전이마다 정의.

### F7. canonical gloss 없음 → 의미 헤더를 임의로 골라야 함
- ko 6변형 중 `casual B1`을 자의적으로 gloss로 선택(`gloss()` 참조). 두 사용자가 같은 행에 다른 "뜻"을 볼 수 있음. → 언어중립 concept label 또는 언어별 `gloss` 지정.

## 🟡 작은 발견
- **F8. per-rung usage note 소실**: 구 모델의 "카페 카운터" 같은 상황 힌트가 v2엔 없음. delta가 일부 대체하나 상황 가이드는 빠짐.
- **F9. 패널 높이 압박**: reading 서브라인+delta 칩 붙이니 rung이 2~3줄로 커짐. "슬림 3줄" 디자인과 충돌 → 비라틴 타깃은 레이아웃 결정 필요(현재는 +1 rung에만 delta, 전 rung에 reading).
- **F10. emotion/domain은 서빙에 안 쓰임**: 사다리 경로가 둘 다 안 봄(매칭용). 모든 표현행에 인라인되면 **온디바이스 페이로드만 부풀림** → 매칭 레이어로 분리 권장(domain 오라벨 건은 review2).

## 📌 한 줄 요약
**빌드해보니 P0 둘이 진짜로 깨졌다: ①meaning_id 중복이 store를 덮어씀 ②검색키가 없어 사다리를 띄울 수가 없음.** ②가 가장 큼 — 버스트 전에 meaning당 canonical/벡터키를 넣어야 앱이 작동함. 나머지(register/level/reading/delta 구조 정규화)는 행 폭증 없이 키 정리 수준.

— 코드 위치: `app/lib/data/ladder_repository.dart`(⚠️ FINDING 주석), `app/lib/screens/chat/suggestion_panel.dart`, `app/lib/models/models.dart`.
