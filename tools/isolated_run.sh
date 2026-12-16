#!/usr/bin/env bash
# 테스트 · 수동 도구 실행 래퍼 (Linux, DEF-05-01-B-R01). 실행마다 고유 루트를 만들고, 명령이 끝나면 자기 루트만 지운다.
# 사용 (저장소 루트에서): tools/isolated_run.sh godot --headless --path . -s res://tools/balance/run_balance.gd
# 대상: 튜토리얼 플레이 · 성능 측정 · 수동 QA · 밸런스 · 직접 테스트 실행. 정상 게임 실행 (E8) 에는 쓰지 않는다.
set -uo pipefail
cd "$(dirname "$0")/.."
. tools/isolation_lib.sh
[ "$#" -ge 1 ] || { echo "사용: tools/isolated_run.sh <명령> [인자...]" >&2; exit 2; }
root="$(bk_make_root)" || { echo "격리 루트 생성 실패: 실행하지 않음" >&2; exit 1; }
bk_run "$root" "$@"
code=$?
if ! bk_cleanup "$root" && [ "$code" -eq 0 ]; then
  code=1
fi
exit "$code"
