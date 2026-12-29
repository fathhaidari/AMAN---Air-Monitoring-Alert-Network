@echo off
cd /d "%~dp0"
docker info >nul 2>&1 || docker desktop start || exit /b 1
powershell -NoProfile -ExecutionPolicy Bypass -File infrastructure\update-docker.ps1
if errorlevel 1 exit /b 1
echo AMAN http://127.0.0.1:8088/
