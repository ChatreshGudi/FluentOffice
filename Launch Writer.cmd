@echo off
setlocal
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -File "%~dp0bin\stylized-writer-preview.ps1" -DesktopAcrylic
set "writer_exit=%errorlevel%"
if not "%writer_exit%"=="0" pause
exit /b %writer_exit%
