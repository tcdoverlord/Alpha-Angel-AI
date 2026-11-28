@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 goto fail
if exist "%ANGEL_HOST_DATA%/native-ollama-alpha3.json" (echo Stop the native AMD session using STOP_AMD.bat first.& goto fail)
if exist "%ANGEL_HOST_DATA%/native-ollama-watch-alpha3.json" (echo Stop the AMD supervisor first.& goto fail)
powershell -NoProfile -Command "if(Get-Process -Name 'ollama*' -ErrorAction SilentlyContinue){exit 1}"
if errorlevel 1 (echo Quit native Windows Ollama before using Docker CPU mode.& goto fail)
rem External volume must be explicitly created if absent. Existing volumes are never removed.
for /f "tokens=*" %%V in ('powershell -NoProfile -Command "(ConvertFrom-Json -InputObject ((docker compose -p alpha-angel-ai config --format json) -join [Environment]::NewLine)).volumes.models.name"') do set "MODEL_VOLUME=%%V"
if not defined MODEL_VOLUME (echo Could not resolve configured model volume.& goto fail)
docker volume inspect "%MODEL_VOLUME%" >nul 2>&1
if errorlevel 1 (
 echo Model volume "%MODEL_VOLUME%" does not exist. A new empty volume will be created.
 docker volume create "%MODEL_VOLUME%"
 if errorlevel 1 goto fail
)
docker compose -p alpha-angel-ai build angel
if errorlevel 1 goto fail
docker compose -p alpha-angel-ai up -d --no-build --wait
if errorlevel 1 goto fail
docker compose -p alpha-angel-ai exec -T ollama ollama list
if errorlevel 1 goto fail
echo Alpha 3 CPU installation complete. Use Docker Desktop Start/Stop for routine operation.
start "" "http://127.0.0.1:8765/"
exit /b 0
:fail
echo Installation failed. Run DIAGNOSE_ANGEL.bat.
pause
exit /b 1
