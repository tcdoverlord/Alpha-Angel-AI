@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 exit /b 1
start "" "http://127.0.0.1:8765/"
echo Open Model Manager to download, update, select or remove local models.
