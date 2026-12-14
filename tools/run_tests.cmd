@echo off
rem 테스트 실행 (Windows). 실제 AppData 를 건드리지 않도록 임시 APPDATA · LOCALAPPDATA 를 쓰고,
rem 일반 회귀와 저장 안전을 별도 프로세스로 나눠 실행한다. 각 종료 코드를 확인하며, 앞 단계가 실패하면 뒤 단계는 건너뛴다.
rem 실패 시 종료 코드를 그대로 돌려준다. 임시 폴더는 끝날 때 지운다.
setlocal
set "TMPROOT=%TEMP%\betweenkeeper-test-%RANDOM%%RANDOM%"
set "RC=0"
rem Godot 위치는 실제 LOCALAPPDATA 에서 먼저 찾아 고정한다 (격리 뒤에는 찾지 못하므로)
if not defined GODOT for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%F in ("%%D\Godot*_console.exe") do set "GODOT=%%F"
if not defined GODOT echo Godot not found. Set GODOT. & set "RC=1" & goto cleanup
mkdir "%TMPROOT%\appdata" "%TMPROOT%\localappdata" "%TMPROOT%\home" 2>nul
if not exist "%TMPROOT%\appdata" set "RC=9" & goto cleanup
set "APPDATA=%TMPROOT%\appdata"
set "LOCALAPPDATA=%TMPROOT%\localappdata"
set "USERPROFILE=%TMPROOT%\home"

call "%~dp0godot.cmd" --headless --import >nul
if errorlevel 1 set "RC=%errorlevel%" & goto cleanup

call "%~dp0godot.cmd" --headless -s res://tests/run_tests.gd
if errorlevel 1 set "RC=%errorlevel%" & goto cleanup

call "%~dp0godot.cmd" --headless -s res://tests/save_safety/run_save_safety.gd
if errorlevel 1 set "RC=%errorlevel%" & goto cleanup

:cleanup
rd /s /q "%TMPROOT%" 2>nul
endlocal & exit /b %RC%
