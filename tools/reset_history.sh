#!/bin/zsh
# 저장소 과거 이력을 지우고 지금 상태 한 커밋으로 다시 시작한다(2026-11-29 사용자 "비공개 저장소라도 다 지워요").
# 과거 커밋에 제3자 교재 자료·출처 미확인 문항·책 제목이 남아 있어서다. 되돌릴 수 없다. 사용자가 직접 실행: ! bash ~/talkverse-m/app/tools/reset_history.sh
set -e
cd ~/talkverse-m/app
[ -z "$(git status --porcelain)" ] || { echo "커밋하지 않은 변경이 있습니다 — 먼저 커밋하세요"; exit 1; }
git checkout -q --orphan clean
git add -A .
git commit -qm "Chatlish app — history restarted 2026-11-29 (earlier commits removed to drop third-party material and book titles)"
git branch -M clean main
git push --force origin main
git reflog expire --expire=now --all && git gc -q --prune=now
echo "끝 — 커밋 수: $(git rev-list --count HEAD)"
