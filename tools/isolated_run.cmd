@echo off
rem 테스트 · 수동 도구 실행 래퍼 (Windows, DEF-05-01-B-R01). 실행마다 고유 루트를 만들고, 끝나면 자기 루트만 지운다.
rem 사용 (저장소 루트에서): tools\isolated_run.cmd --headless --path . -s res://tools/balance/run_balance.gd
rem 정상 게임 실행 (run_game.cmd) 에는 쓰지 않는다.
setlocal
set "RC=0"
set "TMPROOT="
if "%~1"=="" (
  echo 사용: tools\isolated_run.cmd ^<godot 인자...^>
  endlocal & exit /b 2
)
call "%~dp0isolation_lib.cmd" :make_root
if errorlevel 1 (
  echo 격리 루트 생성 실패: 실행하지 않음
  set "RC=9"
  goto cleanup
)
call "%~dp0godot.cmd" %*
set "RC=%ERRORLEVEL%"
goto cleanup

:cleanup
rem 자기 루트만 지운다. 표식이 맞지 않으면 남기고 실패로 돌려준다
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
