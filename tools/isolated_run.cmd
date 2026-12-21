@echo off
rem 테스트 · 수동 도구 실행 래퍼 (Windows, DEF-05-01-B-R01 · R03). 실행마다 고유 루트를 만들고, 끝나면 자기 루트만 지운다.
rem 사용 (저장소 루트에서): tools\isolated_run.cmd -s res://tools/balance/run_balance.gd
rem   godot.cmd 가 --path 를 넣으므로 --path . 는 주지 않는다.
rem 루트 · 토큰 · 환경 설정이 하나라도 실패하면 Godot 을 실행하지 않는다.
rem 정상 게임 실행 (run_game.cmd) 에는 쓰지 않는다.
setlocal
set "RC=0"
set "TMPROOT="
set "BK_TEST_TOKEN="
set "BK_ISO_RESULT="
if "%~1"=="" goto usage

rem 격리 루트가 LOCALAPPDATA 를 바꾸기 전에 Godot 위치를 먼저 찾는다 (godot.cmd 가 LOCALAPPDATA 로 찾음)
if not defined GODOT for /d %%D in ("%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_*") do for %%F in ("%%D\Godot*_console.exe") do set "GODOT=%%F"

call "%~dp0isolation_lib.cmd" :make_root
if not "%BK_ISO_RESULT%"=="OK" goto no_root

rem 새 worktree · clone 은 .godot 클래스 캐시가 없어 파싱 오류가 난다. 없으면 import 를 먼저 한 번 돌린다
if exist "%~dp0..\.godot" goto run_command
echo [자동 import] .godot 가 없어 --import 를 먼저 실행한다
call "%~dp0godot.cmd" --headless --import >nul
set "RC=%ERRORLEVEL%"
if "%RC%"=="0" goto run_command
echo [자동 import] 실패 (종료 코드 %RC%). 요청한 명령을 실행하지 않습니다. 1>&2
goto cleanup

:run_command
call "%~dp0godot.cmd" %*
set "RC=%ERRORLEVEL%"
goto cleanup

:usage
echo 사용: tools\isolated_run.cmd ^<godot 인자...^>
endlocal & exit /b 2

:no_root
echo 격리 루트 생성 실패: 실행하지 않음
set "RC=9"
goto cleanup

:cleanup
rem 자기 루트만 지운다. 표식 · 경로 확인이 맞을 때만 rd 한다. 아니면 남기고 실패로 돌려준다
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
