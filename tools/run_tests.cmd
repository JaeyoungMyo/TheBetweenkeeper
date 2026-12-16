@echo off
rem 테스트 실행 (Windows, DEF-05-01-B-R01). 실행마다 고유 루트를 만들어 APPDATA · LOCALAPPDATA · USERPROFILE 을 그 안으로 돌린다.
rem 일반 회귀와 저장 안전을 별도 프로세스로 실행한다. 각 단계의 종료 코드를 확인하며, 실패하면 뒤 단계를 건너뛴다.
rem 정리는 이 실행이 만든 루트 중 소유 표식이 맞는 것만 지운다. 표식이 맞지 않으면 남기고 실패로 돌려준다.
rem 범위 차이: 재실행 검증 (restart_probe) 과 scene 체인 (chain_probe) 은 이 cmd 에 없다 (verify_all.sh 에서만 실행). 기록 필요.
setlocal
set "RC=0"
set "TMPROOT="

rem Godot 위치는 실제 LOCALAPPDATA 에서 먼저 찾아 고정한다 (격리 뒤에는 찾지 못한다)
if not defined GODOT for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%F in ("%%D\Godot*_console.exe") do set "GODOT=%%F"
if not defined GODOT (
  echo Godot not found. Set GODOT.
  set "RC=1"
  goto cleanup
)
if not defined TEMP (
  echo TEMP 경로가 없습니다. 테스트를 실행하지 않습니다.
  set "RC=9"
  goto cleanup
)

call "%~dp0isolation_lib.cmd" :make_root
if errorlevel 1 (
  echo 격리 루트를 만들지 못했습니다. 테스트를 실행하지 않습니다.
  set "RC=9"
  goto cleanup
)

call "%~dp0godot.cmd" --headless --import >nul
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" goto cleanup

call "%~dp0godot.cmd" --headless -s res://tests/run_tests.gd
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" goto cleanup

call "%~dp0godot.cmd" --headless -s res://tests/save_safety/run_save_safety.gd
set "RC=%ERRORLEVEL%"
goto cleanup

:cleanup
rem 이 실행이 만든 TMPROOT 만, 소유 표식이 맞을 때만 지운다
if defined TMPROOT (
  call "%~dp0isolation_lib.cmd" :own_check
  if errorlevel 1 (
    echo [정리] 표식 확인 실패로 남김: %TMPROOT%
    if "%RC%"=="0" set "RC=1"
  ) else (
    rd /s /q "%TMPROOT%" 2>nul
    if exist "%TMPROOT%" (
      echo [정리] 삭제 실패 (남김): %TMPROOT%
      if "%RC%"=="0" set "RC=1"
    )
  )
)
endlocal & exit /b %RC%
