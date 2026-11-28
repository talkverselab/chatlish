#!/bin/bash
# 플레이 스토어용 AAB: 정식 업로드 키로 서명, 시험용 Pro 전환(TEST_UPGRADE) 없음. 결과는 PC OneDrive 에도 백업.
#   bash tools/android_release.sh
# 키 = M6 ~/.android/chatlish-upload.jks (없으면 Doppler SIGNKEY_CHATLISH_UPLOAD_B64 를 base64 -d 로 복원), 비밀번호는 Doppler 에서 환경변수로만.
set -euo pipefail
cd "$(cd "$(dirname "$0")/.." && pwd)"
export PATH=/opt/homebrew/bin:$PATH
KS=~/.android/chatlish-upload.jks
[ -f "$KS" ] || doppler secrets get SIGNKEY_CHATLISH_UPLOAD_B64 -p keys -c prd --plain --no-check-version | base64 -d > "$KS"
doppler run -p keys -c prd --no-check-version --only-secrets CHATLISH_UPLOAD_KEY_PASSWORD -- \
  flutter build appbundle --release --dart-define=TRANSLATE_BACKEND=gemma \
    --dart-define=TRANSLATE_ENDPOINT=http://100.84.94.23:11434/v1/chat/completions \
    --dart-define=TRANSLATE_FALLBACK_ENDPOINT=http://100.127.143.37:11434/v1/chat/completions \
    --dart-define=CHAT_BACKEND=claude --dart-define=CHAT_ENDPOINT=https://talkverse.uk/api
AAB=build/app/outputs/bundle/release/app-release.aab
VER="$(grep '^version:' pubspec.yaml | awk '{print $2}')"
ssh pc "powershell -NoProfile -Command \"New-Item -ItemType Directory -Force -Path 'D:\\OneDrive\\app project\\talkverse\\aab' | Out-Null\""
scp -q "$AAB" "pc:D:/OneDrive/app project/talkverse/aab/chatlish_${VER}.aab"
echo "AAB: $AAB  (백업: OneDrive/app project/talkverse/aab/chatlish_${VER}.aab)"
