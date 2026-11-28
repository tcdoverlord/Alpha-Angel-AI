@echo off
cd /d "%~dp0"
if not exist ".env" (
 copy /Y ".env.example" ".env" >nul
 if errorlevel 1 exit /b 1
)
rem Respect explicit environment overrides and the existing .env paths.
for /f "usebackq tokens=1,* delims==" %%A in (".env") do (
 if /i "%%A"=="ANGEL_HOST_DATA" if not defined ANGEL_HOST_DATA set "ANGEL_HOST_DATA=%%B"
 if /i "%%A"=="ANGEL_HOST_MODELS" if not defined ANGEL_HOST_MODELS set "ANGEL_HOST_MODELS=%%B"
)
if not defined ANGEL_HOST_DATA set "ANGEL_HOST_DATA=%USERPROFILE%/Angel_AI_Standalone"
if not defined ANGEL_HOST_MODELS set "ANGEL_HOST_MODELS=%USERPROFILE%/.ollama/models"
docker info >nul 2>&1
if errorlevel 1 (echo Start Docker Desktop and wait for its engine to be ready.& exit /b 1)
if not exist "%ANGEL_HOST_DATA%" mkdir "%ANGEL_HOST_DATA%"
if errorlevel 1 exit /b 1
if not exist "%ANGEL_HOST_MODELS%/blobs" (echo Existing Ollama model folder not found. Check ANGEL_HOST_MODELS in .env.& exit /b 1)
if not exist "%ANGEL_HOST_MODELS%/manifests" (echo Model manifests not found. Check ANGEL_HOST_MODELS in .env.& exit /b 1)
docker compose -p alpha-angel-ai config --quiet
exit /b %errorlevel%
