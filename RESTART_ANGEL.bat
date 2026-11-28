@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 exit /b 1
if exist "%ANGEL_HOST_DATA%/native-ollama-alpha3.json" (
 docker compose -f compose.amd.yaml restart angel
 exit /b
)
call "%~dp0STOP_ANGEL.bat"
if errorlevel 1 exit /b 1
call "%~dp0START_CPU.bat"
exit /b %errorlevel%
