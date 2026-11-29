# BlueFisch release helper - run from the repo folder after changing a file:
#   powershell -ExecutionPolicy Bypass -File tools\publish.ps1 -Version 1.1.0
# It rewrites manifest.txt with the SHA-256 of every shipped file. Commit and push the
# changed files together with manifest.txt; every launcher picks the update up on its next start.
param([Parameter(Mandatory=$true)][string]$Version)
$root = Split-Path -Parent $PSScriptRoot
$files = @('BlueFisch.ahk', 'BlueFisch.Main.ahk', 'mutations.txt', 'fish.txt', 'rods.txt', 'enchants.txt', 'rodpresets.txt', 'telemetry.txt')
$lines = @("version=$Version")
foreach ($f in $files) {
    $p = Join-Path $root $f
    if (-not (Test-Path $p)) { throw "Missing $f" }
    $h = (Get-FileHash -Algorithm SHA256 -LiteralPath $p).Hash.ToLower()
    $lines += "file=$f|$h"
}
[IO.File]::WriteAllLines((Join-Path $root 'manifest.txt'), $lines)
Write-Host "manifest.txt written for version $Version"
$lines | ForEach-Object { Write-Host "  $_" }
