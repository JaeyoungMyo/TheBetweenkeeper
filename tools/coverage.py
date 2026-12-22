#!/usr/bin/env python3
"""GDScript 커버리지 측정 (TEST-RENEW-STEP01-R01). Linux · Windows 공용. 사용법: tools/coverage/README.md

  tools/coverage.sh            (Linux)
  tools\\coverage.cmd           (Windows)

환경 변수
  TEST_ONLY, TEST_CATEGORY  공식 실행기와 같은 테스트 선택
  COVERAGE_INCLUDE          측정할 res:// 경로 (쉼표 구분, 기본 res://autoload/,res://scripts/)
  COVERAGE_OUT              결과 폴더 (기본 coverage-out)
  COVERAGE_TOOLS            도구 폴더 (기본 .coverage-tools)
  COVERAGE_TIMEOUT          실행 제한 시간 초 (기본 1800)

종료 코드
  0  테스트 통과 + 측정 완료
  1  테스트 실패 (failed != 0, SCRIPT ERROR 등 공식 게이트와 같은 기준)
  2  사용 오류 (없는 TEST_CATEGORY, 일치하는 테스트 0개)
  3  측정 · 도구 · 환경 실패 (테스트 결과를 판정할 수 없거나 LCOV 없음)
"""
import hashlib
import os
import platform
import re
import secrets
import shutil
import stat
import subprocess
import sys
import tempfile
import urllib.request
import zipfile
from pathlib import Path

import coverage_report

ROOT = Path(__file__).resolve().parent.parent
MEASURE_ERROR = 3

GDCOV_BASE = "https://github.com/godot-gdunit-labs/gdUnit4-coverage/releases/download/gdcov-4.7.2-stable/"
GDCOV = {  # 고정 버전 · SHA-256 (gdUnit4 Coverage 릴리스 manifest.json 기준)
    "Linux": ("gdcov-4.7.2-stable-linux-x86_64.zip",
              "2cf60565b5641242cc18093c9be69a86e165bb4c9b71527e23379b9691d962f1",
              "gdcov-4.7.2-stable"),
    "Windows": ("gdcov-4.7.2-stable-windows-x86_64.zip",
                "4a665804035481e429893edf765e5fac876baebbcdbfda1f8374e51c24c1b7b1",
                "gdcov-4.7.2-stable.exe"),
}
ADDON_URL = "https://store.godotengine.org/asset/mikeschulze/gdunit4-test-coverage/download/9233/"
ADDON_SHA = "a8600402a682e6247fe172af67eea6735c51f6dfac4f05af16db06bf28deb7cc"
# 플러그인의 GDScript 는 gdUnit4 를 참조하므로 네이티브 확장만 사본에 넣는다
ADDON_PARTS = ("gdunit4_coverage.gdextension", "bin", "LICENSE", "THIRD_PARTY_NOTICES.md")
LOG_FAILURES = re.compile(r"SCRIPT ERROR|LOAD FAIL|PROBE_FAIL|ISOLATION_FAIL")
SUMMARY = re.compile(r"PBT seed=\d+ tests=(\d+) failed=(\d+)")


class MeasureError(Exception):
    pass


def fetch(url: str, sha: str, dest: Path) -> None:
    if dest.exists() and hashlib.sha256(dest.read_bytes()).hexdigest() == sha:
        return
    print(f"[coverage] 받는 중: {dest.name}", flush=True)
    part = dest.with_name(f"{dest.name}.{os.getpid()}.part")
    try:
        with urllib.request.urlopen(url, timeout=600) as response, open(part, "wb") as out:
            shutil.copyfileobj(response, out)
        got = hashlib.sha256(part.read_bytes()).hexdigest()
        if got != sha:
            raise MeasureError(f"체크섬 불일치: {dest.name} ({got})")
        os.replace(part, dest)
    except OSError as error:
        raise MeasureError(f"다운로드 실패: {url} ({error})") from error
    finally:
        part.unlink(missing_ok=True)


def prepare_tools(tools: Path):
    system = platform.system()
    if system not in GDCOV or platform.machine().lower() not in ("x86_64", "amd64"):
        raise MeasureError(f"지원하지 않는 환경: {system} {platform.machine()}")
    archive, sha, binary = GDCOV[system]
    tools.mkdir(parents=True, exist_ok=True)
    fetch(GDCOV_BASE + archive, sha, tools / archive)
    fetch(ADDON_URL, ADDON_SHA, tools / "coverage-addon.zip")
    runner = tools / "gdcov" / binary
    if not runner.exists():
        unpack(tools / archive, tools / "gdcov")
        runner.chmod(runner.stat().st_mode | stat.S_IEXEC)
    addon = tools / "addon"
    if not addon.exists():
        unpack(tools / "coverage-addon.zip", addon)
    return runner, addon / "addons" / "gdunit4_coverage"


def unpack(archive: Path, dest: Path) -> None:
    """임시 폴더에 푼 뒤 옮긴다 (동시 실행이 반쯤 풀린 파일을 보지 않게)."""
    staging = Path(tempfile.mkdtemp(prefix=dest.name + "-", dir=dest.parent))
    with zipfile.ZipFile(archive) as zf:
        zf.extractall(staging)
    try:
        staging.rename(dest)
    except OSError:
        shutil.rmtree(staging)  # 다른 실행이 먼저 만들었다


def make_copy(run: Path, addon: Path, skip: set) -> None:
    def ignore(folder, names):
        if Path(folder) != ROOT:
            return []
        return [n for n in names if n in (".git", ".godot", "reports") or (ROOT / n).resolve() in skip]

    shutil.copytree(ROOT, run, ignore=ignore, symlinks=True, dirs_exist_ok=True)
    target = run / "addons" / "gdunit4_coverage"
    target.mkdir(parents=True)
    for name in ADDON_PARTS:
        source = addon / name
        if source.is_dir():
            shutil.copytree(source, target / name)
        else:
            shutil.copy2(source, target / name)


def configure(project: Path, include: list) -> None:
    quoted = ", ".join(f'"{p}"' for p in include)
    block = (
        "\n[gdunit4_coverage]\n\n"
        f"filter/include_paths=PackedStringArray({quoted})\n"
        'filter/exclude_paths=PackedStringArray("res://addons/", "res://tests/", "res://tools/")\n'
    )
    with open(project, "a", encoding="utf-8") as fh:
        fh.write(block)


def isolated_env(base: Path) -> dict:
    """tools/isolation_lib.* 와 같은 계약: 고유 루트 + 소유 토큰, user:// 는 루트 안."""
    token = secrets.token_hex(24)
    for name in ("data", "config", "home", "appdata", "localappdata"):
        (base / name).mkdir()
    (base / "owner.token").write_text(token + "\n", encoding="utf-8")
    env = dict(os.environ, BK_TEST_ROOT=str(base), BK_TEST_TOKEN=token)
    if platform.system() == "Windows":
        env.update(APPDATA=str(base / "appdata"), LOCALAPPDATA=str(base / "localappdata"),
                   USERPROFILE=str(base / "home"))
    else:
        env.update(XDG_DATA_HOME=str(base / "data"), XDG_CONFIG_HOME=str(base / "config"), HOME=str(base / "home"))
    return env


def run_logged(command: list, env: dict, log: Path, timeout: int) -> int:
    with open(log, "wb") as out:
        try:
            return subprocess.run(command, env=env, stdout=out, stderr=subprocess.STDOUT, timeout=timeout).returncode
        except subprocess.TimeoutExpired:
            raise MeasureError(f"제한 시간 {timeout}초 초과")


def measure() -> int:
    tools = (ROOT / os.environ.get("COVERAGE_TOOLS", ".coverage-tools")).resolve()
    out = (ROOT / os.environ.get("COVERAGE_OUT", "coverage-out")).resolve()
    include = [p.strip() for p in os.environ.get("COVERAGE_INCLUDE", "res://autoload/,res://scripts/").split(",") if p.strip()]
    timeout = int(os.environ.get("COVERAGE_TIMEOUT", "1800"))
    runner, addon = prepare_tools(tools)
    out.mkdir(parents=True, exist_ok=True)
    for stale in ("coverage.lcov", "summary.md", "index.html", "run.log"):
        (out / stale).unlink(missing_ok=True)  # 이전 결과를 이번 결과로 읽지 않게

    with tempfile.TemporaryDirectory(prefix="betweenkeeper-test-") as temp:
        base = Path(temp).resolve()
        run = base / "project"
        make_copy(run, addon, {tools, out})
        configure(run / "project.godot", include)
        env = isolated_env(base)
        if run_logged([str(runner), "--headless", "--path", str(run), "--import"], env, out / "import.log", timeout) != 0:
            raise MeasureError(f"import 실패: {out / 'import.log'}")
        log = out / "run.log"
        code = run_logged([str(runner), "--headless", "--path", str(run), "-d", "--ignore-error-breaks",
                           "-s", "res://tests/coverage/coverage_runner.gd", "--", "--gdunit4-coverage"],
                          env, log, timeout)
        text = log.read_text(encoding="utf-8", errors="replace")
        lcov = run / "coverage-run.lcov"
        measured = lcov.is_file() and "COVERAGE_EXPORT error=0" in text
        if measured:
            files = coverage_report.parse(lcov)
            coverage_report.relativize(files, run)
            coverage_report.write_all(files, out)

    for line in text.splitlines():
        if line.startswith(("FAIL ", "COVERAGE_")) or LOG_FAILURES.search(line):
            print(line)
    summary = SUMMARY.findall(text)
    if code == 2:
        return 2
    if summary:
        print(f"[coverage] tests={summary[-1][0]} failed={summary[-1][1]} 실행기 종료 코드={code}")
    if (summary and summary[-1][1] != "0") or LOG_FAILURES.search(text):
        print(f"[coverage] 테스트 실패 (로그: {log})")
        return 1
    if summary and summary[-1][0] == "0":
        print("[coverage] 일치하는 테스트가 없음 (TEST_ONLY · TEST_CATEGORY 확인)", file=sys.stderr)
        return 2
    if code != 0 or not summary:
        raise MeasureError(f"실행기 비정상 종료 (코드 {code}, 요약 줄 {'있음' if summary else '없음'}). 로그: {log}")
    if not measured:
        raise MeasureError(f"LCOV 가 생성되지 않음. 로그: {log}")
    print(coverage_report.totals_table(files))
    print(f"[coverage] 테스트 통과 · 측정 완료: {out}")
    return 0


def main() -> int:
    try:
        return measure()
    except (MeasureError, OSError, zipfile.BadZipFile, ValueError) as error:
        print(f"[coverage] 측정 실패: {error}", file=sys.stderr)
        return MEASURE_ERROR


if __name__ == "__main__":
    sys.exit(main())
