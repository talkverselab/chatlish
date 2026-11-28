#!/bin/bash
# GB10 에서 실행: 이미지 빌드 → 컨테이너 chatlish-face (재부팅 뒤 자동 시작). 모델 두 개(합 38MB)는 이 폴더에 같이 둔다.
set -e
cd ~/chatlish-face
docker build -q -t chatlish-face:1 .
docker rm -f chatlish-face 2>/dev/null || true
docker run -d --name chatlish-face --restart unless-stopped --network host chatlish-face:1
