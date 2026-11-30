#!/bin/bash
# 받은 얼굴 사진(~/chatlish-data/avatars/raw/<id>.jpg)을 256px 로 줄여 talkverse.uk/chatlish/avatars/ 에 올린다. 새로 생긴 것과 다시 받아 더 새로워진 것만.
set -euo pipefail
SRC=~/chatlish-data/avatars/raw; DST=~/talkverse-uk/public/chatlish/avatars
mkdir -p "$DST"; n=0
for f in "$SRC"/*.jpg; do
  b=$(basename "$f"); [ -f "$DST/$b" ] && [ ! "$f" -nt "$DST/$b" ] && continue
  sips -s format jpeg -s formatOptions 72 -Z 256 "$f" --out "$DST/$b" >/dev/null 2>&1 && n=$((n+1))
done
echo "새로 올릴 사진 $n 장, 합계 $(ls "$DST" | wc -l | tr -d ' ') 장, $(du -sh "$DST" | cut -f1)"
[ "$n" -gt 0 ] || exit 0
cd ~/talkverse-uk && git pull --rebase --autostash -q && git add public/chatlish/avatars && git commit -q -m "Chatlish: AI persona portraits (+$n)" && git push -q && npx wrangler deploy 2>&1 | tail -1 && npx wrangler deploy -c wrangler.chatlish.jsonc 2>&1 | tail -1   # 홈페이지(chatlish.talkverse.uk)도 같은 사진을 쓴다
