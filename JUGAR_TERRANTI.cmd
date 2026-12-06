@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0verificar.ps1" -Play
if errorlevel 1 pause
