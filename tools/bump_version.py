#!/usr/bin/env python3
"""버전 올리기 (CLAUDE.md 버전 규칙). 저장소 루트에서:

    python3 tools/bump_version.py 0.12.6 "요약" ["변경 줄 1" "변경 줄 2" ...]

바꾸는 곳: project.godot config/version, 기획서 머리말 "(버전 x)" · "**버전:** x (날짜", 기획서 변경 기록 맨 위에
"### 새 버전 (날짜): 요약" 절 (변경 줄을 글머리표로), TEST.md 머리말, aidlc-docs/aidlc-state.md 의 현재 버전.
날짜는 한국 시간 오늘. 테스트 수는 tools/ship.sh 가 고친다.
"""
import datetime
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
PLAN = ROOT / ".docs" / "design" / "아공간_관리인_최종_게임_기획서_Godot_개발명세서.md"


def sub_once(path, pattern, repl, flags=0):
    text = path.read_text(encoding="utf-8")
    new, n = re.subn(pattern, repl, text, count=1, flags=flags)
    if n != 1:
        sys.exit(f"{path.name}: 바꿀 자리를 못 찾음 ({pattern})")
    path.write_text(new, encoding="utf-8")


def main():
    if len(sys.argv) < 3 or not re.fullmatch(r"0\.\d+\.\d+", sys.argv[1]):
        sys.exit(__doc__)
    ver, summary, notes = sys.argv[1], sys.argv[2], sys.argv[3:]
    today = datetime.datetime.now(datetime.timezone(datetime.timedelta(hours=9))).strftime("%Y-%m-%d")
    old = re.search(r'config/version="([^"]+)"', (ROOT / "project.godot").read_text(encoding="utf-8")).group(1)
    if old == ver:
        sys.exit(f"이미 {ver}")
    sub_once(ROOT / "project.godot", r'config/version="[^"]+"', f'config/version="{ver}"')
    sub_once(PLAN, r"\(버전 [0-9.]+\)", f"(버전 {ver})")
    sub_once(PLAN, r"\*\*버전:\*\* [0-9.]+ \([0-9-]+", f"**버전:** {ver} ({today}")
    body = "\n".join(f"-   {n}" for n in notes) if notes else "-   (변경 내용을 적는다)"
    sub_once(PLAN, r"^### 0\.", f"### {ver} ({today}): {summary}\n\n{body}\n\n### 0.", flags=re.M)
    sub_once(ROOT / "TEST.md", r"\(버전 [0-9.]+\)", f"(버전 {ver})")
    sub_once(ROOT / "aidlc-docs/aidlc-state.md", r"(\*\*현재 버전 \()[0-9-]+(\)\*\*: )[0-9.]+", rf"\g<1>{today}\g<2>{ver}")
    print(f"{old} → {ver} ({today}): project.godot, 기획서 머리말 · 변경 기록, TEST.md, aidlc-state.md")


if __name__ == "__main__":
    main()
