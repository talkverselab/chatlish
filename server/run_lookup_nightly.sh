#!/bin/zsh
# 챗리쉬 룩업 새벽 작업 — 대기열 판별(주력 모델) → 검수(모델 지정 시) → 통계. launchd com.talkverse.chatlish-lookup (매일 03:40).
export PATH=/usr/bin:/bin
export LLM_CTX=4096  # TaxQA 양보 중(2026-11-26) — 게이트웨이와 같이 되돌린다
cd "$(dirname "$0")"
echo "== $(date '+%Y-%m-%d %H:%M:%S')"
exec /usr/bin/python3 lookup.py nightly
