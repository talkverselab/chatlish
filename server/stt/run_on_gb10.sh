#!/bin/bash
# GB10 에서 실행: 이미지 빌드 → 컨테이너 chatlish-stt (재부팅 뒤 자동 시작). 모델은 ~/chatlish-stt/hf 에 받는다(약 3GB).
set -e
cd ~/chatlish-stt
docker build -q -t chatlish-stt:1 .
docker rm -f chatlish-stt 2>/dev/null || true
docker run -d --name chatlish-stt --restart unless-stopped --gpus all --network host \
  -v ~/chatlish-stt/hf:/root/.cache/huggingface -e HF_HUB_DISABLE_TELEMETRY=1 -e HF_HUB_DISABLE_XET=1 --ipc=host chatlish-stt:1
