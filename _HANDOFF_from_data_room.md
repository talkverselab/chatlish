# 📨 데이터정제 방 → 앱빌드 방 핸드오프 (2026-06-01, ★3차 = 실빌드 리뷰 반영, 정규화 스키마)

> 3차 리뷰(`_REVIEW3`, 실빌드 기반)의 F1~F10 **거의 다 반영**한 **정규화 스키마 + v3 샘플**입니다. 이걸로 다시 빌드해서 **코드가 안 싸우는지 + 남은 F2(retrieval) 붙이는 법**만 확인해주세요.

## 📎 새 샘플 (★정규화 구조)
`app/_sample_tv-canonical_v3.jsonl` (6의미) — 이 구조로 `ladder_repository.dart` 다시 돌려보세요.

## 3차 리뷰 반영
| 지적 | 반영 |
|---|---|
| 🔴 F1 meaning_id 중복 | meaning_id 유니크 보장(P0 dedup). 준중복=추후 경량dedup |
| 🔴 **F2 retrieval 키 0** | ✅ **`canonical`(트리거 KO원문) + `gloss`** 행에 추가. **임베딩 인덱스는 별도 산출 예정** → ↓아래 질문 |
| 🟠 F3 register 키 언어별 | ✅ 내부 enum `registers:["casual","polite"|"neutral"]`, 표시명 i18n |
| 🟠 F4 레벨키 4vs3 | ✅ **rung 인덱스(idx 0..n)+band_label**. "+1"=idx+1, 언어 칸수 무관 |
| 🟠 F5 reading B1만/불일치 | ✅ **전 rung** `reading:{register:str}|null`, 포맷통일(JA후리가나/ZH병음/TH RTGS/KO romaja) |
| 🟠 F6 delta 전이/생문자열 | ✅ `deltas:{lang:[{from,to,codes:[ENUM]}]}` 전이별·enum(HEDGE/IDIOM/VOCAB_UP/NUANCE/POLITENESS/CLAUSE_UP/EMPHASIS/INDIRECT/LENGTH) |
| 🟠 F7 gloss 없음 | ✅ `gloss` 추가 |
| 🟡 F10 emotion/domain 인라인 | ✅ `matching:{emotion,domain}`로 **분리**(사다리 서빙서 제외) |
| 🟡 F8 usage_note | Phase-2 옵션 | F9 패널높이 | 앱 UI |

## 정규화 스키마 (v3 샘플이 이 형태)
```json
{ meaning_id, gloss, canonical, domain, speech_act, freq, src_id, rec_eligible, verified, conf,
  langs:{ <lang>:{ registers:[...], rungs:[{idx,band,text:{reg},reading:{reg}|null}] } },
  deltas:{ <lang>:[{from,to,codes:[ENUM]}] },
  matching:{ emotion:[], domain } }
```

## ★4차 검토 요청 (앱방에 붙여넣기)
"데이터방이 3차 리뷰(F1~F10)를 반영한 정규화 스키마 + v3 샘플(`app/_sample_tv-canonical_v3.jsonl`)을 만들었어. **다시 빌드해서 확인해줘:**
1. **재빌드**: `ladder_repository.dart`를 v3 구조(rung idx, registers enum, per-rung reading, deltas codes, matching 분리)로 돌렸을 때 **이전 F3~F7 분기/null 문제가 사라졌나?** 남은 ⚠️FINDING 있으면 위치 박아줘.
2. **★F2 retrieval(마지막 퍼즐)**: 이제 행에 `canonical`이 있어. **draft→meaning_id 트리거를 어떻게 구현?**
   - 임베딩 인덱스를 **어디서**(서버 ANN vs 온디바이스), `canonical`로 빌드? <150ms 패널 지키려면 어떤 형태가 맞아?
   - 데이터방이 **무엇을 산출**해주면 되나 (canonical 임베딩 벡터 파일? meaning_id↔vector 맵? 차원/모델 지정)?
3. **delta enum 코드 집합**(9개)이 패널 i18n 라벨로 충분? 추가/수정할 코드?
4. 남은 자유 지적.
결과를 데이터방으로 회신."

## 노트
- 이 스키마로 OK 나오면 **락 → P1·P2 본생성 + retrieval(canonical 임베딩) 빌드 → 6/7-8 버스트.**
- 상세: 데이터방 `master-db-design.md`.
