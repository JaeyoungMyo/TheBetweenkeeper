#!/usr/bin/env bash
# 테스트 러너의 허위 통과 방지 확인. 저장소 루트에서: tools/tests/runner_error_test.sh
# 1) 스크립트 오류로 끊긴 테스트 · 안쪽 함수의 스크립트 오류 · 일반 실패를 FAIL 로 적고 종료 코드 1
# 2) 고른 이름에 맞는 테스트가 하나도 없으면 종료 코드 2
set -uo pipefail
cd "$(dirname "$0")/../.."
bad=0
check() { if [ "$2" = "$3" ]; then echo "PASS $1"; else echo "FAIL $1: 기대 $2 실제 $3"; bad=1; fi; }
out="$(RUNNER_SELFCHECK=1 tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd 2>&1)"
check "종료 코드" 1 "$?"
check "요약" "tests=5 failed=3" "$(grep -o 'tests=.*' <<<"$out")"
check "FAIL 로 적은 테스트" "test_b test_c test_d" "$(grep '^FAIL' <<<"$out" | grep -o '::test_.' | tr -d : | sort | xargs)"
out="$(TEST_ONLY=no_such_test_file tools/isolated_run.sh godot --headless --path . -s res://tests/run_tests.gd 2>&1)"
check "대상 없음 종료 코드" 2 "$?"
exit "$bad"
