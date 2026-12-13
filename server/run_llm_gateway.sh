#!/bin/zsh
# Chatlish LLM 게이트웨이 실행 — 키는 Doppler 에서 환경변수로만 주입(파일·로그에 남기지 않음).
export PATH=/opt/homebrew/bin:/usr/bin:/bin
# 2026-11-27: 4096 맞춤을 뺐다 — M4 쪽 작업이 gemma4:31b 를 /v1/chat/completions(서버 기본값 8192)로 3~4분씩 부르고 있어,
# 우리가 4096 을 보내면 서로 모델을 다시 올리며 대화가 통째로 멈췄다(10:42~). 지금은 서버 기본값 8192 에 맞춘다.
# 다시 4096 으로 맞춰야 하면: export LLM_CTX=4096
# GB10-OFF: 사용자 지시(2026-11-29 14:30, TaxQA 세션 경유) "챗리쉬는 10일 동안 아무것도 안 써" — 12-09 까지 GB10 미사용, 대화·번역은 2060 gemma3:4b → Haiku
export LLM_UPSTREAM=http://127.0.0.1:9
export LLM_BACKUP_UPSTREAM=http://127.0.0.1:9   # 2026-12-04 사용자 "2060에는 대화 보조 모델 gemma3:4b 지우자" — 2060 보조 없음(로컬이 없으면 Worker 가 Haiku 로)
export REPORT_TEACHER=1   # 2026-12-04 사용자: 만 장이 쌓일 때까지 리포트는 Sonnet, 젬마는 뒤에서 비교용(GB10 이 켜져 있을 때만)
# 기계 나누기(2026-12-03 준비, M5 Ultra 도착 뒤 켠다 — 지금은 전부 주석). 켜려면 주소를 넣고 주석을 풀어 게이트웨이 재시작:
#   export LLM_UPSTREAM=http://<M5 Tailscale 주소>:11434          # 대화·AI 추천 = M5
#   export LLM_SECOND_UPSTREAM=http://100.84.94.23:11434           # M5 가 답을 못 하면 GB10 이 대화도 받음
#   export TR_UPSTREAM=http://100.84.94.23:11434                   # 로컬 번역(예비) = GB10
#   export REPORT_UPSTREAMS="http://100.127.143.37:11435#1@4096,http://100.84.94.23:11434#4"   # 리포트 = 3090 + GB10, 덜 바쁜 쪽
#   export BACKEND_NAMES="<M5 주소>:11434=m5"
# 상태 보기: curl -s -H "Authorization: Bearer $CHATLISH_LLM_KEY" localhost:8791/v1/backends
cd "$(dirname "$0")"
exec doppler run -p keys -c prd --no-check-version --only-secrets CHATLISH_LLM_KEY,ANTHROPIC_API_KEY,ANTHROPIC_API_KEY_JHAHA,CHATLISH_ADMIN_KEY -- /usr/bin/python3 llm_gateway.py
