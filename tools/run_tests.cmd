@echo off
rem 테스트 실행 (Windows, DEF-05-01-B-R01 · R03). 실행마다 고유 루트를 만들어 APPDATA · LOCALAPPDATA · USERPROFILE 을 그 안으로 돌린다.
rem 일반 회귀와 저장 안전을 별도 프로세스로 실행한다. 각 단계의 종료 코드를 확인하며, 실패하면 뒤 단계를 건너뛴다.
rem 루트 · 토큰 · 환경 설정 실패 시 Godot 을 실행하지 않는다.
rem 정리는 이 실행이 만든 루트 중 표식 · 경로 확인이 맞는 것만 지운다. 아니면 남기고 실패로 돌려준다.
rem 범위 차이: 재실행 검증 (restart_probe) 과 scene 체인 (chain_probe) 은 이 cmd 에 없다 (verify_all.sh 에서만 실행). 기록 필요.
setlocal
set "RC=0"
set "TMPROOT="
set "BK_TEST_TOKEN="
set "BK_ISO_RESULT="

rem Godot 위치는 실제 LOCALAPPDATA 에서 먼저 찾아 고정한다 (격리 뒤에는 찾지 못한다)
if not defined GODOT for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%F in ("%%D\Godot*_console.exe") do set "GODOT=%%F"
if not defined GODOT goto no_godot
if not defined TEMP goto no_temp

call "%~dp0isolation_lib.cmd" :make_root
if not "%BK_ISO_RESULT%"=="OK" goto no_root

call "%~dp0godot.cmd" --headless --import >nul
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" goto cleanup

call "%~dp0godot.cmd" --headless -s res://tests/run_tests.gd
set "RC=%ERRORLEVEL%"
if not "%RC%"=="0" goto cleanup

call "%~dp0godot.cmd" --headless -s res://tests/save_safety/run_save_safety.gd
set "RC=%ERRORLEVEL%"
goto cleanup

:no_godot
echo Godot not found. Set GODOT.
set "RC=1"
goto cleanup

:no_temp
echo TEMP 경로가 없습니다. 테스트를 실행하지 않습니다.
set "RC=9"
goto cleanup

:no_root
echo 격리 루트를 만들지 못했습니다. 테스트를 실행하지 않습니다.
set "RC=9"
goto cleanup

:cleanup
rem 이 실행이 만든 TMPROOT 만, 표식 · 경로 확인이 맞을 때만 지운다
if not defined TMPROOT goto done
call "%~dp0isolation_lib.cmd" :own_check
if not "%BK_ISO_RESULT%"=="OK" goto keep
rd /s /q "%TMPROOT%" 2>nul
if exist "%TMPROOT%" goto rm_fail
goto done

:keep
echo [정리] 소유 표식 또는 경로 확인 실패로 남김: %TMPROOT%
if "%RC%"=="0" set "RC=1"
goto done

:rm_fail
echo [정리] 삭제 실패 (남김): %TMPROOT%
if "%RC%"=="0" set "RC=1"
goto done

:done
endlocal & exit /b %RC%
