@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul
rem Normal gameplay; only the save directory points to this checkout.
set "J7_SLOT=%~dp0tmp\j7-play"
if not exist "%J7_SLOT%\" mkdir "%J7_SLOT%"
if not exist "%J7_SLOT%\" exit /b 1
call "%~dp0启动桌面农场.cmd" -- "--save-dir=%J7_SLOT%"
exit /b %errorlevel%
