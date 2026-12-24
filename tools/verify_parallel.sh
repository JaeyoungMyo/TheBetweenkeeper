#!/usr/bin/env bash
# 일반 회귀 단계 병렬 실행기 (tools/verify_all.sh 가 호출). 사용: tools/verify_parallel.sh <요약 파일>
# 방식: tests/run_tests.gd 의 TEST_FILES 를 워커 수만큼 나눠 각 워커를 별도 프로세스 · 별도 격리 루트에서 돌린다.
#       배정은 tools/verify_weights.tsv 의 실측 시간으로 LPT (무거운 파일부터 가장 한가한 워커에) 한다. 미등록 파일은 평균값.
# 워커 수: VERIFY_WORKERS (1~8, 기본 DEFAULT_WORKERS). 1 이면 기존 순차 실행과 같은 프로세스 한 개가 전체를 돈다.
# import: 워커 시작 전에 한 번만 한다 (워커별 반복 없음, 동시 캐시 쓰기 방지).
# 판정 (전부 통과해야 성공): 워커 종료 코드 0 · PBT 요약 줄 · failed=0 · 오류 줄 없음 · 파일 대조 (누락 0 · 중복 0 · 추가 0)
#       · 테스트 결과 줄 수 = 워커의 tests 수 · 워커 간 seed 동일 · 워커 정리 성공.
# 실패 시: 워커 로그 디렉터리를 저장소 밖 임시 폴더에 남기고 그 경로를 출력한다. 성공 시 삭제한다.
# 요구: bash 4 이상 (연관 배열).
set -uo pipefail
cd "$(dirname "$0")/.."
. tools/isolation_lib.sh

DEFAULT_WORKERS=4
GODOT="${GODOT_BIN:-godot}"
TIMEOUT_SEC="${VERIFY_TIMEOUT:-900}"
SUMMARY_OUT="${1:?사용: tools/verify_parallel.sh <요약 파일>}"
W="${VERIFY_WORKERS:-$DEFAULT_WORKERS}"
case "$W" in ''|*[!0-9]*) echo "[general] 실패: VERIFY_WORKERS 는 1~8 정수 ($W)"; exit 1 ;; esac
if [ "$W" -lt 1 ] || [ "$W" -gt 8 ]; then echo "[general] 실패: VERIFY_WORKERS 범위 밖 ($W)"; exit 1; fi

mapfile -t FILES < <(sed -n '/^const TEST_FILES/,/^]/p' tests/run_tests.gd | grep -o 'res://[^"]*\.gd')
N=${#FILES[@]}
if [ "$N" -eq 0 ]; then echo "[general] 실패: 테스트 목록을 읽지 못함"; exit 1; fi
[ "$W" -gt "$N" ] && W=$N

work="$(mktemp -d)"
declare -a ROOTS=() TOKENS=() PIDS=()
KEEP=0
# 이 실행이 띄운 워커 프로세스 트리만 정리한다 (중단 · 실패 시). 다른 프로세스는 건드리지 않는다
kill_tree() {
  local c
  for c in $(pgrep -P "$1" 2>/dev/null); do kill_tree "$c"; done
  kill "$1" 2>/dev/null || true
}
on_exit() {
  local w
  for ((w = 0; w < ${#PIDS[@]}; w++)); do
    [ -n "${PIDS[w]:-}" ] && kill -0 "${PIDS[w]}" 2>/dev/null && kill_tree "${PIDS[w]}"
  done
  for ((w = 0; w < ${#ROOTS[@]}; w++)); do
    [ -n "${ROOTS[w]:-}" ] && bk_cleanup "${ROOTS[w]}" "${TOKENS[w]:-}" || true
  done
  [ "$KEEP" -eq 1 ] || rm -rf -- "$work"
}
trap on_exit EXIT
trap 'exit 130' INT TERM
fail() {
  echo "[general] 실패: $*"
  KEEP=1
  echo "[general] 워커 로그 보존: $work"
  exit 1
}

# 1) 실측 시간 표 읽기 (파일 경로 → ms). LF · CRLF 입력을 같게 읽는다 (줄 끝 CR 제거).
#    res:// 로 시작하지 않는 줄 (주석 · 헤더 · 빈 줄) 은 건너뛴다. 마지막 줄에 개행이 없어도 읽는다.
#    잘못된 줄 (탭 없음 · ms 가 정수 아님 · 중복) 은 평균값으로 바꾸지 않고 게이트를 실패시킨다.
declare -A WT=()
wt_bad=""
while IFS= read -r line || [ -n "$line" ]; do
  line="${line%$'\r'}"
  case "$line" in res://*) ;; *) continue ;; esac
  p="${line%%$'\t'*}"
  if [ "$p" = "$line" ]; then wt_bad+="$p(탭 없음); "; continue; fi
  ms="${line#*$'\t'}"
  if ! [[ "$ms" =~ ^[0-9]+$ ]]; then wt_bad+="$p(ms='$ms'); "; continue; fi
  if [ -n "${WT[$p]:-}" ]; then wt_bad+="$p(중복); "; continue; fi
  WT["$p"]="$ms"
done <tools/verify_weights.tsv
[ -z "$wt_bad" ] || fail "가중치 표 오류 (tools/verify_weights.tsv): $wt_bad"
sum=0; known=0
for p in "${FILES[@]}"; do
  if [ -n "${WT[$p]:-}" ]; then sum=$((sum + WT[$p])); known=$((known + 1)); fi
done
avg=1000
[ "$known" -gt 0 ] && avg=$((sum / known))

# 2) LPT 배정: 무거운 파일부터 현재 부하가 가장 작은 워커에 넣는다. 워커 안의 순서는 TEST_FILES 순서 그대로
declare -a W_OF=() LOAD=()
mapfile -t ORDER < <(for i in "${!FILES[@]}"; do echo "${WT[${FILES[i]}]:-$avg} $i"; done | sort -k1,1nr -k2,2n | awk '{print $2}')
for ((w = 0; w < W; w++)); do LOAD[w]=0; done
for i in "${ORDER[@]}"; do
  best=0
  for ((w = 1; w < W; w++)); do [ "${LOAD[w]}" -lt "${LOAD[best]}" ] && best=$w; done
  W_OF[i]=$best
  LOAD[best]=$(( LOAD[best] + ${WT[${FILES[i]}]:-$avg} ))
done
declare -a LIST=()
for ((w = 0; w < W; w++)); do LIST[w]=""; done
for ((i = 0; i < N; i++)); do
  w=${W_OF[i]}
  LIST[w]+="${LIST[w]:+,}${FILES[i]}"
done
echo "[general] 파일 $N개 · 워커 $W개 · 미등록 파일 $((N - known))개 (평균 ${avg}ms 로 배정)"
for ((w = 0; w < W; w++)); do
  n=$(echo "${LIST[w]}" | tr ',' '\n' | grep -c .)
  echo "[general] 워커 $((w + 1)): 파일 ${n}개 · 예상 ${LOAD[w]}ms"
done

# 3) import 를 한 번 끝낸 뒤 워커를 시작한다 (실패하면 테스트를 시작하지 않는다)
if ! bk_make_root; then fail "import 격리 루트 생성"; fi
imp_root="$BK_ROOT"; imp_token="$BK_CREATED_TOKEN"
bk_run "$imp_root" "$GODOT" --headless --path . --import >"$work/import.log" 2>&1
imp_rc=$?
bk_cleanup "$imp_root" "$imp_token" || imp_rc=1
if [ "$imp_rc" -ne 0 ]; then fail "import 종료 코드 $imp_rc (테스트 시작 안 함)"; fi
if grep -q "ERROR" "$work/import.log"; then grep -n "ERROR" "$work/import.log" | head -5; fail "import 중 오류 줄"; fi

# 4) 워커 실행: 워커마다 자기 격리 루트 (user:// · XDG · HOME 분리). 종료 코드와 소요 시간을 파일로 남긴다
start_all=$(date +%s)
for ((w = 0; w < W; w++)); do
  if ! bk_make_root; then fail "워커 $((w + 1)) 격리 루트 생성"; fi
  ROOTS[w]="$BK_ROOT"; TOKENS[w]="$BK_CREATED_TOKEN"
  (
    s=$(date +%s)
    bk_run "${ROOTS[w]}" env TEST_FILE_LIST="${LIST[w]}" timeout "$TIMEOUT_SEC" "$GODOT" --headless --path . -s res://tests/run_tests.gd >"$work/w$w.log" 2>&1
    echo $? >"$work/w$w.rc"
    echo $(( $(date +%s) - s )) >"$work/w$w.sec"
  ) &
  PIDS[w]=$!
done
for ((w = 0; w < W; w++)); do wait "${PIDS[w]}" 2>/dev/null || true; done
wall=$(( $(date +%s) - start_all ))

# 5) 워커 정리 (자기가 만든 루트만, 토큰 일치 시에만)
clean_fail=0
for ((w = 0; w < W; w++)); do
  if bk_cleanup "${ROOTS[w]}" "${TOKENS[w]}"; then ROOTS[w]=""; else clean_fail=1; fi
done
[ "$clean_fail" -eq 0 ] || fail "워커 격리 루트 정리 실패 (위 경로 확인)"

# 6) 판정 1: 워커별 종료 코드 · 요약 줄 · 실패 수 · 오류 줄
total=0; seed=""; bad=0
for ((w = 0; w < W; w++)); do
  log="$work/w$w.log"
  rc="$(cat "$work/w$w.rc" 2>/dev/null || echo missing)"
  sec="$(cat "$work/w$w.sec" 2>/dev/null || echo ?)"
  pbt="$(grep -o 'PBT seed=[0-9]* tests=[0-9]* failed=[0-9]*' "$log" 2>/dev/null | tail -1 || true)"
  echo "[general] 워커 $((w + 1)) 종료 코드=$rc 소요=${sec}s 요약=${pbt:-없음}"
  if [ "$rc" != 0 ]; then echo "[general] 워커 $((w + 1)) 실패: 종료 코드 $rc (124 = 시간 초과)"; bad=1
  elif [ -z "$pbt" ]; then echo "[general] 워커 $((w + 1)) 실패: 요약 줄 없음"; bad=1
  elif grep -q "SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL\|ISOLATION_FAIL" "$log"; then
    echo "[general] 워커 $((w + 1)) 실패: 오류 줄"; grep -n "SCRIPT ERROR\|LOAD FAIL\|PROBE_FAIL\|ISOLATION_FAIL" "$log" | head -10; bad=1
  else
    wf="$(echo "$pbt" | grep -o 'failed=[0-9]*' | cut -d= -f2)"
    wt="$(echo "$pbt" | grep -o 'tests=[0-9]*' | cut -d= -f2)"
    ws="$(echo "$pbt" | grep -o 'seed=[0-9]*' | cut -d= -f2)"
    if [ "$wf" != "0" ]; then echo "[general] 워커 $((w + 1)) 실패: failed=$wf"; grep -n "^FAIL " "$log" | head -20; bad=1; fi
    if [ -z "$seed" ]; then seed="$ws"; elif [ "$seed" != "$ws" ]; then echo "[general] 워커 seed 불일치 ($seed / $ws)"; bad=1; fi
    total=$((total + wt))
    # 결과 줄 수는 테스트 수와 같아야 한다 (결과 줄이 빠지면 누락으로 본다)
    rn="$(grep -o 'RESULT \(PASS\|FAIL\) res://[^ ]*::[^ ]*' "$log" | wc -l)"
    if [ "$rn" != "$wt" ]; then echo "[general] 워커 $((w + 1)) 결과 줄 $rn 개 (테스트 $wt 개 와 다름)"; bad=1; fi
  fi
done
[ "$bad" -eq 0 ] || fail "워커 판정 불통과"

# 7) 판정 2: 파일 대조. 모든 워커의 FILE_DONE 을 모아 TEST_FILES 와 정확히 같은지 본다 (누락 · 중복 · 추가 0)
cat "$work"/w*.log | grep -o 'FILE_DONE res://[^ ]*' | sed 's/^FILE_DONE //' | sort >"$work/done.txt"
printf '%s\n' "${FILES[@]}" | sort >"$work/expect.txt"
if ! diff "$work/expect.txt" "$work/done.txt" >"$work/diff.txt"; then
  head -20 "$work/diff.txt"; fail "파일 대조 불일치 (누락 또는 추가 실행)"
fi
dups="$(uniq -d "$work/done.txt")"
[ -z "$dups" ] || fail "파일 중복 실행: $dups"

# 8) 통과: 요약 줄을 쓰고 (ship.sh 가 PBT 줄을 읽는다) 종료
line="PBT seed=$seed tests=$total failed=0"
echo "$line" >"$SUMMARY_OUT"
echo "[general] 종료 코드=0 요약=$line"
echo "[general] 병렬 대조 OK: 파일 $N/$N 실행 · 누락 0 · 중복 0 · 워커 $W개 · 벽시계 ${wall}s"
# 측정용: VERIFY_KEEP_LOGS=1 이면 워커 로그를 남긴다 (검증 판정과 무관)
if [ "${VERIFY_KEEP_LOGS:-0}" = "1" ]; then KEEP=1; echo "[general] 측정 로그 보존: $work"; exit 0; fi
rm -rf -- "$work"
exit 0
