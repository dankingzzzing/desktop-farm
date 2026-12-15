@echo off
setlocal DisableDelayedExpansion
if defined FARM_ENGINE goto validate_engine
if exist "%~dp0tmp\godot_path.txt" set /p "FARM_ENGINE="<"%~dp0tmp\godot_path.txt"
if defined FARM_ENGINE goto validate_engine
if exist "%~dp0Godot_v4.7.2-stable_win64.exe" set "FARM_ENGINE=%~dp0Godot_v4.7.2-stable_win64.exe"
if not defined FARM_ENGINE for %%G in (Godot_v4.7.2-stable_win64.exe) do set "FARM_ENGINE=%%~$PATH:G"
if not defined FARM_ENGINE for %%G in (godot.exe) do set "FARM_ENGINE=%%~$PATH:G"
:validate_engine
if not defined FARM_ENGINE goto missing_engine
if not exist "%FARM_ENGINE%" goto missing_engine
start "" "%FARM_ENGINE%" --editor --path "%~dp0." %*
exit /b %errorlevel%
:missing_engine
echo Godot was not found. Set FARM_ENGINE or put the Godot executable path in tmp\godot_path.txt.
pause
exit /b 1
