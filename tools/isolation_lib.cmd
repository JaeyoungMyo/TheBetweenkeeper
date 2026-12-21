@echo off
rem 테스트 격리 공통 루틴 (DEF-05-01-B-R01 · R03, Windows). 직접 실행하지 않고 call 로 쓴다.
rem 사용: call "%~dp0isolation_lib.cmd" :make_root  -> 성공 시 BK_ISO_RESULT=OK, TMPROOT · BK_TEST_TOKEN · BK_TEST_ROOT 설정
rem       call "%~dp0isolation_lib.cmd" :own_check   -> 토큰 표식이 맞으면 BK_ISO_RESULT=OK
rem 결과는 ERRORLEVEL 과 BK_ISO_RESULT 두 가지로 돌려준다. 호출부는 BK_ISO_RESULT 를 블록 밖에서 확인한다 (파싱 시점 확장 방지).
rem 루트는 TEMP 아래 mkdir 이 새로 만든 경로만 쓴다. APPDATA · LOCALAPPDATA · USERPROFILE 도 루트 안으로 돌린다.
rem call "파일" :라벨 은 라벨로 바로 가지 않고 첫 줄부터 실행되므로, 첫 인자인 라벨로 직접 넘어간다
if not "%~1"=="" goto %~1
goto :eof

:make_root
set "BK_ISO_RESULT=FAIL"
set "TMPROOT="
set "BK_TEST_TOKEN="
set "BK_TEST_ROOT="
set "TRY=0"
:mk_try
set /a TRY+=1
if %TRY% GTR 10 goto mk_fail
set "CAND=%TEMP%\betweenkeeper-test-%RANDOM%%RANDOM%"
mkdir "%CAND%" 2>nul
if errorlevel 1 goto mk_try
set "TMPROOT=%CAND%"
mkdir "%TMPROOT%\appdata" 2>nul
if errorlevel 1 goto mk_fail
mkdir "%TMPROOT%\localappdata" 2>nul
if errorlevel 1 goto mk_fail
mkdir "%TMPROOT%\home" 2>nul
if errorlevel 1 goto mk_fail
for /f "usebackq delims=" %%T in (`powershell -NoProfile -Command "[guid]::NewGuid().ToString('N')"`) do set "BK_TEST_TOKEN=%%T"
if not defined BK_TEST_TOKEN goto mk_fail
> "%TMPROOT%\owner.token" echo %BK_TEST_TOKEN%
if errorlevel 1 goto mk_fail
set "APPDATA=%TMPROOT%\appdata"
set "LOCALAPPDATA=%TMPROOT%\localappdata"
set "USERPROFILE=%TMPROOT%\home"
set "BK_TEST_ROOT=%TMPROOT%"
set "BK_ISO_RESULT=OK"
exit /b 0

:mk_fail
set "BK_ISO_RESULT=FAIL"
exit /b 1

:own_check
set "BK_ISO_RESULT=FAIL"
if not defined TMPROOT exit /b 1
if not defined BK_TEST_TOKEN exit /b 1
echo %TMPROOT%| findstr /i /c:"betweenkeeper-test-" >nul
if errorlevel 1 exit /b 1
if not exist "%TMPROOT%\owner.token" exit /b 1
findstr /x /c:"%BK_TEST_TOKEN%" "%TMPROOT%\owner.token" >nul 2>&1
if errorlevel 1 exit /b 1
set "BK_ISO_RESULT=OK"
exit /b 0
