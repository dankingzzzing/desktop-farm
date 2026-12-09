@echo off
setlocal
set "FARM_ENGINE=D:\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%FARM_ENGINE%" (
  echo Godot 4.7.2 editor was not found in D:\Godot.
  pause
  exit /b 1
)
start "" "%FARM_ENGINE%" --path "%~dp0." -- --creator %*
endlocal
