# Checks install.ps1 with on and off: install, reinstall while running, reinstall while off.
# It changes this account: freepass-wifi ends up installed and off.
#   powershell -ExecutionPolicy Bypass -File windows\check-install.ps1                    the local build
#   powershell -ExecutionPolicy Bypass -File windows\check-install.ps1 -Package <folder>  an extracted release zip
param([string]$Package)
$ErrorActionPreference = 'Stop'

if (-not $Package) {
    $Package = Join-Path ([IO.Path]::GetTempPath()) "freepass-wifi-$([guid]::NewGuid().ToString('N'))"
    New-Item -ItemType Directory -Path $Package | Out-Null
    Copy-Item (Join-Path $PSScriptRoot 'rust\bin\freepass-wifi.exe'), (Join-Path $PSScriptRoot 'install.ps1') $Package
}
$folder = Join-Path $env:LOCALAPPDATA 'Programs\freepass-wifi'
$exe = Join-Path $folder 'freepass-wifi.exe'
$failed = 0

function Check([string]$Name, [bool]$Ok) {
    if ($Ok) { Write-Host "ok    $Name" } else { Write-Host "FAIL  $Name"; $script:failed++ }
}
function Install {
    powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Package 'install.ps1') | Out-Host
    $LASTEXITCODE -eq 0
}
# Not called directly: the agent that 'on' starts could keep this script's output open.
function Switch-Agent([string]$Command) {
    $process = Start-Process -FilePath $exe -ArgumentList $Command -WindowStyle Hidden -PassThru
    if (-not $process.WaitForExit(30000)) { throw "freepass-wifi $Command did not finish" }
}
function Get-Status { & $exe status }
function Get-AgentId { Get-Process freepass-wifi -ErrorAction SilentlyContinue | ForEach-Object { $_.Id } }
function Get-Autostart {
    (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).'freepass-wifi'
}
function Get-UserPath {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
    [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    $key.Close()
}

if (Test-Path -LiteralPath $exe) { Switch-Agent off }
$autostart = Get-Autostart
$userPath = Get-UserPath

Check 'install' (Install)
Check 'the installed exe is the packaged one' ((Get-FileHash $exe).Hash -eq (Get-FileHash (Join-Path $Package 'freepass-wifi.exe')).Hash)
Check 'install leaves autostart alone' ((Get-Autostart) -eq $autostart)
Check 'install keeps the other PATH entries' ((Get-UserPath).StartsWith($userPath.TrimEnd(';')))

Switch-Agent on
Check 'on registers autostart' ((Get-Autostart) -eq "`"$exe`" run")
if ((Get-Service WlanSvc -ErrorAction SilentlyContinue).Status -eq 'Running') {
    Check 'on: status' ((Get-Status) -eq 'freepass-wifi is on')
    $old = @(Get-AgentId)
    Check 'reinstall while running' (Install)
    Check 'reinstall leaves the agent running' ((Get-Status) -eq 'freepass-wifi is on')
    Switch-Agent on
    $new = @(Get-AgentId)
    Check 'on replaces the old agent' ((Get-Status) -eq 'freepass-wifi is on' -and $new.Count -eq 1 -and $old -notcontains $new[0])
} else {
    # The agent exits without the Wi-Fi service. Hold the exe open the way a running one is held.
    Write-Host 'skip  the running agent: no Wi-Fi service on this PC'
    $hold = [IO.File]::Open($exe, 'Open', 'Read', 'Read, Delete')
    Check 'reinstall while the exe is in use' (Install)
    $hold.Close()
}

Switch-Agent off
Check 'off: status' ((Get-Status) -eq 'freepass-wifi is off')
Check 'off removes autostart' ($null -eq (Get-Autostart))
Check 'reinstall while off' (Install)
Check 'reinstall keeps it off' ((Get-Status) -eq 'freepass-wifi is off')
Check 'PATH has the folder once' (@((Get-UserPath) -split ';' | Where-Object { $_ -eq $folder }).Count -eq 1)

if ($failed) { Write-Host "$failed failed"; exit 1 }
Write-Host 'all passed'
