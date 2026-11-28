@echo off
setlocal
call "%~dp0CONFIGURE_ANGEL.bat"
if errorlevel 1 exit /b 1
echo Close native Angel and finish chats and model operations before backing up.
choice /C YN /M "Stop the Docker stack and copy persistent Angel data"
if errorlevel 2 exit /b 0
rem docker compose -p alpha-angel-ai stop (CPU); native session is stopped too.
call "%~dp0STOP_ANGEL.bat"
if errorlevel 1 exit /b 1
for /f %%T in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd-HHmmss-fff"') do set "STAMP=%%T"
if not defined STAMP exit /b 1
set "BACKUP=%USERPROFILE%\Alpha_Angel_Backups\%STAMP%"
robocopy "%ANGEL_HOST_DATA%" "%BACKUP%" /E /XJ /R:1 /W:1
if errorlevel 8 (echo Backup failed. Review output.& pause & exit /b 1)
echo Backup copied to %BACKUP%. Checking SQLite integrity in a temporary isolated container...
docker run --rm --network none --mount "type=bind,source=%BACKUP%,target=/backup,readonly" alpha-angel-ai:5.0.0-docker-alpha3 python validate_backup.py /backup
if errorlevel 1 (echo Backup files retained, but database integrity is not verified. Stack remains stopped.& pause & exit /b 1)
echo SQLite backup validated. Stack remains stopped. Model weights are not included.
pause
exit /b 0
