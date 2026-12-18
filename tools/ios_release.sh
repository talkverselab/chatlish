#!/bin/bash
# iOS 배포: 맥에서 아카이브(서명 없음) → App Store 용 자동 서명 export → App Store Connect 업로드(Xcode 에 로그인된 Apple ID 사용)
#   → PC OneDrive(D:\OneDrive\app project\interval_camera\ios\)에 .ipa 백업. 코드를 push 할 때마다 실행.
#   bash tools/ios_release.sh [--no-build] [--no-upload]
# 전제: Xcode 에 Apple ID 로그인·팀 QP8QRMA9CC, App Store Connect 에 앱 레코드(번들 ID com.talkverse.chatlish) 존재.
set -euo pipefail
APP="talkverse"
PC="pc"  # ~/.ssh/config 별칭(Administrator@desktop-3ctm7d3)
TEAM="QP8QRMA9CC"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
export PATH=/opt/homebrew/bin:$PATH
ARCHIVE="build/ios/archive/Runner.xcarchive"
OUT="build/ios/ipa_appstore"

if [[ " $* " != *" --no-build "* ]]; then
  # 테스터·심사에 나가는 빌드라 TEST_UPGRADE(결제 없이 Pro 전환)는 넣지 않는다. 직접 시험할 때만: TEST_UPGRADE=1 bash tools/ios_release.sh
  flutter build ipa --release --no-codesign ${TEST_UPGRADE:+--dart-define=TEST_UPGRADE=true} --dart-define=TRANSLATE_BACKEND=gemma \
    --dart-define=CHAT_BACKEND=claude --dart-define=CHAT_ENDPOINT=https://talkverse.uk/api
fi
[ -d "$ARCHIVE" ] || { echo "아카이브 없음: $ARCHIVE" >&2; exit 1; }
# 푸시 알림 권한(2026-12-19): --no-codesign 으로 만든 보관본에는 권한(entitlements)이 없어 내보낸 앱에서 aps-environment 가 빠진다.
# 보관본의 앱에 임시 서명으로 권한을 심어 두면 내보낼 때 Xcode 가 배포용 값(production)으로 바꿔 서명한다.
codesign -f -s - --entitlements "$(dirname "$0")/ios_archive.entitlements" "$ARCHIVE/Products/Applications/Runner.app" >/dev/null 2>&1 \
  || { echo "보관본에 권한 심기 실패" >&2; exit 1; }

plist() {  # $1 = export|upload
  cat <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>$1</string>
  <key>signingStyle</key><string>automatic</string>
  <key>teamID</key><string>$TEAM</string>
  <key>uploadSymbols</key><true/>
</dict></plist>
P
}
plist export > build/ios/ExportOptions_export.plist
xcodebuild -exportArchive -allowProvisioningUpdates -archivePath "$ARCHIVE" \
  -exportOptionsPlist build/ios/ExportOptions_export.plist -exportPath "$OUT" 2>&1 | grep -E "error|EXPORT" || true
IPA="$(ls "$OUT"/*.ipa 2>/dev/null | head -1)"
[ -f "$IPA" ] || { echo "export 실패" >&2; exit 1; }

VER="$(grep '^version:' pubspec.yaml | awk '{print $2}')"
REV="$(git rev-parse --short HEAD)"
STAMP="$(TZ=Asia/Seoul date +%Y%m%d_%H%M)"
NAME="${APP}_${VER}_${STAMP}_${REV}_appstore.ipa"
ssh "$PC" "powershell -NoProfile -Command \"New-Item -ItemType Directory -Force -Path 'D:\\OneDrive\\app project\\$APP\\ios' | Out-Null\""
scp -q "$IPA" "$PC:D:/OneDrive/app project/$APP/ios/$NAME"
echo "백업 완료: OneDrive/app project/$APP/ios/$NAME"

if [[ " $* " != *" --no-upload "* ]]; then
  plist upload > build/ios/ExportOptions_upload.plist
  if xcodebuild -exportArchive -allowProvisioningUpdates -archivePath "$ARCHIVE" \
      -exportOptionsPlist build/ios/ExportOptions_upload.plist -exportPath build/ios/upload_log 2>&1 | grep -E "error|EXPORT|Upload"; then
    echo "App Store Connect 업로드 끝 — 처리(5~15분) 뒤 TestFlight 에 빌드가 나타난다."
  else
    echo "업로드 실패 — App Store Connect 에 앱 레코드(번들 ID com.talkverse.chatlish)가 있는지 확인. 상세: 최신 /var/folders/**/Runner_*.xcdistributionlogs/IDEDistribution.standard.log" >&2
    exit 1
  fi
fi
