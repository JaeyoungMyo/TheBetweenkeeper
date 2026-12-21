#!/usr/bin/env python3
"""LCOV 를 요약 (Markdown) 과 HTML 로 바꾼다 (TEST-RENEW-STEP01 · P03).

사용: python3 tools/coverage_report.py <coverage.lcov> <출력 폴더>
출력: <출력 폴더>/summary.md, <출력 폴더>/index.html
측정 불가능한 지표는 N/A 로 표시한다 (임의 수치를 만들지 않는다).
"""
import collections
import html
import os
import sys


def parse(path):
    files, cur = [], None
    with open(path, encoding="utf-8") as fh:
        for raw in fh:
            line = raw.strip()
            if line.startswith("SF:"):
                cur = {"path": line[3:], "LF": 0, "LH": 0, "BRF": 0, "BRH": 0, "FNF": 0, "FNH": 0}
            elif line.split(":", 1)[0] in ("LF", "LH", "BRF", "BRH", "FNF", "FNH") and cur is not None:
                k, v = line.split(":", 1)
                cur[k] = int(v)
            elif line == "end_of_record" and cur is not None:
                files.append(cur)
                cur = None
    return files


def pct(hit, found):
    return "N/A" if found == 0 else f"{100.0 * hit / found:.1f}%"


def total(files, key):
    return sum(f[key] for f in files)


def module_of(path):
    parts = path.replace("\\", "/").split("/")
    return parts[-2] if len(parts) >= 2 else "(root)"


def build_summary(files):
    out = []
    out.append("## 전체 커버리지\n")
    out.append("| 지표 | 적중 | 전체 | 비율 |\n|---|---:|---:|---:|")
    for name, h, f in (("Line", "LH", "LF"), ("Branch", "BRH", "BRF"), ("Function", "FNH", "FNF")):
        out.append(f"| {name} | {total(files, h)} | {total(files, f)} | {pct(total(files, h), total(files, f))} |")
    out.append(f"\n측정 파일 수: {len(files)}\n")

    groups = collections.defaultdict(list)
    for f in files:
        groups[module_of(f["path"])].append(f)
    out.append("## 모듈별\n")
    out.append("| 모듈 | 파일 | Line | Branch | Function |\n|---|---:|---:|---:|---:|")
    for mod in sorted(groups):
        g = groups[mod]
        out.append(f"| {mod} | {len(g)} | {pct(total(g,'LH'), total(g,'LF'))} | "
                   f"{pct(total(g,'BRH'), total(g,'BRF'))} | {pct(total(g,'FNH'), total(g,'FNF'))} |")

    out.append("\n## 미실행 파일 (적중 0)\n")
    zero = [f for f in files if f["LH"] == 0 and f["LF"] > 0]
    out.extend(f"- `{f['path']}` (줄 {f['LF']})" for f in zero) if zero else out.append("없음")

    out.append("\n## 커버리지 낮은 파일 (줄 30 이상, 하위 10)\n")
    low = sorted((f for f in files if f["LF"] >= 30), key=lambda f: f["LH"] / f["LF"])[:10]
    out.extend(f"- `{f['path']}`: {f['LH']}/{f['LF']} ({pct(f['LH'], f['LF'])})" for f in low) if low else out.append("없음")
    return "\n".join(out) + "\n"


def build_html(summary_md):
    body = html.escape(summary_md)
    return ("<!doctype html><meta charset=\"utf-8\"><title>커버리지 요약</title>"
            "<pre style=\"font-family:monospace;white-space:pre-wrap\">" + body + "</pre>")


def main():
    if len(sys.argv) != 3:
        print(__doc__)
        return 2
    lcov, outdir = sys.argv[1], sys.argv[2]
    files = parse(lcov)
    os.makedirs(outdir, exist_ok=True)
    md = build_summary(files)
    with open(os.path.join(outdir, "summary.md"), "w", encoding="utf-8") as fh:
        fh.write(md)
    with open(os.path.join(outdir, "index.html"), "w", encoding="utf-8") as fh:
        fh.write(build_html(md))
    print(md)
    return 0


if __name__ == "__main__":
    sys.exit(main())
