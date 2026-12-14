#!/usr/bin/env bash
# 검증 게이트 (ship.sh 가 호출). 저장소 루트에서: tools/verify_all.sh
# 단계: 일반 회귀 → 저장 안전 러너 → 프로세스 재실행 검증. 각 단계는 실제 종료 코드로 판정한다.
# 실패 조건: 종료 코드 != 0 · 요약 줄 없음 · failed != 0 · SCRIPT ERROR · LOAD FAIL · PROBE_FAIL.
# 성공 요약이 있어도 종료 코드가 0 이 아니면 실패다. 앞 단계가 실패하면 뒤 단계는 실행하지 않는다.
# GODOT_BIN 으로 다른 실행 파일을 줄 수 있다 (검증 스크립트 자체 테스트용 가짜 godot).
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT_BIN:-godot}"
TIMEOUT_SEC="${VERIFY_TIMEOUT:-900}"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# 실행마다 임시 HOME/XDG 를 준다 (실제 사용자 저장 경로를 건드리지 않는다). 절대 경로 격리 확인은 러너가 한다.
isolated() {
  local home="$1"; shift
  mkdir -p "$home/data" "$home/config"
  env XDG_DATA_HOME="$home/data" XDG_CONFIG_HOME="$home/config" HOME="$home" "$@"
}

# 단계 실행: 로그 파일 · 종료 코드 · 요약 줄을 모두 검사한다. 실패면 1 을 돌려준다.
run_stage() {
  local name="$1" pattern="$2"; shift 2
  local log="$work/$name.log" home="$work/$name-home" code line
  isolated "$home" timeout "$TIMEOUT_SEC" "$@" >"$log" 2>&1
  code=$?
  line="$(grep -o "$pattern" "$log" | tail -1 || true)"
  echo "[$name] 종료 코드=$code 요약=${line:-없음}"
  if [ "$code" -ne 0 ]; then echo "[$name] 실패: 종료 코드 $code"; grep -n "FAIL\|SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL" "$log" | head -20; return 1; fi
  if [ -z "$line" ]; then echo "[$name] 실패: 요약 줄 없음"; tail -20 "$log"; return 1; fi
  if grep -q "SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL" "$log"; then echo "[$name] 실패: 오류 줄"; grep -n "SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL" "$log" | head -20; return 1; fi
  local failed; failed="$(echo "$line" | grep -o 'failed=[0-9]*' | cut -d= -f2)"
  if [ "$failed" != "0" ]; then echo "[$name] 실패: failed=$failed"; return 1; fi
  echo "$line" >"$work/$name.summary"
  return 0
}

# 프로세스 재실행: 같은 격리 디렉터리를 두 번째 별도 프로세스가 읽는다 (쓰기 후 재시작 시나리오)
restart_probe() {
  local dir="$work/restart"; mkdir -p "$dir"
  local mode log code
  for mode in tmp_prepare tmp_verify settle_prepare settle_verify post_prepare post_verify; do
    log="$work/probe-$mode.log"
    local target="$dir"
    case "$mode" in post_*) target="$work/restart-post"; mkdir -p "$target" ;; esac
    isolated "$work/probe-home" timeout "$TIMEOUT_SEC" "$GODOT" --headless --path . -s res://tests/save_safety/restart_probe.gd -- "$mode" "$target" >"$log" 2>&1
    code=$?
    echo "[probe:$mode] 종료 코드=$code"
    if [ "$code" -ne 0 ] || grep -q "PROBE_FAIL\|SCRIPT ERROR" "$log" || ! grep -q "PROBE_OK ${mode%_*}" "$log"; then
      echo "[probe:$mode] 실패"; grep -n "PROBE_FAIL\|SCRIPT ERROR" "$log" | head -5; return 1
    fi
  done
  return 0
}

if ! run_stage general "PBT seed=[0-9]* tests=[0-9]* failed=[0-9]*" "$GODOT" --headless --path . -s res://tests/run_tests.gd; then
  echo "VERIFY FAILED: 일반 회귀 단계에서 멈춤 (뒤 단계 실행 안 함)"; exit 1
fi
if ! run_stage save_safety "SAVE_SAFETY tests=[0-9]* failed=[0-9]*" "$GODOT" --headless --path . -s res://tests/save_safety/run_save_safety.gd; then
  echo "VERIFY FAILED: 저장 안전 단계에서 멈춤"; exit 1
fi
if ! restart_probe; then
  echo "VERIFY FAILED: 프로세스 재실행 단계에서 멈춤"; exit 1
fi
if ! run_stage scene_chain "PROBE_DONE tests=[0-9]* failed=[0-9]*" "$GODOT" --headless --path . -s res://tests/scene/chain_probe.gd; then
  echo "VERIFY FAILED: 실제 scene 체인 단계에서 멈춤"; exit 1
fi
echo "VERIFY OK: general=$(cat "$work/general.summary") | $(cat "$work/save_safety.summary") | probe=6 processes (tmp·정산 재시작·POST 재개) | scene_chain=$(cat "$work/scene_chain.summary" 2>/dev/null || echo none)"
exit 0
