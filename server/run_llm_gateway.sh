#!/bin/zsh
# Chatlish LLM 게이트웨이 실행 — 키는 Doppler 에서 환경변수로만 주입(파일·로그에 남기지 않음).
export PATH=/opt/homebrew/bin:/usr/bin:/bin
# 2026-11-27: 4096 맞춤을 뺐다 — M4 쪽 작업이 gemma4:31b 를 /v1/chat/completions(서버 기본값 8192)로 3~4분씩 부르고 있어,
# 우리가 4096 을 보내면 서로 모델을 다시 올리며 대화가 통째로 멈췄다(10:42~). 지금은 서버 기본값 8192 에 맞춘다.
# 다시 4096 으로 맞춰야 하면: export LLM_CTX=4096
# 2026-11-28: TaxQA 학습(약 26GB, 사용자 "taxqa가 우선")에 GB10 메모리를 내주려고 27B 를 내리고 번역을 12B 하나로 돌린다.
# 학습이 끝나면 아래 한 줄을 지우고 게이트웨이를 다시 띄우면 정확한 번역이 27B 로 돌아온다.
export TR_MODEL=translategemma:12b
cd "$(dirname "$0")"
exec doppler run -p keys -c prd --no-check-version --only-secrets CHATLISH_LLM_KEY -- /usr/bin/python3 llm_gateway.py
