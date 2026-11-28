@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 exit /b 1
if exist "%ANGEL_HOST_DATA%/native-ollama-alpha3.json" (call "%~dp0STOP_AMD.bat" & exit /b)
if exist "%ANGEL_HOST_DATA%/native-ollama-watch-alpha3.json" (call "%~dp0STOP_AMD.bat" & exit /b)
docker compose -p alpha-angel-ai stop
exit /b %errorlevel%
