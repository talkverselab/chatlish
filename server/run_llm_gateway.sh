#!/bin/zsh
# Chatlish LLM 게이트웨이 실행 — 키는 Doppler 에서 환경변수로만 주입(파일·로그에 남기지 않음).
export PATH=/opt/homebrew/bin:/usr/bin:/bin
# 2026-11-27: 4096 맞춤을 뺐다 — M4 쪽 작업이 gemma4:31b 를 /v1/chat/completions(서버 기본값 8192)로 3~4분씩 부르고 있어,
# 우리가 4096 을 보내면 서로 모델을 다시 올리며 대화가 통째로 멈췄다(10:42~). 지금은 서버 기본값 8192 에 맞춘다.
# 다시 4096 으로 맞춰야 하면: export LLM_CTX=4096
export TR_MODEL=translategemma:12b   # TaxQA 학습용으로 27B 를 내려 둠 — 사용자가 말하면 이 줄을 지운다
# GB10-OFF: 사용자 지시(2026-11-29 14:30, TaxQA 세션 경유) "챗리쉬는 10일 동안 아무것도 안 써" — 12-09 까지 GB10 미사용, 대화·번역은 2060 gemma3:4b → Haiku
export LLM_UPSTREAM=http://127.0.0.1:9
cd "$(dirname "$0")"
exec doppler run -p keys -c prd --no-check-version --only-secrets CHATLISH_LLM_KEY -- /usr/bin/python3 llm_gateway.py
