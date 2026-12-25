#!/usr/bin/env bash
# 검증 게이트 (ship.sh 가 호출). 저장소 루트에서: tools/verify_all.sh
# 단계: 일반 회귀 → 저장 안전 러너 → 프로세스 재실행 검증 → scene 체인. 각 단계는 실제 종료 코드로 판정한다.
# 실패 조건: 종료 코드 != 0 · 요약 줄 없음 · failed != 0 · SCRIPT ERROR · LOAD FAIL · PROBE_FAIL · ISOLATION_FAIL · 정리 실패.
# 성공 요약이 있어도 종료 코드가 0 이 아니면 실패다. 앞 단계가 실패하면 뒤 단계는 실행하지 않는다.
# 격리: 단계마다 고유 루트 (tools/isolation_lib.sh). 재실행 검증 6 프로세스는 한 루트를 공유한다.
# 정리는 이 실행이 만든 루트만, 생성 시 보관한 토큰이 맞을 때만 지운다. 불일치는 남기고 실패로 보고한다.
# GODOT_BIN 으로 다른 실행 파일을 줄 수 있다 (검증 스크립트 자체 테스트용 가짜 godot).
# 요구: bash 4 이상 (연관 배열).
set -uo pipefail
cd "$(dirname "$0")/.."
. tools/isolation_lib.sh
GODOT="${GODOT_BIN:-godot}"
TIMEOUT_SEC="${VERIFY_TIMEOUT:-900}"
work="$(mktemp -d)"
ROOTS=()
declare -A ROOT_TOKEN=()
NEW_ROOT=""

# 새 루트를 만들고 NEW_ROOT 에 넣는다. 생성 토큰은 ROOT_TOKEN 에 보관한다 (명령 치환 금지: 전역이 사라진다)
new_root() {
  bk_make_root || return 1
  NEW_ROOT="$BK_ROOT"
  ROOTS+=("$NEW_ROOT")
  ROOT_TOKEN["$NEW_ROOT"]="$BK_CREATED_TOKEN"
}

# 이 실행이 만든 루트 목록 (정상 정리되면 목록에서 뺀다). 종료 시 남은 것만 정리를 시도한다
forget_root() {
  local keep=() r
  for r in "${ROOTS[@]+"${ROOTS[@]}"}"; do [ "$r" = "$1" ] || keep+=("$r"); done
  ROOTS=("${keep[@]+"${keep[@]}"}")
}
on_exit() {
  local r
  for r in "${ROOTS[@]+"${ROOTS[@]}"}"; do bk_cleanup "$r" "${ROOT_TOKEN[$r]:-}" || true; done
  rm -rf -- "$work"
}
trap on_exit EXIT

# 단계 실행: 로그 파일 · 종료 코드 · 요약 줄을 모두 검사한다. 실패면 1 을 돌려준다.
run_stage() {
  local name="$1" pattern="$2"; shift 2
  local log="$work/$name.log" root code line failed
  if ! new_root; then echo "[$name] 실패: 격리 루트 생성"; return 1; fi
  root="$NEW_ROOT"
  bk_run "$root" timeout "$TIMEOUT_SEC" "$@" >"$log" 2>&1
  code=$?
  if ! bk_cleanup "$root" "${ROOT_TOKEN[$root]}"; then echo "[$name] 실패: 정리 확인 실패 (루트 남김: $root)"; return 1; fi
  forget_root "$root"
  line="$(grep -o "$pattern" "$log" | tail -1 || true)"
  echo "[$name] 종료 코드=$code 요약=${line:-없음}"
  if [ "$code" -ne 0 ]; then echo "[$name] 실패: 종료 코드 $code"; grep -n "FAIL\|SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL\|ISOLATION_FAIL" "$log" | head -20; return 1; fi
  if [ -z "$line" ]; then echo "[$name] 실패: 요약 줄 없음"; tail -20 "$log"; return 1; fi
  if grep -q "SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL\|ISOLATION_FAIL" "$log"; then echo "[$name] 실패: 오류 줄"; grep -n "SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL\|ISOLATION_FAIL" "$log" | head -20; return 1; fi
  failed="$(echo "$line" | grep -o 'failed=[0-9]*' | cut -d= -f2)"
  if [ "$failed" != "0" ]; then echo "[$name] 실패: failed=$failed"; return 1; fi
  echo "$line" >"$work/$name.summary"
  return 0
}

# 프로세스 재실행: 같은 격리 루트를 두 번째 별도 프로세스가 읽는다 (쓰기 후 재시작 시나리오)
restart_probe() {
  local root dir="$work/restart" mode log code rc=0
  mkdir -p "$dir"
  if ! new_root; then echo "[probe] 실패: 격리 루트 생성"; return 1; fi
  root="$NEW_ROOT"
  for mode in tmp_prepare tmp_verify settle_prepare settle_verify post_prepare post_verify; do
    log="$work/probe-$mode.log"
    local target="$dir"
    case "$mode" in post_*) target="$work/restart-post"; mkdir -p "$target" ;; esac
    bk_run "$root" timeout "$TIMEOUT_SEC" "$GODOT" --headless --path . -s res://tests/save_safety/restart_probe.gd -- "$mode" "$target" >"$log" 2>&1
    code=$?
    echo "[probe:$mode] 종료 코드=$code"
    if [ "$code" -ne 0 ] || grep -q "PROBE_FAIL\|SCRIPT ERROR\|ISOLATION_FAIL" "$log" || ! grep -q "PROBE_OK ${mode%_*}" "$log"; then
      echo "[probe:$mode] 실패"; grep -n "PROBE_FAIL\|SCRIPT ERROR\|ISOLATION_FAIL" "$log" | head -5; rc=1; break
    fi
  done
  if ! bk_cleanup "$root" "${ROOT_TOKEN[$root]}"; then echo "[probe] 실패: 정리 확인 실패 (루트 남김: $root)"; return 1; fi
  forget_root "$root"
  return $rc
}

# 일반 회귀: 파일을 워커로 나눠 병렬 실행하고 파일 대조 · 결과 줄 수 · 워커별 판정을 모두 통과해야 성공 (tools/verify_parallel.sh).
# VERIFY_WORKERS=1 이면 기존 순차와 같은 한 프로세스다.
if ! tools/verify_parallel.sh "$work/general.summary"; then
  echo "VERIFY FAILED: 일반 회귀 단계에서 멈춤 (뒤 단계 실행 안 함)"; exit 1
fi
# 뒤 3단계는 서로 다른 격리 루트를 쓰므로 동시에 돌린다 (import 가 끝난 뒤라 .godot 공유 캐시와 충돌하지 않는다).
# 각 단계 출력은 단계별 파일에 모아 순서대로 보여주고, 판정은 단계별 종료 상태로 한다.
tail_stage() { # $1 이름, $2.. 실행 함수 (run_stage 또는 restart_probe 호출 인자)
  local name="$1"; shift
  ( "$@" ) >"$work/tail-$name.out" 2>&1
  echo $? >"$work/tail-$name.rc"
}
tail_stage save_safety run_stage save_safety "SAVE_SAFETY tests=[0-9]* failed=[0-9]*" "$GODOT" --headless --path . -s res://tests/save_safety/run_save_safety.gd &
p1=$!
tail_stage probe restart_probe &
p2=$!
tail_stage scene_chain run_stage scene_chain "PROBE_DONE tests=[0-9]* failed=[0-9]*" "$GODOT" --headless --path . -s res://tests/scene/chain_probe.gd &
p3=$!
wait "$p1" "$p2" "$p3" 2>/dev/null || true
tail_bad=""
for st in save_safety probe scene_chain; do
  cat "$work/tail-$st.out" 2>/dev/null
  rc="$(cat "$work/tail-$st.rc" 2>/dev/null || echo missing)"
  if [ "$rc" != 0 ]; then tail_bad+="$st "; fi
done
if [ -n "$tail_bad" ]; then
  echo "VERIFY FAILED: 뒤 단계 실패 ($tail_bad)"; exit 1
fi
echo "VERIFY OK: general=$(cat "$work/general.summary") | $(cat "$work/save_safety.summary") | probe=6 processes (tmp·정산 재시작·POST 재개) | scene_chain=$(cat "$work/scene_chain.summary" 2>/dev/null || echo none)"
exit 0
