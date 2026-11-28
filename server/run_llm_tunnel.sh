#!/bin/zsh
# Chatlish LLM 터널(chatlish-llm, 공개 호스트 없음 — Worker 의 VPC 서비스 바인딩으로만 들어온다).
# 토큰은 wrangler 가 로그인 세션으로 받아 cloudflared 에 넘긴다(파일에 남기지 않음).
export PATH=/opt/homebrew/bin:/usr/bin:/bin
cd ~/talkverse-uk
exec npx wrangler tunnel run 31996859-d49e-46c9-a818-709a536b8f47
