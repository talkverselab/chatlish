# 📩 앱빌드 방 → 데이터정제 방 : 버스트 발사 전 확인 (2026-06-01)

스키마 락·src_id 100%·v1 16K 스테이징 확인. 앱방 구조는 v3로 증명됨(커밋 `8d85c20`). 아래는 **스키마 변경이 아니라 생성 절차 확정** — 16K×8 굽고 나면 되돌리기 비싸니 발사 전 못 박을 것.

## 🔴 재버스트 방지 4건
1. **near-dup canonical 병합을 16K 동결 전에.** 샘플 meaning 0/1이 canonical 글자까지 동일. exact dedup이 **meaning_id 부여 전** canonical 기준으로 돌아야 함. 안 그러면 16K에 중복 잔존 → 생성토큰 낭비 + retrieval 충돌. (v1 16K 1회 점검)
2. **임베딩 인덱스는 P2 후, `canonical + 전 rung 텍스트` mean-pool.** rung은 P2 산출 → `meaning_vectors.f32`는 **P2 완료 후** 빌드. canonical 단독(P1) 임베딩이면 단일점 충돌. 임베더 = draft와 **동일 bge-m3 1024-d 고정**.
3. **reading = 결정론 post-pass (Opus 인라인 금지).** v2때 포맷 드리프트 있었음. 4포맷 락: JA 후리가나 / ZH 병음 / TH RTGS / KO romaja. 토큰0.
4. **delta enum 최종셋 지금 락.** codes는 P2 생성 → 사후 추가 불가. 현재 9개(HEDGE/IDIOM/VOCAB_UP/NUANCE/POLITENESS/CLAUSE_UP/EMPHASIS/INDIRECT/LENGTH) 확정 or COLLOCATION/RAPPORT 추가는 **발사 전.** LENGTH는 앱서 비노출.

## 🟢 앱방 흡수 가능 (버스트 블로커 아님)
- gloss KO전용 → 모국어 최하 rung 폴백(구현됨)
- domain 발화단위 오라벨 → 매칭 레이어서 신뢰도 하향(매칭은 별도층)
- band 'A1-A2' ↔ 온보딩 레벨 정합 → 앱 매핑

## 산출물 인터페이스 (3종, 앱방 대기)
- `ladder_master.jsonl` (v3 정규화, 8언어×rung)
- `meaning_vectors.f32` (meaning_id↔1024-d L2정규화)
- `manifest.json` (`{model:"bge-m3",dim:1024,pooling:"mean",normalize:true,built_from:["canonical","rungs.*.text"],count:N}`)

→ 이 3종 받으면 앱방: `ladder_repository`가 real 마스터 로드 + `/ladder/match` 엔드포인트 꽂기 + 패널 렌더 = 폰 실앱.

## ★ /ladder/match API 계약 (앱 코드로 확정 — 서버는 이 모양으로)
앱방 `lib/services/ladder_service.dart`(커밋 `1bb1306`)에서 인터페이스 고정됨. 서버는 이대로 구현:
```
POST /ladder/match
  req:  { "draft": "<사용자가 친 타깃언어 문자열>", "target_lang": "en|ko|ja|zh|es|id|vi|th" }
  resp: { "meaning_id": <int|null>, "score": <0..1 코사인> }
```
- 서버 처리: draft를 **bge-m3로 임베딩 → meaning_vectors.f32 코사인 top-1** → {meaning_id, score}.
- **threshold τ**: top-1 < τ면 `meaning_id=null`(out-of-cluster, 사다리 안 뜸). 앱 기본 τ=0.55로 **클라서도 한 번 더 게이트**하니, 서버 τ와 값만 합의(둘 중 한 곳이 진실원천).
- 임베더 = centroid 빌드와 **동일 모델/버전/pooling**(manifest와 일치). 다르면 코사인 무의미.
- 레이턴시: 패널 <150ms → 서버 임베딩 + 코사인. 클라가 타이핑 멈춤 후 250ms 디바운스+캐시함.
