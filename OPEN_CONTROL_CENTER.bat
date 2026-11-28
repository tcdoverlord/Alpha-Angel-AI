@echo off
cd /d "%~dp0"
powershell -NoProfile -STA -File "%~dp0CONTROL_CENTER.ps1"
if errorlevel 1 (echo PowerShell control panel could not open. Use CONTROL_CENTER.bat or sign the script according to your policy.& pause)
