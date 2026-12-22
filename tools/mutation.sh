#!/usr/bin/env bash
# 결함 주입 검증 (tools/mutation/README.md). 일반 테스트에는 포함되지 않는다.
cd "$(dirname "$0")/.." && exec python3 -I tools/mutation.py "$@"
