@echo off
rem Caller uses setlocal and receives FARM_ENGINE for the actual game.
set "FARM_ROOT=%~dp0.."
if not exist "%FARM_ROOT%\project.godot" exit /b 1
if defined FARM_ENGINE goto validate_engine
if exist "%FARM_ROOT%\tmp\godot_path.txt" set /p "FARM_ENGINE="<"%FARM_ROOT%\tmp\godot_path.txt"
if defined FARM_ENGINE goto validate_engine
set "GODOT_EXE=Godot_v4.7.2-stable_win64.exe"
if exist "%FARM_ROOT%\%GODOT_EXE%" set "FARM_ENGINE=%FARM_ROOT%\%GODOT_EXE%"
if not defined FARM_ENGINE for %%G in (%GODOT_EXE%) do set "FARM_ENGINE=%%~$PATH:G"
if not defined FARM_ENGINE if exist "%~d0\Godot\%GODOT_EXE%" set "FARM_ENGINE=%~d0\Godot\%GODOT_EXE%"
if not defined FARM_ENGINE for %%G in (godot.exe) do set "FARM_ENGINE=%%~$PATH:G"
:validate_engine
if not defined FARM_ENGINE goto missing_engine
if not exist "%FARM_ENGINE%" goto missing_engine
call :check_cache
if not errorlevel 1 exit /b 0
echo Preparing Godot assets. Please wait...
start "" /wait "%FARM_ENGINE%" --headless --path "%FARM_ROOT%" --import
if errorlevel 1 goto import_failed
call :check_cache
if errorlevel 1 goto import_failed
exit /b 0

:check_cache
powershell.exe -NoLogo -NoProfile -NonInteractive -Command ^
 "$ErrorActionPreference='Stop'; $root=$env:FARM_ROOT; $types='.glb','.jpg','.png','.svg','.webp','.ttf','.wav','.ogg';" ^
 "foreach ($file in [IO.Directory]::EnumerateFiles((Join-Path $root 'assets'), '*', [IO.SearchOption]::AllDirectories)) {" ^
 " if ([IO.Path]::GetExtension($file) -notin $types) {continue}; $meta=$file+'.import'; if (![IO.File]::Exists($meta)) {exit 2};" ^
 " foreach ($line in [IO.File]::ReadLines($meta)) {" ^
 "  if ($line -eq '[deps]') {break}; if ($line -eq 'valid=false') {exit 2};" ^
 "  if ($line -match '^path[^=]*=.res://(\.godot/imported/.+).$' -and ![IO.File]::Exists((Join-Path $root $Matches[1]))) {exit 2}" ^
 " }}; exit 0"
exit /b %errorlevel%

:import_failed
echo Godot could not import all game assets. Open project.godot in the editor to inspect import errors.
pause
exit /b 1

:missing_engine
echo Godot was not found. Set FARM_ENGINE or put the Godot executable path in tmp\godot_path.txt.
pause
exit /b 1
