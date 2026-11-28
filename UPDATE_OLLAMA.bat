@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 exit /b 1
if exist "%ANGEL_HOST_DATA%/native-ollama-alpha3.json" (echo Native AMD mode uses the Windows Ollama installation. Stop AMD first and update native Ollama separately.& exit /b 1)
if exist "%ANGEL_HOST_DATA%/native-ollama-watch-alpha3.json" (echo Stop the AMD supervisor first.& exit /b 1)
echo Finish any active chat or model download before continuing.
choice /C YN /M "Update the configured Ollama image and restart inference"
if errorlevel 2 exit /b 0
docker compose -p alpha-angel-ai pull ollama
if errorlevel 1 exit /b 1
docker compose -p alpha-angel-ai up -d --no-deps --wait ollama
exit /b %errorlevel%
