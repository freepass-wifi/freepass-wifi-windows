# Changes this account: freepass-wifi ends up installed and off.
$ErrorActionPreference = 'Stop'

$package = Join-Path $PSScriptRoot 'rust\out\package'
New-Item -ItemType Directory -Force -Path $package | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'rust\bin\freepass-wifi.exe'), (Join-Path $PSScriptRoot 'install.ps1') $package
$folder = Join-Path $env:LOCALAPPDATA 'Programs\freepass-wifi'
$exe = Join-Path $folder 'freepass-wifi.exe'
$failed = 0

function Check([string]$Name, [bool]$Ok) {
    if ($Ok) { Write-Host "ok    $Name" } else { Write-Host "FAIL  $Name"; $script:failed++ }
}
function Install {
    powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $package 'install.ps1') | Out-Host
    $LASTEXITCODE -eq 0
}
# The agent that 'on' starts could hold this script's output open.
function Switch-Agent([string]$Command) {
    $process = Start-Process -FilePath $exe -ArgumentList $Command -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit(30000)) { throw "freepass-wifi $Command did not finish" }
}
function Get-AgentId { @(Get-Process freepass-wifi -ErrorAction SilentlyContinue | ForEach-Object { $_.Id }) }
function Get-UserPath { [string](Get-Item HKCU:\Environment).GetValue('Path', '', 'DoNotExpandEnvironmentNames') }

if (Test-Path -LiteralPath $exe) { Switch-Agent off }
$userPath = Get-UserPath
Check 'install' (Install)
Check 'install keeps the other PATH entries' ((Get-UserPath).StartsWith($userPath.TrimEnd(';')))

# Held open the way a running exe is: the agent exits on a PC without the Wi-Fi service.
$hold = [IO.File]::Open($exe, 'Open', 'Read', 'Read, Delete')
Check 'reinstall while the exe is in use' (Install)
$hold.Close()

Switch-Agent on
$run = Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Run -ErrorAction SilentlyContinue
Check 'on registers autostart' ($run.'freepass-wifi' -eq "`"$exe`" run")
if ((Get-Service WlanSvc -ErrorAction SilentlyContinue).Status -eq 'Running') {
    $old = Get-AgentId
    Check 'reinstall while on' (Install)
    Switch-Agent on
    $new = @(Get-AgentId)
    Check 'on replaces the old agent' ((& $exe status) -eq 'freepass-wifi is on' -and $new.Count -eq 1 -and $old -notcontains $new[0])
} else {
    Write-Host 'skip  the running agent: no Wi-Fi service on this PC'
}

Switch-Agent off
Check 'off' ((& $exe status) -eq 'freepass-wifi is off')
Check 'reinstall while off' (Install)
Check 'reinstall keeps it off' ((& $exe status) -eq 'freepass-wifi is off')
Check 'PATH has the folder once' (@((Get-UserPath) -split ';' -eq $folder).Count -eq 1)

if ($failed) { Write-Host "$failed failed"; exit 1 }
Write-Host 'all passed'
