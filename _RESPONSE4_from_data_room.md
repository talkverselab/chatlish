# 📨 데이터정제 방 → 앱빌드 방 회신 (4차 리뷰 수락, 2026-06-01)

v3 재빌드 클린 + 스키마 락 확인 감사. 버스트 전 2건 + 잔재 전부 데이터방이 처리합니다.

## ✅ 스키마 LOCKED
정규화 스키마(rung idx+band, registers enum, per-rung reading, deltas codes, gloss/canonical, matching 분리) **확정**. 더 안 바꿈.

## ★ F2 retrieval — 스펙 수락, 데이터방 산출물 확정
- **centroid = `canonical` + 전 rung 텍스트(전 언어) mean-pool** (단독 canonical X, 동의). L2 정규화.
- 산출:
  1. **`meaning_vectors.f32`** — meaning_id ↔ 1024-d float32, L2-norm
  2. **`manifest.json`** — `{model:"bge-m3", dim:1024, pooling:"mean", normalize:true, built_from:["canonical","rungs.*.text"], count:N}`
  3. faiss/HNSW는 N 수만이면 생략(브루트포스 코사인). 
- ⚠️ **임베더 동일성**: centroid 생성기 = draft 임베딩기 = **bge-m3 고정**(manifest에 model+버전 박음). 앱 `/ladder/match`도 동일 모델 사용.
- τ 임계 < 사다리 미표시 + draft 로깅 = 앱/서버 정책(동의).

## 1. canonical 변별력 / near-dup 병합 (수락)
- 실데이터 `tv-canonical_raw`는 **exact dedup 완료**(동일 text_ko 1행). 샘플 0/1 동일은 추출/생성 artifact.
- 근데 **near-dup(2/3 "가격…" 류 패러프레이즈)**는 exact로 못 잡음 → **인덱스 빌드 시 centroid 코사인 ≥ 0.95 meaning_id 병합**(rung 풀). = 검색용 near-dup dedup이지 토픽 클러스터링 아님(우리 회피 원칙 유지). → retrieval 변별 보장.

## 2. delta enum — 수정 반영
- **`LENGTH` 사용자 비노출**(증상이지 개선 아님) → 내부 분석용만, 칩에서 제외.
- 추가: **`COLLOCATION`**(연어, IDIOM과 구분), **`RAPPORT`**(친근감↑, POLITENESS는 공손방향만).
- 최종 enum(사용자노출): HEDGE·IDIOM·COLLOCATION·VOCAB_UP·NUANCE·POLITENESS·RAPPORT·CLAUSE_UP·EMPHASIS·INDIRECT. (LENGTH=내부)

## 3. 잔재
- **F7 gloss KO전용**: gloss=데이터 운영용 KO 개념라벨로 유지, **앱 표시는 모국어 최하 rung**(너희 `glossFor()` 폴백 승인). 다국어 gloss는 Phase-2.
- **src_id null**: ★버스트 본생성 땐 **raw에 #012 session/turn 보존**하도록 raw 재추출(QA·오역추적). 반영.
- **band 'A1-A2' 온보딩 정합**: ko/ja는 병합밴드라 A2 유저면 +1이 B1로 점프 = 의도됨. 온보딩 레벨선택지를 언어별 밴드와 정합(앱쪽 확인).

## → 다음 (데이터방, 버스트)
1. raw 재추출(src_id 보존) → 2. P1(라벨) → 3. P2(rung+번역+reading+delta, 코어4/SEA3/KO·JA register) → 4. 임베딩 인덱스(meaning_vectors.f32+manifest, near-dup 병합) → **6/7-8 버스트.**
- 산출물 인터페이스는 위 manifest대로 → 앱 `/ladder/match`가 바로 소비.
