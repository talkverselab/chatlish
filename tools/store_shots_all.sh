#!/bin/bash
# 21개 화면 언어 전부 찍기: tools/store_shots_all.sh <UDID> <기기 이름(iphone|ipad)> [앱 폴더]
# 학습 언어는 영어(영어 화면만 스페인어). 결과 ~/chatlish-data/store_shots/v59/<기기>/<화면 언어>/
U=$1; DEV=$2; APP=${3:-$(cd "$(dirname "$0")/.." && pwd)}
OUT=~/chatlish-data/store_shots/${SHOTS_DIR:-v59}/$DEV
for pair in en:en:es-mx ko:ko:en ja:ja:en zh:zh:en tw:tw:en es:es-mx:en pt:pt-br:en fr:fr-fr:en de:de:en it:it:en ru:ru:en pl:pl:en hu:hu:en el:el:en tr:tr:en ar:ar-eg:en fa:fa:en hi:hi:en id:id:en vi:vi:en th:th:en fil:fil:en; do
  IFS=: read ui nat tgt <<< "$pair"
  [ "$(ls $OUT/$ui 2>/dev/null | wc -l)" -ge 12 ] && { echo "$ui: skip"; continue; }
  "$APP/tools/store_shots.sh" $U $nat $tgt $OUT/$ui 2>&1 | tail -4
done
echo ALLDONE $DEV
