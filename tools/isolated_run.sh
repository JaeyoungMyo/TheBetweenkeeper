#!/usr/bin/env bash
# 테스트 · 수동 도구 실행 래퍼 (Linux, DEF-05-01-B-R01 · R03). 실행마다 고유 루트를 만들고, 명령이 끝나면 자기 루트만 지운다.
# 사용 (저장소 루트에서): tools/isolated_run.sh godot --headless --path . -s res://tools/balance/run_balance.gd
# 대상: 튜토리얼 플레이 · 성능 측정 · 수동 QA · 밸런스 · 직접 테스트 실행. 정상 게임 실행 (E8) 에는 쓰지 않는다.
# 저장소 루트에서 실행해야 한다 (이 스크립트가 저장소 루트로 이동한다. 상대 경로 인자는 저장소 기준).
set -uo pipefail
cd "$(dirname "$0")/.."
. tools/isolation_lib.sh
[ "$#" -ge 1 ] || { echo "사용: tools/isolated_run.sh <명령> [인자...]" >&2; exit 2; }
if ! bk_make_root; then
  echo "격리 루트 생성 실패: 실행하지 않음" >&2
  exit 1
fi
root="$BK_ROOT"
token="$BK_CREATED_TOKEN"
bk_run "$root" "$@"
code=$?
if ! bk_cleanup "$root" "$token" && [ "$code" -eq 0 ]; then
  code=1
fi
exit "$code"
