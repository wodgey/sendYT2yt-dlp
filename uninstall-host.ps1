[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'

$hostName   = 'com.sendyt2ytdlp'
$installDir = Join-Path $env:LOCALAPPDATA 'sendYT2yt_dlp_native'
$reg        = "HKCU:\Software\Mozilla\NativeMessagingHosts\$hostName"
$config     = Join-Path $installDir 'config.json'

# Safety: never delete a folder that contains the user's batch file.
$bat = $null
if (Test-Path -LiteralPath $config) {
    try { $bat = (Get-Content -LiteralPath $config -Raw | ConvertFrom-Json).batPath } catch { }
}
if ($bat) {
    $root = [IO.Path]::GetFullPath($installDir).TrimEnd('\') + '\'
    if ([IO.Path]::GetFullPath($bat).StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Your batch file is inside $installDir. Move it elsewhere first. Nothing was removed."
    }
}

if (Test-Path $reg) {
    Remove-Item $reg -Recurse -Force
    Write-Host 'Removed Firefox native host registration.'
} else {
    Write-Host 'No Firefox registration found.'
}

if (Test-Path -LiteralPath $installDir) {
    Remove-Item -LiteralPath $installDir -Recurse -Force
    Write-Host "Removed $installDir"
} else {
    Write-Host 'No install folder found.'
}

Write-Host ''
Write-Host 'Your batch file was not touched.' -ForegroundColor Green
Write-Host 'Now remove the extension in Firefox (about:addons, or about:debugging for a temporary load).'
