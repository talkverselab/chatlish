#!/bin/bash
# 홈페이지용 언어별 앱 화면: 스토어 스크린샷(아이폰)에서 webp 444x994 로. tools/home_shots.sh  (있는 것은 건너뜀)
SRC=~/chatlish-data/store_shots/v59/iphone; DST=~/talkverse-uk/public/chatlish/shots
for d in $SRC/*/; do
  l=$(basename $d); [ "$l" = ko ] && continue
  [ "$(ls $d | wc -l)" -ge 12 ] || continue
  mkdir -p $DST/$l
  for pair in chat:04_friend_chat chat2:05_friend_chat_translation suggest:06_ai_suggestion coach:07_coach_lesson learn:02_learn friendsheet:03_friend_profile onb2:x1_onboarding_lang profile:09_profile report:xa_report cards:xb_cards chats:xc_chats friends:x3_onboarding_partner; do
    o=${pair%%:*}; s=${pair##*:}
    [ -f $d/$s.png ] && [ ! -f $DST/$l/$o.webp ] && cwebp -quiet -q 78 -crop 19 0 1281 2868 -resize 444 994 $d/$s.png -o $DST/$l/$o.webp
  done
done
echo $(ls -d $DST/*/ | wc -l) languages, $(du -sh $DST | cut -f1)
