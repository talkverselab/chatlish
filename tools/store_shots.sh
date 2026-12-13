#!/bin/bash
# 스토어·홈페이지용 화면 찍기: tools/store_shots.sh <시뮬레이터 UDID> <모국어 코드> <학습 언어 코드> <결과 폴더>
# 예) tools/store_shots.sh $UDID es-mx en ~/chatlish-data/store_shots/v59/iphone/es
# 접는 아이폰(iPhone Duo)은 화면이 둘이라 SHOT_DISPLAY=3(펼친 안쪽 화면)·1(바깥 화면)을 줘야 찍힌다.
export PATH=/opt/homebrew/bin:$PATH
U=$1; NAT=$2; TGT=$3; OUT=$4; REQ=$(mktemp -d)
mkdir -p "$OUT"; rm -f "$OUT"/*.png
xcrun simctl boot $U 2>/dev/null; xcrun simctl bootstatus $U -b >/dev/null
xcrun simctl status_bar $U override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3
xcrun simctl uninstall $U com.talkverse.chatlish 2>/dev/null
( while [ ! -f $REQ/.done ]; do for f in $REQ/*; do [ -f "$f" ] || continue; n=$(basename "$f"); xcrun simctl io $U screenshot ${SHOT_DISPLAY:+--display=$SHOT_DISPLAY} "$OUT/$n.png" >/dev/null 2>&1; rm -f "$f"; done; perl -e 'select(undef,undef,undef,0.3)'; done ) &
cd "$(dirname "$0")/.." && flutter test integration_test/store_shots_test.dart -d $U --dart-define=SHOT_REQ=$REQ --dart-define=SHOT_NATIVE=$NAT --dart-define=SHOT_TARGET=$TGT --dart-define=CHAT_BACKEND=claude --dart-define=CHAT_ENDPOINT=https://talkverse.uk/api --dart-define=TRANSLATE_BACKEND=gemma ${SHOT_EXTRA:-} > "${SHOT_LOG:-/dev/null}" 2>&1; grep -E "NOTE|passed|failed" "${SHOT_LOG:-/dev/null}" | tail -14
touch $REQ/.done; echo "$NAT: $(ls "$OUT" | wc -l) shots"
