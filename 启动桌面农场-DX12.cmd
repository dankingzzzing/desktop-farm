@echo off
setlocal DisableDelayedExpansion
call "%~dp0scripts\ensure_imports.cmd"
if errorlevel 1 exit /b 1
start "" "%FARM_ENGINE%" --rendering-driver d3d12 --path "%~dp0." %*
exit /b %errorlevel%
