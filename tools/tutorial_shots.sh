#!/bin/bash
# 기능 소개(튜토리얼) 그림 만들기: 스토어 화면 찍기 결과(아이폰)에서 네 장을 골라 줄여 assets/tutorial/<ko|en>/ 에 둔다.
#   tools/tutorial_shots.sh <ko 결과 폴더> <en 결과 폴더>
# 단추 자리(fx·fy)는 lib/screens/tutorial/tutorial_screen.dart 의 _pages — 화면 배치가 바뀌면 같이 고친다.
cd "$(dirname "$0")/.."
put() { # <결과 폴더> <ko|en>
  mkdir -p assets/tutorial/$2
  for p in "02_learn learn" "04_friend_chat chat" "05_friend_chat_translation translate" "03_friend_profile friend"; do
    sips -Z 1100 -s format jpeg -s formatOptions 72 "$1/${p% *}.png" --out "assets/tutorial/$2/${p#* }.jpg" >/dev/null
  done
}
put "$1" ko; put "$2" en; ls -la assets/tutorial/*/
