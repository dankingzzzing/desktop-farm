@echo off
setlocal
set "FARM_ENGINE=D:\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%FARM_ENGINE%" (
  echo Godot 4.7.2 was not found in D:\Godot.
  echo Open project.godot with Godot 4.7.2 and press F5.
  pause
  exit /b 1
)
start "" "%FARM_ENGINE%" --path "%~dp0." %*
endlocal
