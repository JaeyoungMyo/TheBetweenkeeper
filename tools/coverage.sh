#!/usr/bin/env bash
# GDScript 커버리지 측정 (Linux). 실제 동작은 tools/coverage.py. 사용법: tools/coverage/README.md
exec python3 "$(dirname "$0")/coverage.py" "$@"
