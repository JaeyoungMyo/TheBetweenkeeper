@echo off
rem 테스트 실행 (Windows). 실제 APPDATA · LOCALAPPDATA 를 건드리지 않도록 임시 폴더로 바꾸고,
rem 일반 회귀와 저장 안전을 별도 프로세스로 실행한다. 각 단계의 종료 코드를 확인하며, 실패하면 뒤 단계를 건너뛴다.
rem 실패 종료 코드는 cleanup 뒤에도 그대로 돌려준다. 임시 폴더는 이 실행이 만든 경로만 지운다.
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

rem 임시 폴더 생성: 이 실행이 새로 만든 경로만 TMPROOT 에 둔다. 실패하면 중단한다
set "TMPROOT=%TEMP%\betweenkeeper-test-%RANDOM%%RANDOM%"
mkdir "%TMPROOT%" 2>nul
if not exist "%TMPROOT%\" (
  echo 임시 폴더를 만들지 못했습니다. 테스트를 실행하지 않습니다.
  set "TMPROOT="
  set "RC=9"
  goto cleanup
)
mkdir "%TMPROOT%\appdata" "%TMPROOT%\localappdata" "%TMPROOT%\home" 2>nul
if not exist "%TMPROOT%\home\" (
  set "RC=9"
  goto cleanup
)
set "APPDATA=%TMPROOT%\appdata"
set "LOCALAPPDATA=%TMPROOT%\localappdata"
set "USERPROFILE=%TMPROOT%\home"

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
if defined TMPROOT rd /s /q "%TMPROOT%" 2>nul
endlocal & exit /b %RC%
