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

# ---- 가중치 표 (TSV) 읽기 시험 (F03 · F04): 임시 복사본에서 표만 바꿔 실행한다. 저장소 파일은 건드리지 않는다 ----
base_pass=$pass; base_fail=$failn
COPY="$SCRATCH/copy"
mkdir -p "$COPY/tests"
cp -r tools "$COPY/"
cp tests/run_tests.gd "$COPY/tests/"
BASE_TSV="$ROOT/tools/verify_weights.tsv"
OUT=""; RC=0
# 복사본의 표를 $1 로 바꾸고 워커 수 $2 (빈 값이면 기본값) 로 실행한다. 결과는 OUT · RC
run_tsv() {
  cp "$1" "$COPY/tools/verify_weights.tsv"
  OUT="$(cd "$COPY" && env GODOT_BIN="$SCRATCH/fake_godot.sh" FAKE_MODE=ok FAKE_TARGET="$TARGET" VERIFY_TIMEOUT=3 VERIFY_WORKERS="${2:-}" tools/verify_parallel.sh "$SCRATCH/tsv_summary.txt" 2>&1)"
  RC=$?
}
# 배정 줄만 비교한다 ("워커 N: 파일 n개 · 예상 Xms"). 워커 결과 줄 ("종료 코드 · 소요=Ns") 은 실행마다 시간이 달라 제외
assign_of() { echo "$OUT" | grep '^\[general\] 워커 [0-9]*: 파일 ' || true; }
sum_of()    { echo "$OUT" | grep -o '예상 [0-9]*ms' | grep -o '[0-9]*' | awk '{s+=$1} END {print s+0}'; }
tsv_check() {  # $1 이름, $2 기대 (ok|fail), 나머지 = 출력에 있어야 할 문구
  local name="$1" want="$2"; shift 2
  local got=fail; [ "$RC" -eq 0 ] && got=ok
  local msg_ok=1 m
  for m in "$@"; do echo "$OUT" | grep -q -- "$m" || msg_ok=0; done
  if [ "$got" = "$want" ] && [ "$msg_ok" = 1 ]; then
    pass=$((pass + 1)); echo "PASS $name (rc=$RC)"
  else
    failn=$((failn + 1)); echo "FAIL $name: 기대=$want 실제=$got rc=$RC 문구일치=$msg_ok"; echo "$OUT" | tail -8
  fi
}

# 기준: LF 원본 표, 기본 워커 수 (4)
run_tsv "$BASE_TSV" ""
ref_out="$OUT"; ref_rc=$RC; ref_assign="$(assign_of)"; ref_sum="$(sum_of)"
ref_unreg="$(echo "$OUT" | grep -o '미등록 파일 [0-9]*개')"
tsv_check "LF 표 · 기본 워커 4개 통과" ok "워커 4개" "병렬 대조 OK"

# CRLF 표: 통과하고 파일별 배정이 LF 와 같아야 한다
sed 's/$/\r/' "$BASE_TSV" > "$SCRATCH/crlf.tsv"
run_tsv "$SCRATCH/crlf.tsv" ""
tsv_check "CRLF 표 통과" ok "병렬 대조 OK"
if [ "$(assign_of)" = "$ref_assign" ] && [ -n "$ref_assign" ]; then
  pass=$((pass + 1)); echo "PASS CRLF 표 배정 결과가 LF 와 동일"
else
  failn=$((failn + 1)); echo "FAIL CRLF 표 배정 결과가 LF 와 다름"
fi

# 마지막 줄에 개행이 없는 표: 마지막 항목이 빠지지 않아야 한다 (예상 합계가 기준과 같음)
head -c -1 "$BASE_TSV" > "$SCRATCH/nonl.tsv"
run_tsv "$SCRATCH/nonl.tsv" ""
tsv_check "마지막 줄 개행 없음 통과" ok "병렬 대조 OK"
if [ "$(sum_of)" = "$ref_sum" ]; then
  pass=$((pass + 1)); echo "PASS 개행 없는 표의 예상 합계가 기준과 같음 ($ref_sum ms)"
else
  failn=$((failn + 1)); echo "FAIL 개행 없는 표의 예상 합계 불일치: $(sum_of) / $ref_sum"
fi

# 미등록 파일 평균 배정: 등록 항목 1개를 지우면 미등록 수가 1 늘고 통과해야 한다
grep -v -m1 '^res://' "$BASE_TSV" | head -0 >/dev/null
first_reg="$(grep -m1 '^res://' "$BASE_TSV" | cut -f1)"
grep -v -F "$first_reg"$'\t' "$BASE_TSV" > "$SCRATCH/unreg.tsv"
run_tsv "$SCRATCH/unreg.tsv" ""
base_n="$(echo "$ref_unreg" | grep -o '[0-9]*')"
want_unreg="미등록 파일 $((base_n + 1))개"
tsv_check "등록 항목 1개 제거 → 미등록 평균 배정 통과" ok "병렬 대조 OK" "$want_unreg"

# 잘못된 값은 평균값으로 바꾸지 않고 차단한다
last_line_no="$(grep -n '^res://' "$BASE_TSV" | tail -1 | cut -d: -f1)"
sed "${last_line_no}s/[[:space:]][0-9]*\$/\tabc/" "$BASE_TSV" > "$SCRATCH/bad_num.tsv"
run_tsv "$SCRATCH/bad_num.tsv" ""
tsv_check "ms 가 숫자가 아니면 차단" fail "가중치 표 오류" "실패"

sed "${last_line_no}s/[[:space:]][0-9]*\$/\t/" "$BASE_TSV" > "$SCRATCH/empty_num.tsv"
run_tsv "$SCRATCH/empty_num.tsv" ""
tsv_check "ms 가 비어 있으면 차단" fail "가중치 표 오류" "실패"

{ cat "$BASE_TSV"; grep -m1 '^res://' "$BASE_TSV"; } > "$SCRATCH/dup.tsv"
run_tsv "$SCRATCH/dup.tsv" ""
tsv_check "같은 파일 항목 중복이면 차단" fail "중복" "실패"

{ cat "$BASE_TSV"; echo "res://tests/unit/test_slot_rules.gd"; } > "$SCRATCH/notab.tsv"
run_tsv "$SCRATCH/notab.tsv" ""
tsv_check "탭 없는 항목이면 차단" fail "탭 없음" "실패"

# 기본 4워커 유지 (환경 변수 없이 실행)
run_tsv "$BASE_TSV" ""
tsv_check "기본 워커 4개 유지" ok "워커 4개"

# 워커 수 1 과 4 는 판정 결과가 같아야 한다 (배정만 다름)
run_tsv "$BASE_TSV" 1
tsv_check "워커 1 (순차) 통과" ok "병렬 대조 OK"

echo "tsv_parse_test(신규): PASS=$((pass - base_pass)) FAIL=$((failn - base_fail))"
echo "parallel_verify_test: PASS=$pass FAIL=$failn"
[ "$failn" -eq 0 ]
