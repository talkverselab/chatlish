# talkverse 로컬 서빙 — /ladder/match

표현 사다리 retrieval 서버. 버스트 산출물(`grammar_std/_out/`)의
`meaning_vectors.f32`(15,351×1024 bge-m3) + `manifest.json`을 그대로 서빙한다.
앱은 `HttpLadderService`로 이 엔드포인트를 친다 — UI 변경 없음(서비스 스왑 패턴).

## 1회 셋업 (인터넷 필요 — bge-m3 ~2GB)

```bash
pip install fastapi uvicorn numpy FlagEmbedding
```

## 실행

```bash
cd app
python server/ladder_server.py        # http://127.0.0.1:8000 (폰에서 부르려면 LADDER_HOST=0.0.0.0 — 인증 없음, 같은 Wi-Fi 한정)
```

- τ 진실원천 = manifest의 `tau_report.recommended_tau`(0.866). `LADDER_TAU` 환경변수로 오버라이드.
- 산출물 위치가 다르면 `LADDER_OUT_DIR`로 지정.
- 확인: `curl -X POST localhost:8000/ladder/match -H "Content-Type: application/json" -d "{\"draft\":\"나도 가고 싶어\",\"target_lang\":\"ko\"}"`

## 앱 연결 (S25 + PC 같은 Wi-Fi)

```bash
flutter run -d R3CY20HDN2K \
  --dart-define=LADDER_BACKEND=http \
  --dart-define=LADDER_ENDPOINT=http://<PC-IP>:8000/ladder/match
```

클라이언트도 같은 τ(0.866 기본, `LADDER_TAU` dart-define)로 2차 게이트한다.

주의: 챗 드래프트가 외부 PC 프로세스로 전송된다(로컬 네트워크). 실배포 전 TLS/호스팅 필요.

---

# 번역 — TranslateGemma (PC Ollama) · 2026-09-27

> **운영 원칙(사용자 지시 2026-09-28)**: 앱 번역은 **실서비스도 로컬 모델**(3090 TranslateGemma 12B, 백업 2060 4B)을 쓴다 —
> "Talkverse 실서비스 = Claude API" 원칙 중 번역 부분만 로컬로 변경. (대화·평가 등 나머지는 기존 원칙 유지)

챗방 번역(메시지 "번역 보기" + 입력창 번역 도구)은 `Translation.active` 한 곳만 바꾸면 된다.
`TRANSLATE_BACKEND=gemma` = **12B(3090, :11435) 주력 → 실패·30초 초과 시 4B(2060, :11434) 백업(90초 — 2060 첫 로딩 63초 실측, 2026-09-28 4B 경로 검증 OK)**
(`FallbackTranslationService`, 결과에 실제로 답한 엔진 표시).

| 계층 | 모델 | GPU | Ollama 인스턴스 |
|---|---|---|---|
| 주력 | `translategemma:12b` | RTX 3090 | 작업 "Talkverse Ollama (3090 → TaxQA)" `D:\ollama_serve_3090.ps1`, 127.0.0.1:11435, 모델 `C:\ollama3090\models`, keep_alive 3m (TaxQA 와 공용) |
| 백업 | `translategemma:4b` | RTX 2060 | 작업 "Talkverse Ollama (2060)" `D:\ollama_serve.ps1`, 127.0.0.1:11434, 모델 `D:\ollama\models` |

- 3090 은 vLLM 이 ~20GB 를 잡고 있어 12B(8.1GB+KV)가 들어가려면 `D:\serve_vlm.sh` 의
  `--gpu-memory-utilization` 을 낮춰야 한다(사용자). 그 전엔 12B 가 못 떠서 4B 백업이 답한다.
- 두 인스턴스는 localhost 바인딩 → Tailscale 기기(S25 포함)에서 쓰려면 PC 관리자 PowerShell 로
  `translate_tailnet.ps1`(이 폴더, `D:\` 로 복사) 1회 실행: Tailscale IP 에만 portproxy + 방화벽(100.64.0.0/10).

```bash
flutter run -d R3CY20HDN2K \
  --dart-define=TRANSLATE_BACKEND=gemma \
  --dart-define=TRANSLATE_ENDPOINT=http://100.127.143.37:11435/v1/chat/completions \
  --dart-define=TRANSLATE_FALLBACK_ENDPOINT=http://100.127.143.37:11434/v1/chat/completions
```
