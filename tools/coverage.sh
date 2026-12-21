#!/usr/bin/env bash
# GDScript 커버리지 측정 (TEST-RENEW-STEP01 · P03). 저장소 루트에서: tools/coverage.sh
# 도구: gdUnit4 Coverage 1.0.1 (MIT) + gdcov 실행기 (패치된 Godot 4.7.2, Linux) + gdUnit4 v6.2.3.
# 도구 파일은 .coverage-tools/ 에 받는다 (저장소 추적 제외, 버전 · 체크섬 고정).
# 측정은 저장소 사본 (.coverage-tools/run/) 에서 한다. 원본 project.godot · addons 는 바꾸지 않는다.
# 환경 변수: COVERAGE_TESTS=res://tests/coverage/ (측정할 테스트 경로, 기본 래퍼 스위트 전체)
#            COVERAGE_OUT=coverage-out (결과 폴더), DISPLAY 가 없으면 xvfb-run 을 쓴다 (gdUnit4 는 헤드리스 불가).
# 종료 코드: 0 = 테스트 통과 + 측정 완료 (고아 노드 경고 101 포함, 경고는 출력), 그 밖 = 실패 (아래 설명 참고).
set -uo pipefail
cd "$(dirname "$0")/.."

TOOLS=".coverage-tools"
OUT="${COVERAGE_OUT:-coverage-out}"
TESTS="${COVERAGE_TESTS:-res://tests/coverage/}"
# 고정 버전 · 체크섬
GDCOV_NAME="gdcov-4.7.2-stable"
GDCOV_URL="https://github.com/godot-gdunit-labs/gdUnit4-coverage/releases/download/gdcov-4.7.2-stable/gdcov-4.7.2-stable-linux-x86_64.zip"
GDCOV_SHA="2cf60565b5641242cc18093c9be69a86e165bb4c9b71527e23379b9691d962f1"
GDUNIT_REPO="https://github.com/godot-gdunit-labs/gdUnit4"
GDUNIT_TAG="v6.2.3"
GDUNIT_COMMIT="f2e4f8679ebd28e27ef523a4fb7b09e8337bfce9"
COVADDON_URL="https://store.godotengine.org/asset/mikeschulze/gdunit4-test-coverage/download/9233/"
COVADDON_SHA="a8600402a682e6247fe172af67eea6735c51f6dfac4f05af16db06bf28deb7cc"

fail() { echo "[coverage] 실패: $*" >&2; exit 1; }
check_sha() { echo "$2  $1" | sha256sum -c --status || fail "체크섬 불일치: $1"; }

mkdir -p "$TOOLS"
GODOT="$TOOLS/gdcov/$GDCOV_NAME"
if [ ! -x "$GODOT" ]; then
  echo "[coverage] gdcov 실행기 받는 중"
  curl -fsSL -o "$TOOLS/gdcov.zip" "$GDCOV_URL" || fail "gdcov 다운로드"
  check_sha "$TOOLS/gdcov.zip" "$GDCOV_SHA"
  mkdir -p "$TOOLS/gdcov" && unzip -q -o "$TOOLS/gdcov.zip" -d "$TOOLS/gdcov" && chmod +x "$GODOT" || fail "gdcov 압축 해제"
fi
if [ ! -d "$TOOLS/gdUnit4/addons/gdUnit4" ]; then
  rm -rf "$TOOLS/gdUnit4"
  echo "[coverage] gdUnit4 $GDUNIT_TAG 받는 중"
  rm -rf "$TOOLS/gdUnit4-src"
  GIT_LFS_SKIP_SMUDGE=1 git clone -q --depth 1 --branch "$GDUNIT_TAG" "$GDUNIT_REPO" "$TOOLS/gdUnit4-src" || fail "gdUnit4 clone"
  [ "$(git -C "$TOOLS/gdUnit4-src" rev-parse HEAD)" = "$GDUNIT_COMMIT" ] || fail "gdUnit4 커밋 불일치"
  mkdir -p "$TOOLS/gdUnit4/addons" && cp -r "$TOOLS/gdUnit4-src/addons/gdUnit4" "$TOOLS/gdUnit4/addons/" || fail "gdUnit4 복사"
fi
if [ ! -d "$TOOLS/gdunit4_coverage" ]; then
  echo "[coverage] gdUnit4 Coverage 1.0.1 받는 중"
  curl -fsSL -o "$TOOLS/coverage-addon.zip" "$COVADDON_URL" || fail "coverage 애드온 다운로드"
  check_sha "$TOOLS/coverage-addon.zip" "$COVADDON_SHA"
  unzip -q -o "$TOOLS/coverage-addon.zip" -d "$TOOLS/cov-addon-src" || fail "coverage 애드온 압축 해제"
  cp -r "$TOOLS/cov-addon-src/addons/gdunit4_coverage" "$TOOLS/gdunit4_coverage" || fail "coverage 애드온 복사"
fi

# 측정용 사본 (원본 저장소 · 설정 변경 없음)
RUN="$TOOLS/run"
rm -rf "$RUN" && mkdir -p "$RUN"
tar --exclude=./.git --exclude=./.coverage-tools --exclude=./coverage-out --exclude=./reports -cf - . | tar -xf - -C "$RUN" || fail "사본 생성"
mkdir -p "$RUN/addons"
cp -r "$TOOLS/gdUnit4/addons/gdUnit4" "$RUN/addons/" && cp -r "$TOOLS/gdunit4_coverage" "$RUN/addons/" || fail "애드온 배치"
python3 - "$RUN/project.godot" <<'PY' || fail "사본 project.godot 설정"
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s += ('\n[editor_plugins]\n\nenabled=PackedStringArray("res://addons/gdUnit4/plugin.cfg", '
      '"res://addons/gdunit4_coverage/plugin.cfg")\n\n[gdunit4_coverage]\n\n'
      'filter/include_paths=PackedStringArray("res://autoload/", "res://scripts/")\n'
      'filter/exclude_paths=PackedStringArray("res://addons/gdUnit4/", "res://addons/gdunit4_coverage/", "res://tests/")\n'
      'export/lcov_path="res://coverage-run.lcov"\n')
open(p, "w", encoding="utf-8").write(s)
PY

GODOT_ABS="$(pwd)/$GODOT"
"$GODOT_ABS" --headless --path "$RUN" --import >/dev/null 2>&1 || true
# 실행 (헤드리스 불가이므로 가상 화면)
if [ -n "${DISPLAY:-}" ]; then WRAP=(); else WRAP=(xvfb-run -a); fi
"${WRAP[@]}" "$GODOT_ABS" --path "$RUN" -s -d --ignore-error-breaks \
  res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a "$TESTS" -- --gdunit4-coverage
code=$?

mkdir -p "$OUT"
if [ -f "$RUN/coverage-run.lcov" ]; then
  cp "$RUN/coverage-run.lcov" "$OUT/coverage.lcov"
  python3 tools/coverage_report.py "$OUT/coverage.lcov" "$OUT" || echo "[coverage] 요약 생성 실패"
else
  echo "[coverage] 측정 실패: LCOV 파일이 생성되지 않음 (종료 코드 $code)"
  exit 1
fi

case "$code" in
  0)   echo "[coverage] 테스트 통과 · 측정 완료"; exit 0 ;;
  101) echo "[coverage] 테스트 통과 · 측정 완료 (고아 노드 경고 101: 테스트가 노드를 해제하지 않음)"; exit 0 ;;
  100) echo "[coverage] 테스트 실패 (종료 코드 100)"; exit 100 ;;
  105) echo "[coverage] 스크립트 오류로 중단 (종료 코드 105)"; exit 105 ;;
  *)   echo "[coverage] 실행 실패 (종료 코드 $code: 측정 · 환경 문제 가능)"; exit "$code" ;;
esac
