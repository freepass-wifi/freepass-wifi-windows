# Installs or updates freepass-wifi for the current user. It does not turn it on or off.
# The release zip carries this script next to freepass-wifi.exe.
#   powershell -ExecutionPolicy Bypass -File install.ps1
$ErrorActionPreference = 'Stop'

try {
    $source = Join-Path $PSScriptRoot 'freepass-wifi.exe'
    if (-not (Test-Path -LiteralPath $source)) { throw 'freepass-wifi.exe is not next to install.ps1' }
    $folder = Join-Path $env:LOCALAPPDATA 'Programs\freepass-wifi'
    $exe = Join-Path $folder 'freepass-wifi.exe'
    New-Item -ItemType Directory -Force -Path $folder | Out-Null

    # A running exe cannot be overwritten, but it can be renamed. The next install deletes it.
    Get-ChildItem -LiteralPath $folder -Filter '*.old' | Remove-Item -Force -ErrorAction SilentlyContinue
    Copy-Item -LiteralPath $source -Destination "$exe.new" -Force
    if (Test-Path -LiteralPath $exe) {
        Move-Item -LiteralPath $exe -Destination "$exe.$([guid]::NewGuid().ToString('N')).old"
    }
    Move-Item -LiteralPath "$exe.new" -Destination $exe

    # Read the raw value: an expanded one would replace entries such as %USERPROFILE%\bin for good.
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
    $userPath = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    $entries = $userPath -split ';' | ForEach-Object { [Environment]::ExpandEnvironmentVariables($_).TrimEnd('\') }
    if ($entries -notcontains $folder) {
        $joined = if ($userPath) { $userPath.TrimEnd(';') + ';' + $folder } else { $folder }
        $key.SetValue('Path', $joined, 'ExpandString')
        # Deleting a variable that does not exist only announces the change, so new terminals see it.
        [Environment]::SetEnvironmentVariable('FREEPASS_WIFI', [NullString]::Value, 'User')
    }
    $key.Close()
    "Installed $exe"
} catch {
    [Console]::Error.WriteLine("error: $($_.Exception.Message)")
    exit 1
}
