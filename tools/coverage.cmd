@echo off
setlocal EnableDelayedExpansion
rem GDScript 커버리지 측정 - Windows (TEST-RENEW-STEP01 P03). 저장소 루트에서: tools\coverage.cmd
rem tools/coverage.sh 와 같은 고정 버전 · 체크섬 · 절차를 쓴다. 도구는 .coverage-tools\ 에, 결과는 coverage-out\ 에 둔다.
rem 측정은 저장소 사본 (.coverage-tools\run\) 에서 하므로 원본 project.godot · addons 는 바뀌지 않는다.
rem 환경 변수: COVERAGE_TESTS=res://tests/coverage/   COVERAGE_OUT=coverage-out
rem 종료 코드: 0 = 테스트 통과 + 측정 완료 (고아 노드 경고 101 포함), 100 = 테스트 실패, 105 = 스크립트 오류, 그 밖 = 측정 · 환경 실패
cd /d "%~dp0.."

set "TOOLS=.coverage-tools"
if "%COVERAGE_OUT%"=="" set "COVERAGE_OUT=coverage-out"
if "%COVERAGE_TESTS%"=="" set "COVERAGE_TESTS=res://tests/coverage/"
set "GDCOV_NAME=gdcov-4.7.2-stable"
set "GDCOV_URL=https://github.com/godot-gdunit-labs/gdUnit4-coverage/releases/download/gdcov-4.7.2-stable/gdcov-4.7.2-stable-windows-x86_64.zip"
set "GDCOV_SHA=4a665804035481e429893edf765e5fac876baebbcdbfda1f8374e51c24c1b7b1"
set "GDUNIT_REPO=https://github.com/godot-gdunit-labs/gdUnit4"
set "GDUNIT_TAG=v6.2.3"
set "GDUNIT_COMMIT=f2e4f8679ebd28e27ef523a4fb7b09e8337bfce9"
set "COVADDON_URL=https://store.godotengine.org/asset/mikeschulze/gdunit4-test-coverage/download/9233/"
set "COVADDON_SHA=a8600402a682e6247fe172af67eea6735c51f6dfac4f05af16db06bf28deb7cc"

if not exist "%TOOLS%" mkdir "%TOOLS%"

if not exist "%TOOLS%\gdcov\%GDCOV_NAME%.exe" (
  echo [coverage] gdcov 실행기 받는 중
  curl -fsSL -o "%TOOLS%\gdcov.zip" "%GDCOV_URL%" || goto fail_download
  call :check_sha "%TOOLS%\gdcov.zip" "%GDCOV_SHA%" || goto fail
  powershell -NoProfile -Command "Expand-Archive -Force '%TOOLS%\gdcov.zip' '%TOOLS%\gdcov'" || goto fail
)

if not exist "%TOOLS%\gdUnit4\addons\gdUnit4" (
  echo [coverage] gdUnit4 %GDUNIT_TAG% 받는 중
  if exist "%TOOLS%\gdUnit4-src" rmdir /s /q "%TOOLS%\gdUnit4-src"
  set GIT_LFS_SKIP_SMUDGE=1
  git clone -q --depth 1 --branch %GDUNIT_TAG% %GDUNIT_REPO% "%TOOLS%\gdUnit4-src" || goto fail
  for /f %%h in ('git -C "%TOOLS%\gdUnit4-src" rev-parse HEAD') do set "GOT_COMMIT=%%h"
  if not "!GOT_COMMIT!"=="%GDUNIT_COMMIT%" echo [coverage] gdUnit4 커밋 불일치 & goto fail
  mkdir "%TOOLS%\gdUnit4\addons" 2>nul
  xcopy /e /i /q "%TOOLS%\gdUnit4-src\addons\gdUnit4" "%TOOLS%\gdUnit4\addons\gdUnit4" || goto fail
)

if not exist "%TOOLS%\gdunit4_coverage" (
  echo [coverage] gdUnit4 Coverage 1.0.1 받는 중
  curl -fsSL -o "%TOOLS%\coverage-addon.zip" "%COVADDON_URL%" || goto fail_download
  call :check_sha "%TOOLS%\coverage-addon.zip" "%COVADDON_SHA%" || goto fail
  powershell -NoProfile -Command "Expand-Archive -Force '%TOOLS%\coverage-addon.zip' '%TOOLS%\cov-addon-src'" || goto fail
  xcopy /e /i /q "%TOOLS%\cov-addon-src\addons\gdunit4_coverage" "%TOOLS%\gdunit4_coverage" || goto fail
)

rem 측정용 사본 (원본 저장소 · 설정 변경 없음)
set "RUN=%TOOLS%\run"
if exist "%RUN%" rmdir /s /q "%RUN%"
mkdir "%RUN%"
tar --exclude=./.git --exclude=./.coverage-tools --exclude=./coverage-out --exclude=./reports -cf - . | tar -xf - -C "%RUN%" || goto fail
mkdir "%RUN%\addons" 2>nul
xcopy /e /i /q "%TOOLS%\gdUnit4\addons\gdUnit4" "%RUN%\addons\gdUnit4" || goto fail
xcopy /e /i /q "%TOOLS%\gdunit4_coverage" "%RUN%\addons\gdunit4_coverage" || goto fail
python tools\coverage_prepare.py "%RUN%\project.godot" || goto fail

set "GODOT=%CD%\%TOOLS%\gdcov\%GDCOV_NAME%.exe"
"%GODOT%" --headless --path "%CD%\%RUN%" --import >nul 2>&1

rem 실행 (데스크톱 세션 필요: gdUnit4 는 헤드리스를 거부한다)
"%GODOT%" --path "%CD%\%RUN%" -s -d --ignore-error-breaks res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a "%COVERAGE_TESTS%" -- --gdunit4-coverage
set "CODE=%ERRORLEVEL%"

if not exist "%COVERAGE_OUT%" mkdir "%COVERAGE_OUT%"
if not exist "%RUN%\coverage-run.lcov" (
  echo [coverage] 측정 실패: LCOV 파일이 생성되지 않음 ^(종료 코드 %CODE%^)
  exit /b 1
)
copy /y "%RUN%\coverage-run.lcov" "%COVERAGE_OUT%\coverage.lcov" >nul
python tools\coverage_report.py "%COVERAGE_OUT%\coverage.lcov" "%COVERAGE_OUT%" || echo [coverage] 요약 생성 실패

if "%CODE%"=="0" (echo [coverage] 테스트 통과 · 측정 완료 & exit /b 0)
if "%CODE%"=="101" (echo [coverage] 테스트 통과 · 측정 완료 ^(고아 노드 경고 101^) & exit /b 0)
if "%CODE%"=="100" (echo [coverage] 테스트 실패 ^(종료 코드 100^) & exit /b 100)
if "%CODE%"=="105" (echo [coverage] 스크립트 오류로 중단 ^(종료 코드 105^) & exit /b 105)
echo [coverage] 실행 실패 ^(종료 코드 %CODE%: 측정 · 환경 문제 가능^)
exit /b %CODE%

:check_sha
for /f "skip=1 tokens=1" %%s in ('certutil -hashfile %~1 SHA256') do (
  if /i not "%%s"=="%~2" (echo [coverage] 체크섬 불일치: %~1 & exit /b 1)
  exit /b 0
)
exit /b 1

:fail_download
echo [coverage] 다운로드 실패
exit /b 1

:fail
echo [coverage] 실패: 위 단계 확인
exit /b 1
