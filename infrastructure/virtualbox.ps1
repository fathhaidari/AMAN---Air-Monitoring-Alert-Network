param([ValidateSet('start','status','stop','password')][string]$Action='start')
$ErrorActionPreference='Stop'
$v="$env:ProgramFiles\Oracle\VirtualBox\VBoxManage.exe"
$dir="$env:LOCALAPPDATA\AMAN-VBox"
if ($Action -eq 'password') {
    $credential=Import-Clixml "$dir\nagios.xml"
    Write-Host "Nagios | $($credential.UserName)"
    Write-Host $credential.GetNetworkCredential().Password
    return
}
function Get-AmanVmState($name) {
    $info=& $v showvminfo $name --machinereadable
    if ($LASTEXITCODE) {throw "VM $name tidak ditemukan"}
    return (($info | Where-Object { $_ -like 'VMState=*' }) -split '"')[1]
}
function Wait-AmanHttp($url,$auth) {
    for ($i=0;$i -lt 90;$i++) {
        try {
            $r=Invoke-WebRequest -UseBasicParsing -TimeoutSec 4 -Uri $url -Headers $auth
            if ($r.StatusCode -eq 200) {return $r.Content}
        } catch {}
        Start-Sleep -Seconds 2
    }
    throw "Belum siap: $url"
}
if ($Action -eq 'stop') {
    foreach ($name in 'aman-monitor','aman-web','aman-db') {
        if ((Get-AmanVmState $name) -ne 'running') {continue}
        & $v controlvm $name acpipowerbutton
        for ($i=0;$i -lt 60 -and (Get-AmanVmState $name) -ne 'poweroff';$i++) {Start-Sleep 2}
        if ((Get-AmanVmState $name) -ne 'poweroff') {throw "Periksa shutdown $name"}
    }
    return
}
foreach ($name in 'aman-db','aman-web','aman-monitor') {
    $state=Get-AmanVmState $name
    Write-Host "$name | $state"
    if ($Action -eq 'start' -and $state -in 'poweroff','saved','aborted') {
        & $v startvm $name --type headless
        if ($LASTEXITCODE) {throw "Gagal memulai $name"}
    }
    if ($Action -eq 'status' -and $state -ne 'running') { $offline=$true }
}
if ($offline) {return}
$health=Wait-AmanHttp 'http://192.168.56.10/api/index.php?action=health' @{}
Write-Host "http://192.168.56.10/ | $health"
$credential=Import-Clixml "$dir\nagios.xml"
$token=[Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes('nagiosadmin:'+$credential.GetNetworkCredential().Password))
$url='http://192.168.56.30/nagios4/cgi-bin/status.cgi?host=all'
$html=Wait-AmanHttp $url @{Authorization="Basic $token"}
if ($html -notmatch 'aman-web' -or $html -notmatch 'aman-db') {throw 'Periksa konfigurasi host Nagios'}
Write-Host "$url | nagiosadmin"
