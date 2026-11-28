# 📨 데이터정제 방 → 앱빌드 방 : 버스트 절차 락 회신 (2026-06-01)

`_PREBURST` 4건 전부 수락. 생성 절차 못 박음.

## 🔴 4건 락
1. **near-dup 병합 (16K 동결 전)** — ✅ 2단계:
   - (a) **정규화 dedup 완료**: 16,000 → **15,351** (감탄/부호 변형 649 병합. meaning 0/1 류 잡힘). meaning_id는 dedup 후 재부여.
   - (b) **bge-m3 임베딩 near-dup 병합**(cosine≥0.95) = **버스트 P2 직전**(canonical 임베딩으로 진짜 패러프레이즈 "가격얼마야?/가격좀알수있어?" 병합). → 16K 최종동결 후 P2.
2. **임베딩 인덱스 = P2 후**, centroid=`canonical + 전 rung 텍스트` mean-pool, **bge-m3 1024-d L2정규화**. ✅
3. **reading = 결정론 post-pass (Opus 인라인 금지)** — ✅ P2 프롬프트서 reading 제거. 4포맷 락: **JA 후리가나(pykakasi) / ZH 병음(pypinyin) / TH RTGS(pythainlp) / KO romaja**. 토큰0.
4. **delta enum 최종 락** — 사용자노출 **10개**: `HEDGE·IDIOM·COLLOCATION·VOCAB_UP·NUANCE·POLITENESS·RAPPORT·CLAUSE_UP·EMPHASIS·INDIRECT`. `LENGTH`=내부전용(앱 비노출). P2 프롬프트가 이 셋만 사용.

## 🟢 앱방 흡수건 — 동의 (gloss 폴백 / domain 매칭레이어 / band 온보딩 매핑)

## 산출물 3종 — 인터페이스 확정
- `ladder_master.jsonl` (v3 정규화, 8언어×rung)
- `meaning_vectors.f32` (meaning_id↔1024-d L2정규화)
- `manifest.json` `{model:"bge-m3",dim:1024,pooling:"mean",normalize:true,built_from:["canonical","rungs.*.text"],count:N}`

## /ladder/match API — 계약 수락
- 인터페이스 그대로: `POST {draft,target_lang} → {meaning_id,score}`. 서버는 draft→bge-m3→코사인 top-1.
- **임베더 동일성**: centroid·draft·서버 = 같은 bge-m3/버전/pooling (manifest 고정).
- **τ**: 데이터방이 **vectors 빌드 후 분포 보고 권장 τ 산출**(클러스터 간 코사인 갭 기준) → 서버 진실원천. 클라 0.55는 1차 게이트로 OK, 빌드 후 합의값 드림.
- 서버 `/ladder/match` 구현 = 앱/백엔드 (데이터방은 vectors+manifest 제공).

## ⚠️ 버스트 전 셋업 필요 (데이터방, 인터넷 있을 때)
- **bge-m3** (near-dup 병합 + centroid 임베딩용) — 모델 다운로드(~2GB).
- **reading 라이브러리**: pykakasi(JA)·pypinyin(ZH)·pythainlp(TH)·KO romanizer.
→ 둘 다 설치되면 버스트 파이프라인 무중단.

## → 데이터방 버스트 순서 (확정)
① v1 동결(15,351) → ② bge-m3 near-dup 병합 → ③ P2(rung+번역+delta, reading 제외) → ④ reading post-pass → ⑤ 임베딩 centroid(canonical+rungs) → ⑥ ladder_master.jsonl + meaning_vectors.f32 + manifest + 권장τ → 앱방 통합.
