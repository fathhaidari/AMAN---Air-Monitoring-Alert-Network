@echo off
setlocal
cd /d "%~dp0" || exit /b 1
set "dir=%LOCALAPPDATA%\AMAN-Docker"
set "envfile=%dir%\docker.env"

:menu
cls
echo ==================================
echo          AMAN - Panel Docker
echo ==================================
echo [1] Jalankan AMAN
echo [2] Hentikan AMAN
echo [3] Update Docker dari kode lokal
echo [4] Buka MariaDB
echo [5] Lihat akun admin
echo [6] Lihat akun Nagios
echo [7] Status server
echo [0] Keluar
echo ==================================
choice /c 12345670 /n /m "Pilih menu: "
if errorlevel 255 exit /b 1
if errorlevel 8 exit /b 0
if errorlevel 7 goto status
if errorlevel 6 goto nagios
if errorlevel 5 goto admin
if errorlevel 4 goto database
if errorlevel 3 goto update
if errorlevel 2 goto stop
if errorlevel 1 goto start
exit /b 0

:docker
docker info >nul 2>&1 && exit /b 0
docker desktop start
exit /b %errorlevel%

:start
call :docker || goto failed
if not exist "%envfile%" goto build
for %%S in (aman-db aman-web aman-simulator aman-nagios) do (
  docker container inspect %%S >nul 2>&1 || goto build
)
docker compose --env-file "%envfile%" up -d --wait --no-build || goto failed
goto links

:update
call :docker || goto failed
:build
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0infrastructure\update-docker.ps1" || goto failed
:links
echo AMAN    http://127.0.0.1:8088/
echo Nagios  http://127.0.0.1:8089/nagios/
goto back

:stop
if not exist "%envfile%" goto missing
docker compose --env-file "%envfile%" stop || goto failed
echo AMAN berhenti. Data MariaDB tetap tersimpan.
goto back

:database
if not exist "%envfile%" goto missing
echo Ketik EXIT; untuk kembali.
docker compose --env-file "%envfile%" exec db sh -c "exec mariadb -uaman -p$MARIADB_PASSWORD db_aman" || goto failed
goto menu

:admin
if not exist "%dir%\admin.txt" goto missing
echo Email: admin@aman.local
echo Kata sandi:
type "%dir%\admin.txt"
goto back

:nagios
if not exist "%envfile%" goto missing
echo Username: nagiosadmin
findstr /B NAGIOS_PASS= "%envfile%" || goto missing
goto back

:status
if not exist "%envfile%" goto missing
docker compose --env-file "%envfile%" ps -a || goto failed
echo API sensor:
curl.exe -sS --max-time 6 http://127.0.0.1:8088/api/index.php?action=health
echo.
goto back

:missing
echo Kredensial lokal tidak ditemukan. Untuk instalasi pertama pilih 1.
goto back
:failed
echo Perintah gagal. Periksa Docker Desktop dan pesan di atas.
:back
pause
goto menu
