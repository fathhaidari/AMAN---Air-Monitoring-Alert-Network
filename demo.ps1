param([string]$Xampp='C:\xampp',[int]$Port=8077,[int]$DbPort=33317,[switch]$FullStack)
$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
if ($FullStack -and ($Xampp -ne 'C:\xampp' -or $DbPort -ne 33317)) {
    throw 'Nagios lokal memakai C:\xampp dan port 33317.'
}
if ($FullStack -and (Get-NetTCPConnection -State Listen -LocalPort 8078,8089 -ErrorAction SilentlyContinue)) {
    throw 'Port 8078 atau 8089 sedang aktif. Periksa demo yang sudah berjalan.'
}
$bin="$Xampp\mysql\bin"
$php="$Xampp\php\php.exe"
$dir=Join-Path $env:LOCALAPPDATA "AMAN-Demo"
New-Item -ItemType Directory -Force $dir | Out-Null
$env:AMAN_HOST='127.0.0.1'
$env:AMAN_PORT="$DbPort"
$env:AMAN_USER='aman'
if (!(Test-Path "$dir\password")) {
    [guid]::NewGuid().ToString('N') | Set-Content "$dir\password" -Encoding ascii
}
$env:AMAN_PASSWORD=(Get-Content "$dir\password").Trim()
if (Get-NetTCPConnection -State Listen -LocalPort $DbPort -ErrorAction SilentlyContinue) {
    throw "Port $DbPort sedang dipakai. Periksa apakah demo sudah aktif."
}
if (!(Test-Path "$dir\data\mysql")) {
    [guid]::NewGuid().ToString('N') | Set-Content "$dir\admin-password" -Encoding ascii
    $admin=(Get-Content "$dir\admin-password").Trim()
    & "$bin\mariadb-install-db.exe" "--datadir=$dir\data" "--password=$admin" "--port=$DbPort"
    if ($LASTEXITCODE) { throw "Inisialisasi MariaDB gagal" }
}
function Start-AmanProcess($exe,$params,$name) {
    Start-Process -FilePath $exe -ArgumentList $params -WindowStyle Hidden -RedirectStandardError "$dir\$name.err" -RedirectStandardOutput "$dir\$name.log" -PassThru
}
$admin=$env:AMAN_PASSWORD
if (Test-Path "$dir\admin-password") { $admin=(Get-Content "$dir\admin-password").Trim() }
$env:MYSQL_PWD=$admin
$db=Start-AmanProcess "$bin\mysqld.exe" "--no-defaults --datadir=`"$dir\data`" --bind-address=127.0.0.1 --port=$DbPort --innodb-buffer-pool-size=64M --console" 'db'
try {
    $conn=@('--no-defaults','-h127.0.0.1',"-P$DbPort",'-uroot')
    for($i=0;$i -lt 40;$i++) {
        Start-Sleep -Milliseconds 250
        if ($db.HasExited) { throw "Periksa $dir\db.err" }
        & "$bin\mysqladmin.exe" @conn ping 2>$null
        if (!$LASTEXITCODE) { break }
    }
    "CREATE DATABASE IF NOT EXISTS db_aman CHARACTER SET utf8mb4; CREATE USER IF NOT EXISTS 'aman'@'localhost' IDENTIFIED BY '$env:AMAN_PASSWORD'; GRANT SELECT,INSERT,UPDATE,CREATE,ALTER,INDEX,REFERENCES ON db_aman.* TO 'aman'@'localhost';" | & "$bin\mysql.exe" @conn
    if ($LASTEXITCODE) { throw "DB gagal" }
    & $php server/install.php
    if ($LASTEXITCODE) { throw "Skema gagal" }
    "REVOKE CREATE,ALTER,INDEX,REFERENCES ON db_aman.* FROM 'aman'@'localhost';" | & "$bin\mysql.exe" @conn
    if ($LASTEXITCODE) { throw "Pengaturan izin gagal" }
    Remove-Item Env:MYSQL_PWD
    $sim=Start-AmanProcess $php 'server/simulator.php' 'simulator'
    if ($FullStack) {
        $apache = & "$PSScriptRoot\infrastructure\apache-local.ps1" -Background
        Start-Sleep -Seconds 2
        if ($apache.HasExited -or $sim.HasExited) { throw "Periksa log di $dir" }
        Write-Host 'AMAN http://127.0.0.1:8078/ | Nagios http://127.0.0.1:8089/ | Ctrl+C untuk berhenti'
        & wsl.exe -d Ubuntu -e bash infrastructure/monitor-local.sh
        if ($LASTEXITCODE) { throw 'Nagios berhenti. Periksa WSL Ubuntu.' }
    } else {
        Write-Host "http://127.0.0.1:$Port/ (Ctrl+C untuk berhenti)"
        & $php -S "127.0.0.1:$Port" -t amanProject
    }
} finally {
    if ($apache -and !$apache.HasExited) { Stop-Process -Id $apache.Id }
    if ($sim -and !$sim.HasExited) { Stop-Process -Id $sim.Id }
    $env:MYSQL_PWD=$admin
    if (!$db.HasExited) { & "$bin\mysqladmin.exe" @conn shutdown }
    Remove-Item Env:MYSQL_PWD,Env:AMAN_PASSWORD -ErrorAction SilentlyContinue
}
