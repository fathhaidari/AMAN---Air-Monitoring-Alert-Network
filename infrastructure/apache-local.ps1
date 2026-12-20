param([string]$Xampp='C:\xampp',[int]$Port=8078,[int]$DbPort=33317,[switch]$Background)
$ErrorActionPreference='Stop'
$dir=Join-Path $env:LOCALAPPDATA 'AMAN-Demo'
$env:AMAN_HOST='127.0.0.1'
$env:AMAN_PORT="$DbPort"
$env:AMAN_USER='aman'
$env:AMAN_PASSWORD=(Get-Content "$dir\password").Trim()
$root=(Resolve-Path "$PSScriptRoot\..\amanProject").Path.Replace('\','/')
$env:Path="$Xampp\php;$env:Path"
$x=$Xampp.Replace('\','/')
$work=$dir.Replace('\','/')
$cfg=@"
ServerRoot "$x/apache"
ServerName 127.0.0.1
Listen 127.0.0.1:$Port
PidFile "$work/apache.pid"
ErrorLog "$work/apache.err"
LoadModule authz_core_module modules/mod_authz_core.so
LoadModule dir_module modules/mod_dir.so
LoadModule mime_module modules/mod_mime.so
LoadModule env_module modules/mod_env.so
LoadFile "$x/php/php8ts.dll"
LoadFile "$x/php/libpq.dll"
LoadFile "$x/php/libsqlite3.dll"
LoadModule php_module "$x/php/php8apache2_4.dll"
PHPIniDir "$x/php"
PassEnv AMAN_HOST AMAN_PORT AMAN_USER AMAN_PASSWORD
TypesConfig conf/mime.types
DocumentRoot "$root"
<Directory />
    Require all denied
</Directory>
<Directory "$root">
    Require all granted
    Options -Indexes
    DirectoryIndex index.php
    <FilesMatch "\.php$">
        SetHandler application/x-httpd-php
    </FilesMatch>
</Directory>
"@
[IO.File]::WriteAllText("$dir\httpd.conf",$cfg,[Text.UTF8Encoding]::new($false))
& "$Xampp\apache\bin\httpd.exe" -t -f "$dir\httpd.conf"
if($LASTEXITCODE){throw 'Konfigurasi Apache gagal'}
if ($Background) {
    return Start-Process -FilePath "$Xampp\apache\bin\httpd.exe" -ArgumentList "-f `"$dir\httpd.conf`" -X" -WindowStyle Hidden -PassThru
}
Write-Host "http://127.0.0.1:$Port/"
& "$Xampp\apache\bin\httpd.exe" -f "$dir\httpd.conf" -X
