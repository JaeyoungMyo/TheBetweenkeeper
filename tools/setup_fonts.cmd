@echo off
rem 메이플스토리 서체 원본을 assets\fonts\Maplestory 에 복사한다. 원본은 저장소에 없다 (라이선스 · 외부 동봉 승인 조건).
rem 사용법: tools\setup_fonts.cmd "C:\받은경로\MaplestoryFont_TTF"   (Maplestory Bold.ttf, Maplestory Light.ttf 가 있는 폴더)
if "%~1"=="" (
  echo 사용법: tools\setup_fonts.cmd "서체 TTF 가 있는 폴더"
  exit /b 1
)
set "DEST=%~dp0..\assets\fonts\Maplestory"
if not exist "%DEST%" mkdir "%DEST%"
copy /Y "%~1\Maplestory Bold.ttf" "%DEST%\" >nul || goto :fail
copy /Y "%~1\Maplestory Light.ttf" "%DEST%\" >nul || goto :fail
echo 서체 복사 완료: %DEST%
exit /b 0
:fail
echo 복사 실패: "%~1" 안에 Maplestory Bold.ttf, Maplestory Light.ttf 가 있는지 확인하세요.
exit /b 1
