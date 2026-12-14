#!/usr/bin/env bash
# tools/verify_all.sh 종료 판정 검증 (실제 godot · 실제 push 없음). 저장소 루트에서: tests/tools/test_verify_gate.sh
# 가짜 godot 로 다섯 경우를 돌린다: 성공 요약 + 종료 7 은 실패, 실패 요약 + 종료 0 은 실패, 정상은 통과,
# 앞 단계 실패면 뒤 단계 (저장 안전 · 재시작) 는 실행되지 않는다, 요약 없음은 실패.
set -uo pipefail
cd "$(dirname "$0")/../.."
pass=0; fail=0
run_case() {  # 이름 · 기대 (ok|blocked) · 일반 모드 · 저장 안전 모드
  local name="$1" want="$2" g="$3" s="$4" log code
  log="$(mktemp)"
  MOCK_LOG="$log" MOCK_GENERAL="$g" MOCK_SS="$s" GODOT_BIN="$PWD/tests/tools/godot_mock.sh" tools/verify_all.sh >"$log.out" 2>&1
  code=$?
  local stages; stages="$(wc -l <"$log" | tr -d ' ')"
  local got=blocked; [ "$code" -eq 0 ] && got=ok
  if [ "$got" = "$want" ]; then pass=$((pass+1)); echo "PASS $name (exit=$code, 실행 단계=$stages)"
  else fail=$((fail+1)); echo "FAIL $name: 기대=$want 실제=$got (exit=$code)"; tail -5 "$log.out"; fi
  if [ "$name" = "earlier-stage-blocks-later" ] && [ "$stages" -ne 1 ]; then fail=$((fail+1)); echo "FAIL 뒤 단계가 실행됨 (실행 단계=$stages)"; fi
  rm -f "$log" "$log.out"
}
run_case "general-exit-7-with-success-summary-must-fail" blocked exit7 ok
run_case "save-safety-exit-7-with-success-summary-must-fail" blocked ok exit7
run_case "failure-summary-with-exit-0-must-fail" blocked fail ok
run_case "normal-success-passes" ok ok ok
run_case "earlier-stage-blocks-later" blocked fail ok
run_case "missing-summary-must-fail" blocked nosummary ok
echo "GATE_TESTS pass=$pass fail=$fail"
[ "$fail" -eq 0 ]
