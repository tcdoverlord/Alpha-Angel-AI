@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 exit /b 1
docker compose -p alpha-angel-ai ps -a
docker compose -p alpha-angel-ai logs --tail 50
docker compose -p alpha-angel-ai exec -T ollama ollama list
curl.exe -fsS --max-time 10 http://127.0.0.1:8765/api/identity
echo.
pause
