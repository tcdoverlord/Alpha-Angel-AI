@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 goto fail
if exist "%ANGEL_HOST_DATA%/native-ollama-alpha3.json" (echo Stop the managed AMD session using STOP_AMD.bat first.& goto fail)
if exist "%ANGEL_HOST_DATA%/native-ollama-watch-alpha3.json" (echo Stop the AMD supervisor first.& goto fail)
powershell -NoProfile -Command "if(Get-Process -Name 'ollama*' -ErrorAction SilentlyContinue){exit 1}"
if errorlevel 1 (echo Quit native Windows Ollama before sharing its model library.& goto fail)
docker compose -f compose.yaml -p alpha-angel-ai up -d --no-build --wait
if errorlevel 1 goto fail
start "" "http://127.0.0.1:8765/"
exit /b 0
:fail
echo CPU startup failed. Run INSTALL_ANGEL.bat if Alpha 3 image is missing.
pause
exit /b 1
