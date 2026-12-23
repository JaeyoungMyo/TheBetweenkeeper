#!/usr/bin/env bash
# 병렬 검증 판정 시험 (tools/verify_parallel.sh). 실패 감지와 병합 차단이 유지되는지 확인한다.
# 가짜 godot (모의 출력) 을 GODOT_BIN 으로 주므로 실제 게임 테스트는 돌리지 않는다 (빠름). 실제 동등성은 측정 기록으로 본다.
# 저장소 루트에서: tools/tests/parallel_verify_test.sh
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$ROOT"
SCRATCH="$(mktemp -d)"
trap 'rm -rf -- "$SCRATCH"' EXIT
pass=0; failn=0
TARGET="res://tests/unit/test_slot_rules.gd"

# 모의 godot: --import 는 성공 (import_fail 모드만 실패). 실행은 TEST_FILE_LIST 의 파일마다 결과 줄을 만든다.
cat >"$SCRATCH/fake_godot.sh" <<'EOF'
#!/usr/bin/env bash
mode="${FAKE_MODE:-ok}"
case " $* " in *" --import "*) [ "$mode" = import_fail ] && exit 2; exit 0 ;; esac
IFS=',' read -ra files <<< "${TEST_FILE_LIST:-}"
has_target=0
for f in "${files[@]}"; do [ "$f" = "${FAKE_TARGET:-}" ] && has_target=1; done
if [ "$has_target" = 1 ] && [ "$mode" = crash ]; then exit 139; fi
if [ "$has_target" = 1 ] && [ "$mode" = hang ]; then exec sleep 100; fi
n=0; failed=0
for f in "${files[@]}"; do
  is_t=0; [ "$f" = "${FAKE_TARGET:-}" ] && is_t=1
  for t in a b; do
    st=PASS
    if [ "$is_t" = 1 ] && [ "$mode" = testfail ] && [ "$t" = b ]; then st=FAIL; failed=$((failed + 1)); fi
    if [ "$is_t" = 1 ] && [ "$mode" = nores ] && [ "$t" = b ]; then n=$((n + 1)); continue; fi
    echo "RESULT $st $f::test_$t"; n=$((n + 1))
  done
  if [ "$is_t" = 1 ] && [ "$mode" = nofile ]; then continue; fi
  echo "FILE_DONE $f ms=1"
  if [ "$is_t" = 1 ] && [ "$mode" = dupfile ]; then echo "FILE_DONE $f ms=1"; fi
done
if [ "$has_target" = 1 ] && [ "$mode" = nopbt ]; then exit 0; fi
echo "PBT seed=7 tests=$n failed=$failed"
[ "$failed" -eq 0 ] && exit 0 || exit 1
EOF
chmod +x "$SCRATCH/fake_godot.sh"

# 시나리오 실행: 기대 결과 (rc 0 이면 "ok", 아니면 "fail") 와 출력 문구를 확인한다
check() {  # $1 이름, $2 기대 (ok|fail), $3 워커 수, $4 모드, 나머지 = 기대 문구 (있으면 출력에 있어야 함)
  local name="$1" want="$2" workers="$3" mode="$4"; shift 4
  local out rc
  out="$(GODOT_BIN="$SCRATCH/fake_godot.sh" FAKE_MODE="$mode" FAKE_TARGET="$TARGET" VERIFY_WORKERS="$workers" VERIFY_TIMEOUT=3 \
         tools/verify_parallel.sh "$SCRATCH/summary.txt" 2>&1)"
  rc=$?
  local got=fail; [ "$rc" -eq 0 ] && got=ok
  local msg_ok=1 m
  for m in "$@"; do echo "$out" | grep -q -- "$m" || msg_ok=0; done
  if [ "$got" = "$want" ] && [ "$msg_ok" = 1 ]; then
    pass=$((pass + 1)); echo "PASS $name (rc=$rc)"
  else
    failn=$((failn + 1)); echo "FAIL $name: 기대=$want 실제=$got rc=$rc 문구일치=$msg_ok"; echo "$out" | tail -12
  fi
}

check "정상 2 워커 통과" ok 2 ok "병렬 대조 OK"
check "정상 4 워커 통과" ok 4 ok "병렬 대조 OK" "PBT seed=7"
check "정상 1 워커 (순차 모드) 통과" ok 1 ok "병렬 대조 OK"
check "워커 비정상 종료 (139) 차단" fail 4 crash "종료 코드 139" "실패"
check "워커 시간 초과 차단" fail 4 hang "124" "실패"
check "테스트 실패 (failed=1) 차단" fail 4 testfail "failed=1" "실패"
check "결과 줄 누락 차단" fail 4 nores "결과 줄" "실패"
check "요약 줄 없음 차단" fail 4 nopbt "요약 줄 없음" "실패"
check "파일 실행 기록 누락 차단" fail 4 nofile "파일 대조 불일치" "실패"
check "파일 기록 중복 차단" fail 4 dupfile "실패"
check "import 실패 시 테스트 시작 안 함" fail 4 import_fail "import 종료 코드 2" "실패"
check "워커 수 범위 밖 (9) 거부" fail 9 ok "범위 밖"

echo "parallel_verify_test: PASS=$pass FAIL=$failn"
[ "$failn" -eq 0 ]
