@echo off
cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -File "manage-sync-tasks.ps1"
pause
