#!/usr/bin/env bash
# 병합 게이트 시나리오 검증 (Q01~Q10 + 환경 변수 우회 방지). 게이트 (tools/ship.sh) 를 고칠 때만 수동으로 실행한다.
# 저장소 루트에서: tools/tests/ship_gate_test.sh
# 실제 master · 원격과 무관하다. 임시 디렉터리에 빈 원격과 작업 저장소를 만든다.
# 테스트용 사본에서만 검증 · 테스트 명령을 모의 스크립트로 바꾼다. 원본 ship.sh 에는 우회 수단이 없다.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SCRATCH="$(mktemp -d)"
trap 'rm -rf -- "$SCRATCH"' EXIT
pass=0; failn=0

write_fakes() {  # 모의 테스트 · 모의 검증 명령 (FAKE_MODE 로 결과를 고른다)
  cat >"$SCRATCH/fake_test.sh" <<'EOF'
#!/usr/bin/env bash
[ "${FAKE_MODE:-ok}" = general_fail ] && { echo "FAIL: 모의 일반 실패"; exit 1; }
echo "PBT seed=1 tests=910 failed=0"
EOF
  cat >"$SCRATCH/fake_verify.sh" <<'EOF'
#!/usr/bin/env bash
echo call >>"$FAKE_DIR/calls"
ok_out() { echo "PBT seed=1 tests=910 failed=0"; echo "VERIFY OK: general=PBT seed=1 tests=910 failed=0"; }
case "${FAKE_MODE:-ok}" in
  ok) ok_out; exit 0 ;;
  general_fail) echo "[general] 실패: 종료 코드 1"; exit 1 ;;
  save_fail) echo "[save_safety] 실패: 종료 코드 1"; exit 1 ;;
  restart_fail) echo "[probe:tmp_verify] 실패"; exit 1 ;;
  scene_fail) echo "PROBE_FAIL main menu after postgame"; exit 1 ;;
  exit_bad) ok_out; exit 3 ;;
  no_ok) echo "PBT seed=1 tests=910 failed=0"; exit 0 ;;
  move)  # 검증 도중 원격 master 에 다른 커밋이 올라온다 (첫 검증 때 한 번만)
    if [ ! -e "$FAKE_DIR/moved" ]; then
      touch "$FAKE_DIR/moved"
      rm -rf "$FAKE_DIR/other"; git clone -q "$FAKE_ORIGIN" "$FAKE_DIR/other"
      (cd "$FAKE_DIR/other" && git config user.name t && git config user.email t@t \
        && echo m >>m.txt && git add -A && git commit -qm other && git push -q origin HEAD:master)
    fi
    ok_out; exit 0 ;;
  drift)  # 검증 도중 실행 코드가 바뀐다 (첫 검증 때 한 번만) → 재검증으로 통과해야 한다
    if [ ! -e "$FAKE_DIR/drifted" ]; then touch "$FAKE_DIR/drifted"; echo drift >>a.gd && git add a.gd && git commit -qm drift; fi
    ok_out; exit 0 ;;
esac
EOF
  chmod +x "$SCRATCH"/fake_*.sh
}

# 원격 + 작업 저장소 (master 와 work 브랜치). $2 가 있으면 테스트용 사본 (검증 · 테스트 명령을 모의 스크립트로 치환).
# 없으면 원본 ship.sh 를 그대로 둔다. 공식 검증 파일 자리에는 실패하는 모의 파일을 둔다 (우회 시도 검사용)
setup_repo() {
  local dir="$1" verify_cmd="${2:-}"
  mkdir -p "$dir"
  git init -q --bare "$dir/origin.git"
  git init -q -b master "$dir/work"
  cd "$dir/work" || exit 1
  git config user.name t; git config user.email t@t
  git remote add origin "$dir/origin.git"
  mkdir -p tools aidlc-docs
  if [ -n "$verify_cmd" ]; then
    sed -e "s|^TEST_CMD=.*|TEST_CMD=\"bash $SCRATCH/fake_test.sh\"|" \
        -e "s|^VERIFY_CMD=.*|VERIFY_CMD=\"$verify_cmd\"|" "$ROOT/tools/ship.sh" >tools/ship.sh
  else
    cp "$ROOT/tools/ship.sh" tools/ship.sh
  fi
  printf '#!/usr/bin/env bash\necho FAKE_OFFICIAL_VERIFY_FAILED; exit 1\n' >tools/verify_all.sh
  printf '#!/usr/bin/env bash\necho FAKE_OFFICIAL_TEST_FAILED; exit 1\n' >tools/isolated_run.sh
  echo old >a.gd
  printf '**100개 통과, failed=0\n' >TEST.md
  echo '- **현재 버전**: 자동 테스트 100개 통과' >aidlc-docs/aidlc-state.md
  chmod +x tools/verify_all.sh tools/isolated_run.sh
  git add -A && git commit -qm init && git push -q origin master
  git checkout -q -b work
}

# 시나리오: 이름 · 기대 (ok|fail) · master 기대 (same=변화 없음, head=작업 HEAD 와 같음) · 모드 인자 · FAKE_MODE · 검증 명령 · 기대 검증 호출 수 (- 는 확인 안 함)
case_run() {
  local name="$1" want="$2" want_master="$3" args="$4" fake="$5" verify="$6" want_calls="$7"
  local d="$SCRATCH/$name" before after rc out calls head ok=1
  setup_repo "$d" "$verify"
  echo "변경 $name" >>a.gd   # 코드 변경이 있어야 테스트 단계가 돈다
  before="$(git ls-remote "$d/origin.git" refs/heads/master | cut -f1)"
  out="$(FAKE_MODE="$fake" FAKE_DIR="$SCRATCH" FAKE_ORIGIN="$d/origin.git" \
        bash tools/ship.sh $args "모의 커밋" 2>&1)"
  rc=$?
  after="$(git ls-remote "$d/origin.git" refs/heads/master | cut -f1)"
  head="$(git rev-parse HEAD)"
  calls=0; [ -f "$SCRATCH/calls" ] && calls="$(wc -l <"$SCRATCH/calls")"
  rm -f "$SCRATCH/calls" "$SCRATCH/moved" "$SCRATCH/drifted"
  if [ "$want" = ok ]; then [ "$rc" -eq 0 ] || ok=0; else [ "$rc" -ne 0 ] || ok=0; fi
  case "$want_master" in
    same) [ "$before" = "$after" ] || ok=0 ;;
    head) [ "$after" = "$head" ] || ok=0 ;;
  esac
  [ "$want_calls" = - ] || [ "$calls" -eq "$want_calls" ] || ok=0
  if [ "$ok" -eq 1 ]; then
    pass=$((pass + 1)); echo "PASS $name (rc=$rc, 검증 호출=$calls)"
  else
    failn=$((failn + 1)); echo "FAIL $name (rc=$rc, 기대=$want/$want_master, 검증 호출=$calls)"
    echo "$out" | tail -8 | sed 's/^/    /'
  fi
  cd "$ROOT" || exit 1
}

# 환경 변수 우회 방지: 원본 ship.sh 에 통과하는 모의 명령을 환경 변수로 넘겨도 공식 verify_all.sh (실패하게 만든 모의 파일) 이 실행돼야 한다
case_bypass() {
  local d="$SCRATCH/bypass" before after rc out calls
  setup_repo "$d"
  echo "변경 bypass" >>a.gd
  before="$(git ls-remote "$d/origin.git" refs/heads/master | cut -f1)"
  out="$(FAKE_MODE=ok FAKE_DIR="$SCRATCH" FAKE_ORIGIN="$d/origin.git" \
        TEST_CMD="bash $SCRATCH/fake_test.sh" VERIFY_CMD="bash $SCRATCH/fake_verify.sh" \
        bash tools/ship.sh --master "모의 커밋" 2>&1)"
  rc=$?
  after="$(git ls-remote "$d/origin.git" refs/heads/master | cut -f1)"
  calls=0; [ -f "$SCRATCH/calls" ] && calls="$(wc -l <"$SCRATCH/calls")"
  rm -f "$SCRATCH/calls"
  if [ "$rc" -ne 0 ] && [ "$before" = "$after" ] && [ "$calls" -eq 0 ] && echo "$out" | grep -q FAKE_OFFICIAL_VERIFY_FAILED; then
    pass=$((pass + 1)); echo "PASS 환경변수우회차단 (rc=$rc, 모의 검증 호출=$calls, 공식 검증 실행)"
  else
    failn=$((failn + 1)); echo "FAIL 환경변수우회차단 (rc=$rc, 모의 검증 호출=$calls)"
    echo "$out" | tail -8 | sed 's/^/    /'
  fi
  cd "$ROOT" || exit 1
}

write_fakes
MISSING="$SCRATCH/no_such_verify.sh"
V="bash $SCRATCH/fake_verify.sh"
case_run Q01_dev_pass          ok   same ""        ok           "$V" 0
case_run Q01b_dev_test_fail    fail same ""        general_fail "$V" 0
case_run Q02_master_all_pass   ok   head --master  ok           "$V" 1
case_run Q03_general_fail      fail same --master  general_fail "$V" 1
case_run Q04_save_safety_fail  fail same --master  save_fail    "$V" 1
case_run Q05_restart_fail      fail same --master  restart_fail "$V" 1
case_run Q06_scene_chain_fail  fail same --master  scene_fail   "$V" 1
case_run Q07_verify_unrunnable fail same --master  ok           "bash $MISSING" -
case_run Q08_master_moved      ok   head --master  move         "$V" 2
case_run Q09_code_drift        ok   head --master  drift        "$V" 2
case_run Q10a_bad_exit_code    fail same --master  exit_bad     "$V" 1
case_run Q10b_no_ok_line       fail same --master  no_ok        "$V" 1
case_bypass

echo "결과: PASS $pass / FAIL $failn"
[ "$failn" -eq 0 ]
