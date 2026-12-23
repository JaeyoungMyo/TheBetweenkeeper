#!/usr/bin/env bash
# verify_all.sh 검증용 가짜 godot (QA 전용). 인자로 어떤 단계인지 알아보고 MOCK_* 환경 변수대로 흉내 낸다.
# MOCK_GENERAL / MOCK_SS 값: ok (요약 + 0) | exit7 (요약 성공 + 종료 코드 7) | fail (실패 요약 + 0) | nosummary (요약 없음 + 0)
# MOCK_LOG 에 호출된 단계를 한 줄씩 남긴다.
echo "$*" >>"${MOCK_LOG:?}"
stage=""
case "$*" in
  *run_tests.gd*) stage=general ;;
  *run_save_safety.gd*) stage=ss ;;
  *restart_probe.gd*) stage=probe ;;
  *chain_probe.gd*) stage=chain ;;
esac
mode_of() { if [ "$1" = general ]; then echo "${MOCK_GENERAL:-ok}"; else echo "${MOCK_SS:-ok}"; fi; }
case "$stage" in
  general|ss)
    m="$(mode_of "$stage")"
    if [ "$stage" = general ]; then ok="PBT seed=20261124 tests=394 failed=0"; bad="PBT seed=20261124 tests=394 failed=2"
    else ok="SAVE_SAFETY tests=70 failed=0"; bad="SAVE_SAFETY tests=70 failed=2"; fi
    case "$m" in
      ok) echo "$ok"; exit 0 ;;
      exit7) echo "$ok"; exit 7 ;;
      fail) echo "$bad"; exit 0 ;;
      nosummary) echo "some output"; exit 0 ;;
    esac ;;
  probe)
    mode="${@: -2:1}"; echo "PROBE_OK ${mode%_*}"; exit 0 ;;
  chain) echo "PROBE_DONE tests=20 failed=0"; exit 0 ;;
  *) echo "unknown stage"; exit 9 ;;
esac
