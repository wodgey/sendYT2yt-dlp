@echo off
setlocal DisableDelayedExpansion
chcp 65001 >nul

set "FP=%~1"
set "BF=%~f0"

if not defined FP (
    echo Error: Please drag and drop a file onto this script.
    pause
    exit /b 1
)

:: All real work happens in PowerShell (Unicode-safe). The PS code is the
:: part of this file after the marker line at the bottom.
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t = Get-Content -LiteralPath $env:BF -Raw -Encoding UTF8; Invoke-Expression $t.Substring($t.IndexOf('##'+'PS##') + 6)"
set "rc=%errorlevel%"

if "%rc%"=="0" (
    color 2F
    echo.
    echo =======================================
    echo   [OK]  SUCCESS: File transferred perfectly!
    echo =======================================
) else (
    color 1F
    echo.
    echo =======================================
    echo   [X]  ERROR: Transfer failed. Check connection.
    echo =======================================
)
pause
exit /b %rc%

##PS##
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [Text.Encoding]::UTF8

$src  = $env:FP
$dir  = [IO.Path]::GetDirectoryName($src)
$ext  = [IO.Path]::GetExtension($src).ToLower() -replace '[^a-z0-9.]',''
$name = [IO.Path]::GetFileNameWithoutExtension($src)

# ---- destination by extension ----
$map = @{
  '.mp4'='Movies'; '.mkv'='Movies'; '.avi'='Movies'; '.mov'='Movies'
  '.mp3'='Music';  '.m4a'='Music';  '.flac'='Music'; '.wav'='Music'
  '.m4b'='Audiobooks'
}
$folder = if ($map.ContainsKey($ext)) { $map[$ext] } else { 'Download' }
$dest = "/storage/emulated/0/$folder/"

# ---- blanket clean: result is only A-Z a-z 0-9 and single underscores ----
$n = $name
$n = $n.Normalize([Text.NormalizationForm]::FormKD) -replace '\p{M}',''   # e-acute -> e, etc.
$n = $n -replace '[\u0027\u2018\u2019\u02BC`]',''   # apostrophes: drop, do not split words
$n = $n -replace '\[.*?\]|\(.*?\)',' '                                    # [tags] (tags)
if ($n -notmatch '\s') { $n = $n -replace '-[A-Za-z0-9]+$','' }          # trailing -SCENEGROUP (dotted names only)
$n = $n -replace '(?i)\b(2160p|1080p|720p|480p|4k|x264|x265|h ?264|h ?265|hevc|avc|web-?dl|webrip|bluray|brrip|bdrip|dvdrip|hdtv|hdrip|hdr|aac|ac3|dts|atmos|remux|extended|proper|repack|multi|dual audio|megusta|eztv)\b',' '
$n = $n -replace '[^A-Za-z0-9]+','_'                                       # EVERYTHING else -> _
$n = $n.Trim('_')
if ($n.Length -gt 100) { $n = $n.Substring(0,100).Trim('_') }
if (-not $n) { $n = 'file_' + (Get-Date -Format 'yyyyMMdd_HHmmss') }

$filename = "$n$ext"
Write-Host "Original:   $([IO.Path]::GetFileName($src))"
Write-Host "Cleaned:    $filename"
Write-Host "Sending to: $dest"
Write-Host '----------------------------------------------------'

# ---- ASCII-named temp link/copy of the source so adb never sees odd chars ----
$tmp = Join-Path $dir ('adbpush_' + [guid]::NewGuid().ToString('N') + '.tmp')
$made = $false
try {
  New-Item -ItemType HardLink -Path $tmp -Target $src -ErrorAction Stop | Out-Null
  $made = $true
} catch {
  try {
    $tmp = Join-Path $env:TEMP ('adbpush_' + [guid]::NewGuid().ToString('N') + '.tmp')
    Copy-Item -LiteralPath $src -Destination $tmp -ErrorAction Stop
    $made = $true
  } catch { Write-Host "Could not stage file: $_" }
}
if (-not $made) { exit 1 }

& adb push $tmp ($dest + $filename)
$code = $LASTEXITCODE
Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
exit $code