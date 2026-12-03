@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-and-Run.ps1"
if errorlevel 1 (
  echo.
  echo Installation or launch failed. Review the error above.
  pause
  exit /b 1
)
endlocal
