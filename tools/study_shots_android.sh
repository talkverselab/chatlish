#!/bin/bash
# 새 학습 화면(처방 문제·준비 카드·일기) 점검: tools/study_shots_android.sh <AVD> <결과 폴더>. 에뮬레이터를 켜고 끝나면 끈다.
export PATH=/opt/homebrew/bin:$PATH ANDROID_HOME=~/Library/Android/sdk
ADB=$ANDROID_HOME/platform-tools/adb; AVD=$1; OUT=$2; PKG=com.talkverse.chatlish; PORT=${EMU_PORT:-5620}; D=emulator-$PORT
mkdir -p "$OUT"; STOP=$(mktemp)
$ANDROID_HOME/emulator/emulator -avd $AVD -port $PORT -no-window -no-audio -no-snapshot -no-boot-anim -gpu swiftshader_indirect >"$OUT/emulator.log" 2>&1 &
EPID=$!
$ADB -s $D wait-for-device; until [ "$($ADB -s $D shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do perl -e 'sleep 2'; done
( while [ -f $STOP ]; do for n in $($ADB -s $D shell run-as $PKG ls cache/req 2>/dev/null | tr -d '\r'); do $ADB -s $D exec-out screencap -p | perl -0777 -pe 's/^.*?(?=\x89PNG)//s' > "$OUT/$n.png"; $ADB -s $D shell run-as $PKG rm cache/req/$n; done; perl -e 'select(undef,undef,undef,0.3)'; done ) &
cd "$(dirname "$0")/.." && flutter test integration_test/study_screens_test.dart -d $D --dart-define=SHOT_REQ=/data/data/$PKG/cache/req --dart-define=CHAT_BACKEND=claude --dart-define=CHAT_ENDPOINT=https://talkverse.uk/api --dart-define=TRANSLATE_BACKEND=gemma > "$OUT/test.log" 2>&1
rm -f $STOP; $ADB -s $D emu kill >/dev/null 2>&1; wait $EPID 2>/dev/null
grep -E "NOTE|passed|failed|EXCEPTION|overflowed|not found" "$OUT/test.log" | sort -u | tail -40
