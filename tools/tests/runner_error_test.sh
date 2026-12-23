#!/usr/bin/env bash
# 테스트 러너의 허위 통과 방지 확인. 저장소 루트에서: tools/tests/runner_error_test.sh
# 1) 스크립트 오류로 끊긴 테스트 · 안쪽 함수의 스크립트 오류 · 일반 실패를 FAIL 로 적고 종료 코드 1
# 2) 테스트 사이의 오류는 다음 테스트의 FAIL, 마지막 테스트 뒤의 오류 (정리 · 예약된 호출) 는 outside_errors 로 적고 종료 코드 1
# 3) 고른 이름에 맞는 테스트가 하나도 없으면 종료 코드 2
# 4) 정상 실행은 종료 코드 0. 어느 경우든 최종 요약은 한 번만, 판정 오류 줄 뒤에 나온다
set -uo pipefail
cd "$(dirname "$0")/../.."
bad=0
logs="$(mktemp -d)"
trap 'rm -rf -- "$logs"' EXIT
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: 기대 $2 실제 $3"; bad=1; fi; }
# run <이름> <환경 변수>: 결과는 $logs/<이름>.log · .code
run() { env -u TEST_ONLY -u TEST_CATEGORY -u TEST_ORDER -u RUNNER_SELFCHECK "$2" tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd >"$logs/$1.log" 2>&1; echo $? >"$logs/$1.code"; }
# verify <이름> <종료 코드> <요약>: 요약은 줄 끝까지 정확히 같고 한 번만 나와야 한다
verify() {
  check "$1 종료 코드" "$2" "$(cat "$logs/$1.code")"
  check "$1 요약 (1회)" "$3" "$(grep -o 'tests=[0-9].*' "$logs/$1.log")"
}
run normal TEST_ONLY=unit/test_quest_rules.gd &
run errors RUNNER_SELFCHECK=1 &
run between RUNNER_SELFCHECK=between &
wait
run late RUNNER_SELFCHECK=late &
run deferred RUNNER_SELFCHECK=deferred &
run none TEST_ONLY=no_such_test_file &
wait
check "normal 종료 코드" 0 "$(cat "$logs/normal.code")"
check "normal 요약 (1회)" 1 "$(grep -cE '^PBT seed=[0-9]+ tests=[1-9][0-9]* failed=0 outside_errors=0 result=PASS$' "$logs/normal.log")"
verify errors 1 "tests=5 failed=3 outside_errors=0 result=FAIL"
check "errors FAIL 로 적은 테스트" "test_b test_c test_d" "$(grep '^FAIL' "$logs/errors.log" | grep -o '::test_.' | tr -d : | sort | xargs)"
verify between 1 "tests=3 failed=1 outside_errors=0 result=FAIL"
check "between FAIL 로 적은 테스트" "test_b" "$(grep '^FAIL' "$logs/between.log" | grep -o '::test_.' | tr -d : | xargs)"
verify late 1 "tests=3 failed=0 outside_errors=1 result=FAIL"
check "late 요약이 오류 줄 뒤" "ERROR PBT" "$(grep -oE '^ERROR: script errors outside|^PBT' "$logs/late.log" | cut -d: -f1 | xargs)"
verify deferred 1 "tests=2 failed=0 outside_errors=1 result=FAIL"
verify none 2 "tests=0 failed=0 outside_errors=0 result=NO_TESTS"
exit "$bad"
