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
# 실행마다 임시 HOME/XDG 를 준다 (실제 사용자 저장 경로를 건드리지 않는다)
isolated() { local home; home="$(mktemp -d)"; mkdir -p "$home/data" "$home/config"; XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" HOME="$home" "$@"; }
echo "테스트 실행 중 (일반 회귀)..."
isolated timeout 900 godot --headless --path . -s res://tests/run_tests.gd >"$log" 2>&1 || true
line="$(grep -o 'tests=[0-9]* failed=[0-9]*' "$log" | tail -1 || true)"
if [ -z "$line" ]; then echo "테스트 결과를 못 읽음: $log"; tail -20 "$log"; exit 1; fi
total="${line#tests=}"; total="${total%% *}"; failed="${line##*failed=}"
if [ "$failed" != "0" ] || grep -q "SCRIPT ERROR" "$log"; then
  echo "테스트 실패 ($line) 또는 SCRIPT ERROR: $log"; grep -n "FAIL\|SCRIPT ERROR" "$log" | head -20; exit 1
fi
echo "일반 회귀 $total 개 통과"
# 저장 안전 전용 테스트: 공용 러너와 분리된 별도 프로세스 (중복 집계 없음). 필수 실행
ss_log="$(mktemp)"
echo "저장 안전 테스트 실행 중 (별도 프로세스)..."
isolated timeout 900 godot --headless --path . -s res://tests/save_safety/run_save_safety.gd >"$ss_log" 2>&1 || true
ss_line="$(grep -o 'SAVE_SAFETY tests=[0-9]* failed=[0-9]*' "$ss_log" | tail -1 || true)"
if [ -z "$ss_line" ]; then echo "저장 안전 결과를 못 읽음: $ss_log"; tail -20 "$ss_log"; exit 1; fi
ss_total="$(echo "$ss_line" | grep -o 'tests=[0-9]*' | cut -d= -f2)"; ss_failed="$(echo "$ss_line" | grep -o 'failed=[0-9]*' | cut -d= -f2)"
if [ "$ss_failed" != "0" ] || grep -q "SCRIPT ERROR\|LOAD FAIL" "$ss_log"; then
  echo "저장 안전 실패 ($ss_line): $ss_log"; grep -n "FAIL\|SCRIPT ERROR\|LOAD FAIL" "$ss_log" | head -20; exit 1
fi
echo "저장 안전 $ss_total 개 통과"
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
