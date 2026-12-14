#!/usr/bin/env bash
# 마무리 (CLAUDE.md master 합치기 규칙). 저장소 루트에서: tools/ship.sh "커밋 메시지"
# master 받기 → 전체 테스트 (실패하면 멈춤) → TEST.md · aidlc-state.md 테스트 수 갱신 → 커밋 (Co-Authored-By 줄 자동) →
# 작업 브랜치 push → master fast-forward push. audit.md 기록은 먼저 직접 붙여 둔다.
set -euo pipefail
cd "$(dirname "$0")/.."
msg="${1:?커밋 메시지를 준다}"
branch="$(git rev-parse --abbrev-ref HEAD)"
log="$(mktemp)"
git fetch -q origin master
git merge -q --no-edit origin/master
# 코드 · 데이터 변경이 없으면 (audit.md 같은 문서만) 테스트를 건너뛴다 (2026-12-10 사용자 요청)
code_changed="$( { git diff --name-only origin/master...HEAD; git diff --name-only HEAD; git ls-files -o --exclude-standard; } | grep -vE '\.(md|txt|sh|png|ps1)$' || true)"
if [ -z "$code_changed" ]; then
  echo "코드 변경 없음: 테스트 건너뜀"
  git add -A
  git diff --cached --quiet || git commit -q -m "$msg" -m "Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>"
  for i in 1 2 3 4; do git push -q -u origin "$branch" && break || sleep $((2 ** i)); done
  git fetch -q origin master; git merge -q --no-edit origin/master; git push -q origin HEAD:master
  echo "완료: $(git log --oneline -1) → $branch, master"; exit 0
fi
# 검증 게이트: 일반 회귀 → 저장 안전 → 프로세스 재시작. 종료 코드 · 요약 · 오류 줄을 모두 보고 실패면 멈춘다 (push 안 함)
if ! total_line="$(tools/verify_all.sh 2>&1)"; then echo "$total_line"; echo "검증 실패: 커밋 · push 하지 않음"; exit 1; fi
echo "$total_line"
total="$(echo "$total_line" | grep -o 'PBT seed=[0-9]* tests=[0-9]*' | grep -o 'tests=[0-9]*' | cut -d= -f2 | tail -1)"
[ -n "$total" ] || { echo "일반 회귀 개수를 못 읽음: 커밋 · push 하지 않음"; exit 1; }
sed -i -E "s/\*\*[0-9]+개 통과, failed=0/**${total}개 통과, failed=0/" TEST.md
sed -i -E "s/자동 테스트 [0-9]+개 통과/자동 테스트 ${total}개 통과/" aidlc-docs/aidlc-state.md
git add -A
if git diff --cached --quiet; then echo "커밋할 변경 없음"; else
  git commit -q -m "$msg" -m "Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>"
fi
for i in 1 2 3 4; do git push -q -u origin "$branch" && break || sleep $((2 ** i)); done
git fetch -q origin master
git merge -q --no-edit origin/master
git push -q origin HEAD:master
echo "완료: $(git log --oneline -1) → $branch, master"
