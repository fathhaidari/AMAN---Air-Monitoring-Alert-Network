@echo off
echo Username: nagiosadmin
findstr /B NAGIOS_PASS= "%LOCALAPPDATA%\AMAN-Docker\docker.env"
pause
