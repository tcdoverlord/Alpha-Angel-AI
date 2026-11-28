@echo off
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0START_AMD.ps1" -HostNetworking
set "rc=%errorlevel%"
if not "%rc%"=="0" pause
exit /b %rc%
