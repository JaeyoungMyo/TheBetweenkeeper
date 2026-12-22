#!/usr/bin/env python3
"""LCOV 요약 · HTML · 병합 (TEST-RENEW-STEP01-R01).

  python3 tools/coverage_report.py <출력 폴더> <a.lcov> [b.lcov ...]

여러 LCOV 를 주면 실행 횟수를 더해 병합한다 (같은 소스에서 측정한 결과끼리만).
출력: coverage.lcov, summary.md, index.html. 측정할 수 없는 지표는 N/A.
"""
import html
import sys
from pathlib import Path


def empty(path):
    return {"path": path, "lines": {}, "functions": {}, "calls": {}, "branches": {}}


def parse(source):
    files, cur = {}, None
    for raw in Path(source).read_text(encoding="utf-8").splitlines():
        tag, _, value = raw.strip().partition(":")
        if tag == "SF":
            cur = files.setdefault(value, empty(value))
        elif cur is None:
            continue
        elif tag == "DA":
            line, hits = value.split(",")[:2]
            cur["lines"][int(line)] = cur["lines"].get(int(line), 0) + int(hits)
        elif tag == "FN":
            line, name = value.split(",", 1)
            cur["functions"][name] = int(line)
        elif tag == "FNDA":
            hits, name = value.split(",", 1)
            cur["calls"][name] = cur["calls"].get(name, 0) + int(hits)
        elif tag == "BRDA":
            line, block, arm, taken = value.split(",")
            key = (int(line), int(block), int(arm))
            cur["branches"][key] = add_taken(cur["branches"].get(key), None if taken == "-" else int(taken))
    return list(files.values())


def add_taken(a, b):
    """None = 분기 줄에 도달하지 않음 (LCOV '-')."""
    if a is None:
        return b
    return a if b is None else a + b


def merge(reports):
    files = {}
    for report in reports:
        for entry in report:
            cur = files.get(entry["path"])
            if cur is None:
                cur = files[entry["path"]] = empty(entry["path"])
            elif (set(cur["lines"]) != set(entry["lines"]) or cur["functions"] != entry["functions"]
                  or set(cur["branches"]) != set(entry["branches"])):
                raise ValueError(f"서로 다른 소스의 결과는 병합할 수 없음: {entry['path']}")
            for line, hits in entry["lines"].items():
                cur["lines"][line] = cur["lines"].get(line, 0) + hits
            cur["functions"].update(entry["functions"])
            for name, hits in entry["calls"].items():
                cur["calls"][name] = cur["calls"].get(name, 0) + hits
            for key, taken in entry["branches"].items():
                cur["branches"][key] = add_taken(cur["branches"].get(key), taken)
    return list(files.values())


def relativize(files, root):
    """실행마다 다른 사본 경로를 저장소 기준 상대 경로로 바꾼다."""
    prefix = Path(root).as_posix().rstrip("/") + "/"
    for entry in files:
        path = entry["path"].replace("\\", "/")
        if path.startswith("res://"):
            path = path[len("res://"):]
        elif path.lower().startswith(prefix.lower()):
            path = path[len(prefix):]
        entry["path"] = path


def counts(entry):
    return {
        "LH": sum(1 for h in entry["lines"].values() if h), "LF": len(entry["lines"]),
        "BRH": sum(1 for t in entry["branches"].values() if t), "BRF": len(entry["branches"]),
        "FNH": sum(1 for n in entry["functions"] if entry["calls"].get(n)), "FNF": len(entry["functions"]),
    }


def totals(entries):
    result = dict.fromkeys(("LH", "LF", "BRH", "BRF", "FNH", "FNF"), 0)
    for entry in entries:
        for key, value in counts(entry).items():
            result[key] += value
    return result


def pct(hit, found):
    return "N/A" if not found else f"{100.0 * hit / found:.1f}%"


def cells(c):
    return (f"{c['LH']}/{c['LF']} ({pct(c['LH'], c['LF'])}) | {c['BRH']}/{c['BRF']} ({pct(c['BRH'], c['BRF'])}) | "
            f"{c['FNH']}/{c['FNF']} ({pct(c['FNH'], c['FNF'])})")


def totals_table(files):
    return f"| 범위 | 파일 | Line | Branch | Function |\n|---|---:|---:|---:|---:|\n| 전체 | {len(files)} | {cells(totals(files))} |"


def module_of(path):
    return path.rsplit("/", 1)[0] if "/" in path else "."


def summary(files):
    header = "| {} | {} | Line | Branch | Function |\n|---|---:|---:|---:|---:|"
    out = ["## 전체\n", totals_table(files), "\n## 모듈별\n", header.format("모듈", "파일")]
    for module in sorted({module_of(f["path"]) for f in files}):
        group = [f for f in files if module_of(f["path"]) == module]
        out.append(f"| {module} | {len(group)} | {cells(totals(group))} |")
    zero = [f["path"] for f in files if f["lines"] and not any(f["lines"].values())]
    out.append("\n## 미실행 파일 (적중 0)\n")
    out.extend([f"- `{p}`" for p in sorted(zero)] or ["없음"])
    out.extend(["\n## 파일별\n", header.format("파일", "실행 줄")])
    for entry in sorted(files, key=lambda f: f["path"]):
        c = counts(entry)
        out.append(f"| {entry['path']} | {c['LH']} | {cells(c)} |")
    return "\n".join(out) + "\n"


def lcov_text(files):
    out = []
    for entry in sorted(files, key=lambda f: f["path"]):
        c = counts(entry)
        out += ["TN:", f"SF:{entry['path']}"]
        out += [f"FN:{line},{name}" for name, line in entry["functions"].items()]
        out += [f"FNDA:{entry['calls'].get(name, 0)},{name}" for name in entry["functions"]]
        out += [f"FNF:{c['FNF']}", f"FNH:{c['FNH']}"]
        out += [f"BRDA:{l},{b},{a},{'-' if t is None else t}" for (l, b, a), t in sorted(entry["branches"].items())]
        out += [f"BRF:{c['BRF']}", f"BRH:{c['BRH']}"]
        out += [f"DA:{line},{hits}" for line, hits in sorted(entry["lines"].items())]
        out += [f"LF:{c['LF']}", f"LH:{c['LH']}", "end_of_record"]
    return "\n".join(out) + "\n"


def hit_keys(files):
    """적중한 (지표, 파일, 식별자) 집합."""
    keys = set()
    for f in files:
        keys.update(("L", f["path"], line) for line, hits in f["lines"].items() if hits)
        keys.update(("B", f["path"], key) for key, taken in f["branches"].items() if taken)
        keys.update(("F", f["path"], name) for name in f["functions"] if f["calls"].get(name))
    return keys


def stage_table(results):
    """results: (이름, 테스트 수, 실패 수, 초, 파일 목록). 고유 기여 = 그 러너에서만 적중."""
    hits = {name: hit_keys(files) for name, *_, files in results}
    out = ["| 러너 | tests | failed | 초 | Line | Branch | Function | 고유 L / B / F |", "|---|---:|---:|---:|---|---|---|---:|"]
    for name, tests, failed, seconds, files in results:
        others = set().union(*[v for k, v in hits.items() if k != name])
        only = [sum(1 for key in hits[name] - others if key[0] == kind) for kind in "LBF"]
        out.append(f"| {name} | {tests} | {failed} | {seconds:.0f} | {cells(totals(files))} | {only[0]} / {only[1]} / {only[2]} |")
    return "\n".join(out)


def write_all(files, outdir, stages=None):
    outdir = Path(outdir)
    outdir.mkdir(parents=True, exist_ok=True)
    text = summary(files)
    if stages:
        text = f"## 러너별\n\n{stages}\n\n{text}"
    (outdir / "coverage.lcov").write_text(lcov_text(files), encoding="utf-8")
    (outdir / "summary.md").write_text(text, encoding="utf-8")
    (outdir / "index.html").write_text(
        '<!doctype html><meta charset="utf-8"><title>커버리지</title>'
        f'<pre style="white-space:pre-wrap">{html.escape(text)}</pre>', encoding="utf-8")


def main():
    if len(sys.argv) < 3:
        print(__doc__)
        return 2
    try:
        files = merge([parse(p) for p in sys.argv[2:]])
    except (OSError, ValueError) as error:
        print(f"[coverage] 병합 실패: {error}", file=sys.stderr)
        return 3
    write_all(files, sys.argv[1])
    print(totals_table(files))
    return 0


if __name__ == "__main__":
    sys.exit(main())
