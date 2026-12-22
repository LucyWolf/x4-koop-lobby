# Entfernt den Koop-Mod wieder (vom Deinstaller aufgerufen).
param([switch]$Silent)
$ErrorActionPreference = "Continue"
$gd = Join-Path $PSScriptRoot "gamedir.txt"
if (Test-Path $gd) {
    $GameDir = (Get-Content $gd -Raw).Trim()
    foreach ($e in @("x4koop", "x4mp", "x4mp_stream", "x4native")) {
        Remove-Item "$GameDir\extensions\$e" -Recurse -Force -ErrorAction SilentlyContinue
    }
    Remove-Item "$GameDir\x4mp.bat" -Force -ErrorAction SilentlyContinue
}
$ua = Join-Path $PSScriptRoot "uisafe-added.txt"
if (Test-Path $ua) {
    $cfg = (Get-Content $ua -Raw).Trim()
    if (Test-Path "$cfg.vor-koop") { Move-Item "$cfg.vor-koop" $cfg -Force }
    elseif (Test-Path $cfg) { Remove-Item $cfg -Force }
}
