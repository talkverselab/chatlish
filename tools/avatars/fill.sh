#!/bin/zsh
# 얼굴 사진이 아직 없는 AI 친구·코치를 채운다 — 2026-12-01 사용자 "배경화면으로 하고 db가 채워지면 자동으로 채워지게 스크립트를 짜".
# 사진이 없는 봇은 앱이 풍경 그림으로 보여 주고(BotAvatar), 이 스크립트가 받은 사진을 서버에 올리면 앱 업데이트 없이 사진으로 바뀐다.
# launchd com.talkverse.chatlish-avatars 가 2시간마다 부른다. Grok 한도가 없으면 바로 끝나고, 전부 채워지면 스스로 launchd 에서 내린다.
# 손으로: zsh tools/avatars/fill.sh   · 로그 ~/logs/chatlish-avatars.log   · 끄기: launchctl bootout gui/501/com.talkverse.chatlish-avatars
export PATH=/opt/homebrew/bin:/usr/bin:/bin:/usr/sbin:/sbin
cd ~/talkverse-m/app || exit 1
RAW=~/chatlish-data/avatars/raw; LOCK=/tmp/chatlish-avatars.lock
mkdir "$LOCK" 2>/dev/null || { [ -n "$(find "$LOCK" -mmin +600 2>/dev/null)" ] && rmdir "$LOCK" && mkdir "$LOCK" || exit 0; }
trap 'rmdir "$LOCK" 2>/dev/null' EXIT
missing() { python3 -c "
import json,os
b=json.load(open('assets/data/personas.json'))
print(sum(1 for x in b if not os.path.exists(os.path.expanduser('$RAW/%s.jpg'%x['id']))))"; }
m0=$(missing); echo "$(date '+%m-%d %H:%M') fill 시작 · 남은 $m0 장"
if [ "$m0" -eq 0 ]; then
  bash tools/avatars/publish.sh; echo "전부 채움 — 자동 채우기를 내린다"
  launchctl bootout gui/$(id -u)/com.talkverse.chatlish-avatars 2>/dev/null; exit 0
fi
# Grok 용 크롬(9244, 이 세션 전용 프로필)이 꺼져 있으면 켠다. 끄지는 않는다.
if ! curl -s -m 3 http://127.0.0.1:9244/json/version >/dev/null; then
  open -na "Google Chrome" --args --remote-debugging-port=9244 --user-data-dir=$HOME/chrome-grok-chatlish https://grok.com/imagine; sleep 15
fi
sets=("coach en" "ja zh ko tw" "${(@f)$(cat ~/chatlish-data/avatars/sets.txt)}")
for set in "${sets[@]}"; do
  python3 tools/avatars/gen_faces.py ${=set} | tee /tmp/chatlish-avatars.last
  bash tools/avatars/publish.sh
  grep -q "한도 소진" /tmp/chatlish-avatars.last && break      # 한도가 없으면 나머지 묶음은 다음 차례에
done
echo "$(date '+%m-%d %H:%M') fill 끝 · 남은 $(missing) 장"
