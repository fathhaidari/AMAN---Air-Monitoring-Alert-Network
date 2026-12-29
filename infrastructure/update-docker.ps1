$ErrorActionPreference='Stop'
$dir=Join-Path $env:LOCALAPPDATA 'AMAN-Docker'
$envFile=Join-Path $dir 'docker.env'
$admin=Join-Path $dir 'admin.txt'
New-Item -ItemType Directory -Force -Path $dir | Out-Null
function New-AmanSecret {
  $bytes=New-Object byte[] 18
  [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
  [Convert]::ToBase64String($bytes)
}
if (!(Test-Path $envFile)) {
  $volumes=docker volume ls --format '{{.Name}}'
  if ($LASTEXITCODE -or $volumes -contains 'aman-local_data') {
    throw 'Periksa Docker dan pulihkan docker.env untuk volume lama sebelum melanjutkan.'
  }
  'DB_PASS','ROOT_PASS','NAGIOS_PASS' | ForEach-Object { "$_=$(New-AmanSecret)" } | Set-Content -Encoding ascii $envFile
}
if (!(Test-Path $admin)) { New-AmanSecret | Set-Content -Encoding ascii $admin }
docker compose --env-file $envFile up -d --wait db
if ($LASTEXITCODE) {exit 1}
docker compose --env-file $envFile build web
if ($LASTEXITCODE) {exit 1}
Get-Content $admin | docker compose --env-file $envFile run --rm -T --no-deps web php server/bootstrap.php
if ($LASTEXITCODE) {exit 1}
docker compose --env-file $envFile up -d --wait
exit $LASTEXITCODE
