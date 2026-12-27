# VCTCrypt - Windows Explorer context menu installer (v3.0.0)
#
# Adds "Encrypt with VCTCrypt" and "Decrypt with VCTCrypt" to the right-click
# menu of every file. Entries are written under HKCU only (no admin needed).
#
#   Right-click vctcrypt.exe -> Run with PowerShell, or:
#     powershell -ExecutionPolicy Bypass -File .\windows_context_menu.ps1
#     powershell -ExecutionPolicy Bypass -File .\windows_context_menu.ps1 -Uninstall
#
# The menu entries launch vctcrypt.exe with the selected file path; the app
# opens on the matching tab with the file already loaded.

param([switch]$Uninstall)

$ErrorActionPreference = "Stop"

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$exe = Join-Path $scriptDir "vctcrypt.exe"
if (-not (Test-Path $exe)) {
    Write-Host "vctcrypt.exe not found next to this script: $exe" -ForegroundColor Yellow
    Write-Host "Place this script in the VCTCrypt program folder and run it again."
    exit 1
}

$base = "HKCU:\Software\Classes\*\shell"

function Remove-Entry($name) {
    $key = Join-Path $base $name
    if (Test-Path $key) {
        Remove-Item -Path $key -Recurse -Force
        Write-Host "Removed: $name"
    }
}

if ($Uninstall) {
    Remove-Entry "VCTCrypt.Encrypt"
    Remove-Entry "VCTCrypt.Decrypt"
    Write-Host "VCTCrypt context menu entries removed." -ForegroundColor Green
    exit 0
}

function Install-Entry($name, $label, $argsTemplate) {
    $key = Join-Path $base $name
    New-Item -Path $key -Force | Out-Null
    Set-ItemProperty -Path $key -Name "(default)" -Value $label
    Set-ItemProperty -Path $key -Name "Icon" -Value $exe
    $cmdKey = Join-Path $key "command"
    New-Item -Path $cmdKey -Force | Out-Null
    $cmd = '"' + $exe + '" ' + $argsTemplate
    Set-ItemProperty -Path $cmdKey -Name "(default)" -Value $cmd
    Write-Host "Installed: $label"
}

Install-Entry "VCTCrypt.Encrypt" "Encrypt with VCTCrypt" '"%1"'
Install-Entry "VCTCrypt.Decrypt" "Decrypt with VCTCrypt" '--decrypt "%1"'

Write-Host "Done. Right-click any file to see the VCTCrypt entries." -ForegroundColor Green
