# Installs or updates freepass-wifi for the current user. It does not turn it on or off.
$ErrorActionPreference = 'Stop'

try {
    $folder = Join-Path $env:LOCALAPPDATA 'Programs\freepass-wifi'
    $exe = Join-Path $folder 'freepass-wifi.exe'
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'freepass-wifi.exe') -Destination "$exe.new" -Force

    # A running exe can be renamed but not overwritten or deleted.
    if (Test-Path -LiteralPath $exe) {
        Move-Item -LiteralPath $exe -Destination "$exe.$([guid]::NewGuid().ToString('N')).old"
    }
    Move-Item -LiteralPath "$exe.new" -Destination $exe
    Get-ChildItem -LiteralPath $folder -Filter '*.old' | Remove-Item -Force -ErrorAction SilentlyContinue

    # Raw value, so entries such as %USERPROFILE%\bin stay unexpanded.
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey('Environment')
    $userPath = [string]$key.GetValue('Path', '', 'DoNotExpandEnvironmentNames')
    if (($userPath -split ';') -notcontains $folder) {
        $key.SetValue('Path', "$($userPath.TrimEnd(';'));$folder".TrimStart(';'), 'ExpandString')
        # Deleting a missing variable only broadcasts the change, so new terminals see the PATH.
        [Environment]::SetEnvironmentVariable('FREEPASS_WIFI', [NullString]::Value, 'User')
    }
    $key.Close()
    "Installed $exe"
} catch {
    [Console]::Error.WriteLine("error: $($_.Exception.Message)")
    exit 1
}
