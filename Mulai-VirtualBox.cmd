@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File infrastructure\virtualbox.ps1 start
pause
