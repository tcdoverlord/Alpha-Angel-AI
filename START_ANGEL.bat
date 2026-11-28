@echo off
rem CPU mode: docker compose -p alpha-angel-ai. For native GPU use START_AMD.bat.
call "%~dp0START_CPU.bat"
exit /b %errorlevel%
