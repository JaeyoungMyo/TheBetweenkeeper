#!/usr/bin/env bash
# 던전 진행 바 캡처 (던전 1~10 을 PNG 한 장씩 저장). 가상 화면 Xvfb 에서 Godot 을 띄운다.
# 사용: tools/capture_dungeon_bar.sh [저장 폴더]     (기본: /tmp/dungeon_bar_capture)
# Godot 실행 파일은 GODOT 환경 변수로 바꿀 수 있다 (기본: godot)
set -euo pipefail
cd "$(dirname "$0")/.."
OUT_DIR="${1:-/tmp/dungeon_bar_capture}"
GODOT_BIN="${GODOT:-godot}"
if ! command -v xvfb-run >/dev/null 2>&1; then
  echo "xvfb-run 이 없습니다. xvfb 패키지를 설치하세요." >&2
  exit 1
fi
# 처음이거나 클래스 목록이 없으면 가져오기 (DungeonProgressBar, DungeonTable 이름을 찾으려면 필요)
if [ ! -f .godot/global_script_class_cache.cfg ]; then
  "$GODOT_BIN" --headless --path . --import >/dev/null 2>&1 || true
fi
xvfb-run -a -s "-screen 0 1920x1080x24" \
  "$GODOT_BIN" --path . --audio-driver Dummy -s res://tools/capture_dungeon_bar.gd -- "$OUT_DIR"
