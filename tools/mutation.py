#!/usr/bin/env python3
"""결함 주입 (mutation) 검증 도구. 사용법은 tools/mutation/README.md.

저장소 밖 임시 사본에서만 제품 코드를 바꾼다. 테스트는 사본의 tools/isolated_run.sh 로 돌려
실제 user:// 를 건드리지 않는다.
"""
import argparse, json, os, re, shutil, signal, subprocess, sys, tempfile, time
from pathlib import Path

VERSION = "1.0.0"
ROOT = Path(__file__).resolve().parent.parent
DEFS = ROOT / "tools/mutation/mutations.json"
PRODUCT = ("scripts/", "autoload/", "scenes/", "data/", "project.godot")
GENERAL = "res://tests/run_tests.gd"
SAFETY = "res://tests/save_safety/run_save_safety.gd"


class ToolError(Exception):
    def __init__(self, code, msg):
        super().__init__(msg)
        self.code = code


def git(*args):
    return subprocess.check_output(["git", "-C", str(ROOT), *args], text=True)


def load_defs(path, only_ids, only_module):
    defs = json.loads(Path(path).read_text(encoding="utf-8"))["mutations"]
    ids = [d["id"] for d in defs]
    if len(ids) != len(set(ids)):
        raise ToolError(3, "변이 ID 중복")
    unknown = set(only_ids) - set(ids)
    if unknown:
        raise ToolError(3, "없는 변이 ID: " + ", ".join(sorted(unknown)))
    out = [d for d in defs if (not only_ids or d["id"] in only_ids) and (not only_module or d["module"] == only_module)]
    if not out:
        raise ToolError(3, "선택된 변이 없음")
    return out


def check_match(base, d):
    """바꿀 곳이 정확히 한 곳인지 확인한다. 아니면 아무것도 바꾸지 않고 중단."""
    if not d["file"].startswith(PRODUCT):
        raise ToolError(3, f"{d['id']}: 제품 코드가 아닌 파일 {d['file']}")
    p = base / d["file"]
    if not p.is_file():
        raise ToolError(3, f"{d['id']}: 파일 없음 {d['file']}")
    n = p.read_text(encoding="utf-8").count(d["find"])
    if n != 1:
        raise ToolError(3, f"{d['id']}: 적용 위치가 {n}곳 (1곳이어야 함)")


def make_copy(dst):
    for rel in git("ls-files", "-co", "--exclude-standard", "-z").split("\0"):
        src = ROOT / rel
        if rel and src.is_file() and not rel.startswith((".coverage-tools/", "aidlc-docs/")):
            target = dst / rel
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copyfile(src, target)
            shutil.copymode(src, target)


def run(copy, cmd, env, limit):
    """(종료 코드 또는 None=시간 초과, 출력). 시간 초과면 프로세스 그룹째 끝낸다."""
    p = subprocess.Popen(["tools/isolated_run.sh", *cmd], cwd=copy, env={**os.environ, **env},
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT, start_new_session=True)
    try:
        out, _ = p.communicate(timeout=limit)
        return p.returncode, out.decode("utf-8", "replace")
    except subprocess.TimeoutExpired:
        os.killpg(p.pid, signal.SIGKILL)
        out, _ = p.communicate()
        return None, out.decode("utf-8", "replace")


def selections(d):
    out = [("save_safety", "")] if d.get("save_safety") else []
    return out + [("general", t) for t in d.get("tests", [])]


def run_selection(copy, sel, godot, limit):
    kind, only = sel
    script = SAFETY if kind == "save_safety" else GENERAL
    env = {"TEST_ONLY": only} if kind == "general" else {}
    return run(copy, [godot, "--headless", "--path", ".", "-s", script], env, limit)


def classify(code, out):
    """KILLED 는 테스트 Assertion 실패 (FAIL 줄) 만. 파싱 · 런타임 · 환경 오류는 INVALID."""
    fails = [l for l in out.splitlines() if l.startswith("FAIL ") and "cannot load" not in l]
    if code is None:
        return "TIMEOUT", fails
    if re.search(r"Parse Error|Failed to load script|Compile Error|cannot load", out):
        return "INVALID", ["파싱 · 로드 오류"]
    if fails:
        return "KILLED", fails
    if code == 0 and "SCRIPT ERROR" not in out and re.search(r"tests=[1-9]\d* failed=0", out):
        return "SURVIVED", []
    err = next((l for l in out.splitlines() if "SCRIPT ERROR" in l), f"종료 코드 {code}, 테스트 결과 없음")
    return "INVALID", ["Assertion 이 아닌 실패: " + err.strip()]


def main():
    ap = argparse.ArgumentParser(description="결함 주입 검증")
    ap.add_argument("--id", action="append", default=[], help="돌릴 변이 ID (여러 번)")
    ap.add_argument("--module", help="save | settlement | gameplay")
    ap.add_argument("--full", action="store_true", help="관련 테스트 대신 두 러너 전체로 판정")
    ap.add_argument("--list", action="store_true")
    ap.add_argument("--check", action="store_true", help="적용 위치만 확인")
    ap.add_argument("--timeout", type=int, default=600)
    ap.add_argument("--defs", default=str(DEFS))
    ap.add_argument("--out", help="요약을 남길 디렉터리 (기본: 새 임시 디렉터리)")
    ap.add_argument("--godot", default=os.environ.get("GODOT", "godot"))
    a = ap.parse_args()
    defs = load_defs(a.defs, a.id, a.module)
    if a.list:
        for d in defs:
            print(f"{d['id']}  {d['module']:<10} {d['desc']}")
        return 0
    for d in defs:
        check_match(ROOT, d)
    if a.check:
        print(f"적용 위치 확인: {len(defs)}건 모두 1곳")
        return 0
    dirty = [l for l in git("status", "--porcelain").splitlines() if l[3:].startswith(PRODUCT)]
    if dirty:
        raise ToolError(3, "커밋되지 않은 제품 코드 변경이 있어 중단: " + dirty[0])
    sha = git("rev-parse", "HEAD").strip()
    godot_ver = subprocess.check_output([a.godot, "--version"], text=True).strip()
    started = time.time()
    results = []
    with tempfile.TemporaryDirectory(prefix="bk_mutation_") as tmp:
        copy = Path(tmp) / "repo"
        make_copy(copy)
        code, out = run(copy, [a.godot, "--headless", "--path", ".", "--import"], {}, a.timeout)
        if code != 0:
            raise ToolError(2, "사본 import 실패\n" + out[-800:])
        if a.full:
            for d in defs:
                d["tests"], d["save_safety"] = [""], True
        for sel in sorted({s for d in defs for s in selections(d)}):
            code, out = run_selection(copy, sel, a.godot, a.timeout)
            if classify(code, out)[0] != "SURVIVED":
                raise ToolError(2, f"정상 코드 기준 테스트 실패: {sel}\n" + out[-1500:])
            print(f"기준 통과: {sel[0]} {sel[1]}", flush=True)
        for d in defs:
            target = copy / d["file"]
            original = target.read_bytes()
            check_match(copy, d)
            t0 = time.time()
            status, detail, ran = "NOT RUN", [], []
            try:
                target.write_text(original.decode("utf-8").replace(d["find"], d["replace"]), encoding="utf-8")
                for sel in selections(d):
                    status, detail = classify(*run_selection(copy, sel, a.godot, a.timeout))
                    ran.append(f"{sel[0]}:{sel[1] or '*'}")
                    if status != "SURVIVED":
                        break
            finally:
                target.write_bytes(original)
            if status == "SURVIVED" and d.get("equivalent"):
                status, detail = "EQUIVALENT", [d["equivalent"]]
            results.append({"id": d["id"], "module": d["module"], "desc": d["desc"], "status": status,
                            "ran": ran, "detail": [x[:300] for x in detail[:4]], "seconds": round(time.time() - t0, 1)})
            print(f"{d['id']} {status} {d['desc']} ({results[-1]['seconds']}s)", flush=True)
    write_summary(a.out, sha, godot_ver, a.full, results, time.time() - started)
    return 1 if any(r["status"] in ("SURVIVED", "TIMEOUT", "INVALID", "NOT RUN") for r in results) else 0


def write_summary(out_dir, sha, godot_ver, full, results, seconds):
    out = Path(out_dir or tempfile.mkdtemp(prefix="bk_mutation_out_"))
    out.mkdir(parents=True, exist_ok=True)
    count = {s: sum(r["status"] == s for r in results) for s in ("KILLED", "SURVIVED", "EQUIVALENT", "INVALID", "TIMEOUT", "NOT RUN")}
    valid = count["KILLED"] + count["SURVIVED"] + count["TIMEOUT"]
    rate = f"{count['KILLED']}/{valid}" + (f" ({100 * count['KILLED'] / valid:.1f}%)" if valid else "")
    head = {"base_sha": sha, "tool_version": VERSION, "godot": godot_ver, "scope": "full" if full else "related",
            "seconds": round(seconds), "counts": count, "valid_kill_rate": rate}
    (out / "summary.json").write_text(json.dumps({**head, "results": results}, ensure_ascii=False, indent=1), encoding="utf-8")
    lines = [f"# 결함 주입 결과", "", f"- 기준 SHA: {sha}", f"- 도구 {VERSION} · Godot {godot_ver} · 범위 {head['scope']} · {head['seconds']}초",
             f"- 유효 변이 탐지율: {rate}", f"- {count}", "", "| ID | 판정 | 변이 | 실패한 테스트 |", "|---|---|---|---|"]
    for r in results:
        first = r["detail"][0].split("::")[-1][:110].replace("|", "/") if r["detail"] else ""
        lines.append(f"| {r['id']} | {r['status']} | {r['desc']} | {first} |")
    (out / "summary.md").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"유효 변이 탐지율 {rate} · {count}\n요약: {out}/summary.md")


if __name__ == "__main__":
    try:
        sys.exit(main())
    except ToolError as e:
        print(f"중단: {e}", file=sys.stderr)
        sys.exit(e.code)
