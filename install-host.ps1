[CmdletBinding()]
param(
    [string]$BatPath,
    [string]$HostExe
)
$ErrorActionPreference = 'Stop'

$hostName    = 'com.sendyt2ytdlp'
$extensionId = 'sendyt2ytdlp@wodgey.github.io'
$installDir  = Join-Path $env:LOCALAPPDATA 'sendYT2yt_dlp_native'
$utf8NoBom   = New-Object System.Text.UTF8Encoding($false)

# --- locate the native host exe (release layout, then dev layout) ---
if (-not $HostExe) {
    $HostExe = @(
        (Join-Path $PSScriptRoot 'SendYtNativeHost.exe'),
        (Join-Path $PSScriptRoot 'native-host\publish\SendYtNativeHost.exe')
    ) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}
if (-not $HostExe -or -not (Test-Path -LiteralPath $HostExe)) {
    throw 'SendYtNativeHost.exe not found. Use -HostExe or run from the project folder.'
}
$hostDir = Split-Path -Parent $HostExe

# --- choose the user's existing BAT (read only, never modified) ---
if (-not $BatPath) {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $dlg = New-Object System.Windows.Forms.OpenFileDialog
        $dlg.Title  = 'Select your existing yt-dlp batch file'
        $dlg.Filter = 'Batch files (*.bat;*.cmd)|*.bat;*.cmd|All files (*.*)|*.*'
        if ($dlg.ShowDialog() -eq 'OK') { $BatPath = $dlg.FileName }
    } catch { }
    if (-not $BatPath) { $BatPath = Read-Host 'Full path to your batch file' }
}
$BatPath = $BatPath.Trim().Trim('"')
if (-not (Test-Path -LiteralPath $BatPath -PathType Leaf)) {
    throw "Batch file not found: $BatPath"
}
$BatPath = (Resolve-Path -LiteralPath $BatPath).ProviderPath

# --- copy the whole publish folder (self-contained runtime needs its files) ---
New-Item -ItemType Directory -Path $installDir -Force | Out-Null
Copy-Item -Path (Join-Path $hostDir '*') -Destination $installDir -Recurse -Force
$installedExe = Join-Path $installDir 'SendYtNativeHost.exe'
if (-not (Test-Path -LiteralPath $installedExe)) { throw 'Copy failed: host exe missing.' }

# remove the stale PowerShell host from the old installer (our own file only)
$stale = Join-Path $installDir 'host.ps1'
if (Test-Path -LiteralPath $stale) { Remove-Item -LiteralPath $stale -Force }

# --- per-user config ---
$configPath = Join-Path $installDir 'config.json'
[IO.File]::WriteAllText($configPath, (@{ batPath = $BatPath } | ConvertTo-Json), $utf8NoBom)

# --- Firefox native messaging manifest (no args allowed) ---
$manifestPath = Join-Path $installDir 'native-host.json'
$manifest = [ordered]@{
    name               = $hostName
    description        = "Launches the user's existing yt-dlp batch file"
    path               = $installedExe
    type               = 'stdio'
    allowed_extensions = @($extensionId)
} | ConvertTo-Json
[IO.File]::WriteAllText($manifestPath, $manifest, $utf8NoBom)

# --- register for the current user ---
$reg = "HKCU:\Software\Mozilla\NativeMessagingHosts\$hostName"
New-Item -Path $reg -Force | Out-Null
Set-Item -Path $reg -Value $manifestPath

Write-Host ''
Write-Host 'Native host installed.' -ForegroundColor Green
Write-Host "Host exe : $installedExe"
Write-Host "Config   : $configPath"
Write-Host "Your BAT : $BatPath (not modified)"
Write-Host "Manifest : $manifestPath"
Write-Host ''
Write-Host 'Next: load or reload the extension from the extension folder via about:debugging.'
