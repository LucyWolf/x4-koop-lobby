# Installiert den X4MP-Mod (Neresco, Windows-Fassung) + Koop-Lobby-Menue.  UNGETESTET unter Windows.
#   Rechtsklick -> "Mit PowerShell ausfuehren"  oder:  .\install-windows.ps1 -GameDir "C:\...\X4 Foundations"
param([string]$GameDir = "")
$ErrorActionPreference = "Stop"

if (-not $GameDir) {
    foreach ($c in @("C:\Program Files (x86)\Steam\steamapps\common\X4 Foundations",
                     "C:\Program Files\Steam\steamapps\common\X4 Foundations",
                     "D:\SteamLibrary\steamapps\common\X4 Foundations",
                     "E:\SteamLibrary\steamapps\common\X4 Foundations")) {
        if (Test-Path "$c\X4.exe") { $GameDir = $c; break }
    }
}
if (-not $GameDir -or -not (Test-Path "$GameDir\X4.exe")) { throw "X4 nicht gefunden. Aufruf mit -GameDir ""...\X4 Foundations""" }
Write-Host ">> Spiel: $GameDir"

$tmp = Join-Path $env:TEMP "x4-koop-lobby"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory $tmp | Out-Null
Invoke-WebRequest "https://github.com/Neresco/X4Multiplayer_Mod/archive/refs/heads/main.zip" -OutFile "$tmp\mod.zip"
Expand-Archive "$tmp\mod.zip" -DestinationPath $tmp
$src = Get-ChildItem $tmp -Directory | Where-Object { Test-Path "$($_.FullName)\x4mp_windows" } | Select-Object -First 1
if (-not $src) { throw "Windows-Paket im Mod nicht gefunden." }
Copy-Item "$($src.FullName)\x4mp_windows\extensions\*" "$GameDir\extensions\" -Recurse -Force
Write-Host ">> X4MP-Mod kopiert"

$menu = Join-Path $PSScriptRoot "ui\x4mp_menu.lua"
if (-not (Test-Path $menu)) { throw "ui\x4mp_menu.lua fehlt (Repo komplett entpackt?)" }
Copy-Item $menu "$GameDir\extensions\x4mp\ui\x4mp_menu.lua" -Force
Write-Host ">> Koop-Menue eingebaut"

$profile = Get-ChildItem "$env:USERPROFILE\Documents\Egosoft\X4" -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path "$($_.FullName)\save" } | Select-Object -First 1
Write-Host ""
Write-Host "NOCH ZU TUN: Der geschuetzte UI-Modus muss aus sein, sonst laedt der Mod nicht."
if ($profile) {
    $cfg = "$($profile.FullName)\config.xml"
    if (Test-Path $cfg) {
        if (-not (Select-String -Path $cfg -Pattern "uisafemode" -Quiet)) {
            $a = Read-Host "In $cfg <uisafemode>false</uisafemode> eintragen? [j/N]"
            if ($a -match "^(j|ja)$") { (Get-Content $cfg -Raw) -replace "</root>", "  <uisafemode>false</uisafemode>`n</root>" | Set-Content $cfg -Encoding UTF8; Write-Host ">> eingetragen" }
        } else { Write-Host "   uisafemode steht schon in $cfg - Wert pruefen (false)." }
    } else {
        $a = Read-Host "$cfg anlegen mit <uisafemode>false</uisafemode>? [j/N]"
        if ($a -match "^(j|ja)$") { "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<root>`n  <uisafemode>false</uisafemode>`n</root>" | Set-Content $cfg -Encoding UTF8; Write-Host ">> angelegt" }
    }
}
Write-Host "Fertig. In X4 unter Optionen -> Erweiterungen x4native, x4mp, x4mp_stream einschalten."
