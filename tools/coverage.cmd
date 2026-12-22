@echo off
rem GDScript coverage (Windows). Logic: tools\coverage.py, usage: tools\coverage\README.md
python "%~dp0coverage.py" %*
exit /b %ERRORLEVEL%
