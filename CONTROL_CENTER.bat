@echo off
setlocal
cd /d "%~dp0"
:menu
cls
echo ========================================
echo  ALPHA ANGEL AI 5.0 - AMD ALPHA 3
echo ========================================
echo 1. Install / Upgrade CPU
echo 2. Start CPU
echo 3. Start native AMD Vulkan
echo 4. Stop AMD session
echo 5. Stop Angel
echo 6. Model Manager
echo 7. Backup memory
echo 8. AMD Diagnostics
echo 9. Docker Diagnostics
echo 0. Exit
choice /C 1234567890 /N /M "Select: "
if errorlevel 10 exit /b 0
if errorlevel 9 (call DIAGNOSE_ANGEL.bat& goto menu)
if errorlevel 8 (call DIAGNOSE_AMD.bat& goto menu)
if errorlevel 7 (call BACKUP_ANGEL.bat& goto menu)
if errorlevel 6 (call UPDATE_MODELS.bat& goto menu)
if errorlevel 5 (call STOP_ANGEL.bat& pause& goto menu)
if errorlevel 4 (call STOP_AMD.bat& pause& goto menu)
if errorlevel 3 (call START_AMD.bat& pause& goto menu)
if errorlevel 2 (call START_CPU.bat& pause& goto menu)
call INSTALL_ANGEL.bat
pause
goto menu
