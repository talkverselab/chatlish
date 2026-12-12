#!/bin/bash
# 안드로이드 에뮬레이터에서 화면 찍기: tools/store_shots_android.sh <AVD 이름> <모국어 코드> <학습 언어 코드> <결과 폴더>
# 예) tools/store_shots_android.sh cl_phone ko en ~/chatlish-data/store_shots/review/android_phone
# 접는 기기는 screencap 출력 앞에 경고 글이 붙어 PNG 머리 앞을 잘라 낸다.
# 테스트가 앱 안 폴더(cache/req)에 "<이름>" 파일을 만들면 여기서 adb 로 찍고 지운다(디버그 빌드라 run-as 가능).
export PATH=/opt/homebrew/bin:$PATH ANDROID_HOME=~/Library/Android/sdk
ADB=$ANDROID_HOME/platform-tools/adb; AVD=$1; NAT=$2; TGT=$3; OUT=$4; PKG=com.talkverse.chatlish; PORT=${EMU_PORT:-5584}; D=emulator-$PORT
mkdir -p "$OUT"; rm -f "$OUT"/*.png; STOP=$(mktemp)
$ANDROID_HOME/emulator/emulator -avd $AVD -port $PORT -no-window -no-audio -no-snapshot -no-boot-anim -gpu swiftshader_indirect >/dev/null 2>&1 &
EPID=$!
$ADB -s $D wait-for-device; until [ "$($ADB -s $D shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ]; do perl -e 'sleep 2'; done
$ADB -s $D shell settings put global window_animation_scale 0; $ADB -s $D shell settings put global transition_animation_scale 0
$ADB -s $D shell settings put global sysui_demo_allowed 1
$ADB -s $D shell am broadcast -a com.android.systemui.demo -e command clock -e hhmm 0941 >/dev/null
$ADB -s $D uninstall $PKG >/dev/null 2>&1
( while [ -f $STOP ]; do for n in $($ADB -s $D shell run-as $PKG ls cache/req 2>/dev/null | tr -d '\r'); do $ADB -s $D exec-out screencap -p | perl -0777 -pe 's/^.*?(?=\x89PNG)//s' > "$OUT/$n.png"; $ADB -s $D shell run-as $PKG rm cache/req/$n; done; perl -e 'select(undef,undef,undef,0.4)'; done ) &
cd "$(dirname "$0")/.." && flutter test integration_test/store_shots_test.dart -d $D --dart-define=SHOT_REQ=/data/data/$PKG/cache/req --dart-define=SHOT_NATIVE=$NAT --dart-define=SHOT_TARGET=$TGT --dart-define=CHAT_BACKEND=claude --dart-define=CHAT_ENDPOINT=https://talkverse.uk/api --dart-define=TRANSLATE_BACKEND=gemma ${SHOT_EXTRA:-} 2>&1 | grep -E "NOTE|passed|failed|Error|error:|Expected|Actual" | tail -14
rm -f $STOP; $ADB -s $D emu kill >/dev/null 2>&1; wait $EPID 2>/dev/null
echo "$AVD: $(ls "$OUT" | wc -l) shots"
