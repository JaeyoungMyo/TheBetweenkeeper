#!/usr/bin/env bash
# 마무리 스크립트 (저장소 루트에서 실행).
#   tools/ship.sh "커밋 메시지"           개발 모드: 최신 master 반영 → 일반 테스트 → 커밋 → 작업 브랜치 push. master 는 건드리지 않는다.
#   tools/ship.sh --master "커밋 메시지"  최종 master 병합: 최신 master 반영 → verify_all.sh 전체 → 검증 SHA 기록 → master fast-forward push
# 검증 명령은 스크립트에 고정돼 있다. 환경 변수로 바꿀 수 없다. 전체 검증이 실패하면 병합하지 않는다.
# 검증 중 master 가 바뀌거나 검증 뒤 실행 코드가 바뀌면 최신을 받아 재검증한다 (최대 3회). 강제 push 옵션은 없다.
set -euo pipefail
cd "$(dirname "$0")/.."

mode=dev
if [ "${1:-}" = "--master" ]; then mode=master; shift; fi
msg="${1:?커밋 메시지를 준다}"
TEST_CMD="tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd"
VERIFY_CMD="tools/verify_all.sh"
TRAILER="Co-Authored-By: Claude Haiku 5.5 <noreply@anthropic.com>"
branch="$(git rev-parse --abbrev-ref HEAD)"
[ "$branch" != "master" ] || { echo "master 에서 직접 실행하지 않는다: 작업 브랜치에서 실행"; exit 1; }

fail() { echo "$1"; echo "중단: master 에 반영하지 않음"; exit 1; }

# 변경을 한 커밋으로 묶는다 ($1 제목, $2 선택 본문). 변경이 없으면 아무것도 하지 않는다
commit_all() {
  git add -A
  git diff --cached --quiet && return 0
  if [ -n "${2:-}" ]; then git commit -q -m "$1" -m "$2" -m "$TRAILER"; else git commit -q -m "$1" -m "$TRAILER"; fi
}

push_branch() {
  local i
  for i in 1 2 3 4; do git push -q -u origin "$branch" && return 0 || sleep $((2 ** i)); done
  return 1
}

# 테스트 출력에서 "PBT seed=.. tests=N failed=M" 의 마지막 줄
count_line() { echo "$1" | grep -o 'PBT seed=[0-9]* tests=[0-9]* failed=[0-9]*' | tail -1 || true; }

# TEST.md · aidlc-state.md 의 테스트 수 갱신
update_counts() {
  sed -i -E "s/\*\*[0-9]+개 통과, failed=0/**${1}개 통과, failed=0/" TEST.md
  sed -i -E "s/자동 테스트 [0-9]+개 통과/자동 테스트 ${1}개 통과/" aidlc-docs/aidlc-state.md
}

# 코드 · 데이터 변경이 있는지 (문서 · 스크립트 · 이미지만 바뀌었으면 false)
has_code_change() {
  { git diff --name-only "$1" HEAD; git diff --name-only HEAD; git ls-files -o --exclude-standard; } \
    | grep -vE '\.(md|txt|sh|png|ps1)$' | grep -q .
}

if [ "$mode" = dev ]; then
  git fetch -q origin master
  git merge -q --no-edit origin/master || fail "master 병합 충돌: 임의로 덮어쓰지 않는다"
  if has_code_change origin/master; then
    out="$(bash -c "$TEST_CMD" 2>&1)" || { echo "$out" | tail -40; fail "일반 테스트 실패"; }
    line="$(count_line "$out")"
    [ -n "$line" ] || fail "테스트 요약 줄 없음"
    echo "$line" | grep -q 'failed=0$' || fail "일반 테스트 failed != 0: $line"
    update_counts "$(echo "$line" | grep -o 'tests=[0-9]*' | cut -d= -f2)"
    echo "일반 테스트: $line"
  else
    echo "코드 변경 없음: 테스트 건너뜀"
  fi
  commit_all "$msg"
  push_branch || fail "작업 브랜치 push 실패"
  echo "완료(개발): $(git rev-parse --short HEAD) → $branch (master 미변경)"
  exit 0
fi

# ---- 최종 master 병합 ----
for attempt in 1 2 3; do
  git fetch -q origin master
  git merge -q --no-edit origin/master || fail "master 병합 충돌: 검증하지 않고 멈춘다"
  commit_all "$msg"
  verified="$(git rev-parse HEAD)"
  echo "[$attempt/3] 검증 대상 SHA: $verified"

  # 종료 코드 0 과 성공 줄 (VERIFY OK) 이 함께 있어야 통과. 단계별 실패 판정은 verify_all.sh 가 한다
  if ! out="$(bash -c "$VERIFY_CMD" 2>&1)"; then echo "$out" | tail -60; fail "전체 검증 실패 (종료 코드 비정상)"; fi
  echo "$out" | grep -q '^VERIFY OK' || { echo "$out" | tail -20; fail "VERIFY OK 줄 없음"; }
  line="$(count_line "$out")"
  [ -n "$line" ] || fail "일반 회귀 요약 줄 없음"
  update_counts "$(echo "$line" | grep -o 'tests=[0-9]*' | cut -d= -f2)"
  commit_all "$msg (검증 기록 갱신)" "검증 SHA: $verified"

  git fetch -q origin master
  if ! git merge-base --is-ancestor origin/master HEAD; then
    echo "검증 중 master 가 바뀜: 최신 master 를 받아 재검증 ($attempt/3)"
    continue
  fi
  # 검증 뒤 추가된 변경은 기록 문서 (TEST.md · aidlc-state.md) 뿐이어야 한다. 실행 코드가 바뀌었으면 재검증
  bad="$(git diff --name-only "$verified" HEAD | grep -vxE 'TEST.md|aidlc-docs/aidlc-state.md' || true)"
  if [ -n "$bad" ]; then
    echo "검증 뒤 실행 코드 변경 ($bad): 재검증 ($attempt/3)"
    continue
  fi

  push_branch || fail "작업 브랜치 push 실패"
  git push -q origin HEAD:master || fail "master push 거부 (fast-forward 아님): 다시 실행"
  echo "완료(master): 검증 SHA $verified → 병합 SHA $(git rev-parse HEAD)"
  exit 0
done
fail "3회 연속 재검증해도 통과하지 못해 병합 중단"
