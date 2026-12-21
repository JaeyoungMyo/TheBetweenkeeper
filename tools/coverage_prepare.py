#!/usr/bin/env python3
"""측정용 사본의 project.godot 에 커버리지 설정을 덧붙인다 (TEST-RENEW-STEP01 · P03).

사용: python3 tools/coverage_prepare.py <사본의 project.godot>
원본 project.godot 은 건드리지 않는다. 사본에서만 호출한다.
"""
import sys

BLOCK = (
    '\n[editor_plugins]\n\n'
    'enabled=PackedStringArray("res://addons/gdUnit4/plugin.cfg", "res://addons/gdunit4_coverage/plugin.cfg")\n\n'
    '[gdunit4_coverage]\n\n'
    'filter/include_paths=PackedStringArray("res://autoload/", "res://scripts/")\n'
    'filter/exclude_paths=PackedStringArray("res://addons/gdUnit4/", "res://addons/gdunit4_coverage/", "res://tests/")\n'
    'export/lcov_path="res://coverage-run.lcov"\n'
)


def main() -> int:
    if len(sys.argv) != 2:
        print(__doc__)
        return 2
    path = sys.argv[1]
    with open(path, encoding="utf-8") as fh:
        text = fh.read()
    with open(path, "w", encoding="utf-8") as fh:
        fh.write(text + BLOCK)
    return 0


if __name__ == "__main__":
    sys.exit(main())
