# Installiert den X4MP-Mod (Neresco, Windows-Fassung) + Koop-Lobby-Menue.
#   Normal:  .\install-windows.ps1 -GameDir "C:\...\X4 Foundations"
#   Still (vom Setup aufgerufen):  -Silent [-SetUiSafe]
param([string]$GameDir = "", [switch]$Silent, [switch]$SetUiSafe)
$ErrorActionPreference = "Stop"
try { Start-Transcript -Path (Join-Path $PSScriptRoot "install.log") -Force | Out-Null } catch {}

if (-not $GameDir) {
    foreach ($c in @("C:\Program Files (x86)\Steam\steamapps\common\X4 Foundations",
                     "C:\Program Files\Steam\steamapps\common\X4 Foundations",
                     "D:\SteamLibrary\steamapps\common\X4 Foundations",
                     "E:\SteamLibrary\steamapps\common\X4 Foundations")) {
        if (Test-Path "$c\X4.exe") { $GameDir = $c; break }
    }
}
if (-not $GameDir -or -not (Test-Path "$GameDir\X4.exe")) { throw "X4 nicht gefunden / X4 not found. -GameDir ""...\X4 Foundations""" }
Write-Host ">> X4: $GameDir"

$tmp = Join-Path $env:TEMP "x4-koop-lobby"
Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory $tmp | Out-Null
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
Invoke-WebRequest "https://github.com/Neresco/X4Multiplayer_Mod/archive/refs/heads/main.zip" -OutFile "$tmp\mod.zip" -UseBasicParsing
Add-Type -AssemblyName System.IO.Compression.FileSystem
[System.IO.Compression.ZipFile]::ExtractToDirectory("$tmp\mod.zip", $tmp)
$src = Get-ChildItem $tmp -Directory | Where-Object { Test-Path "$($_.FullName)\x4mp_windows" } | Select-Object -First 1
if (-not $src) { throw "Windows-Paket im Mod nicht gefunden / Windows package not found in mod." }
New-Item -ItemType Directory "$GameDir\extensions" -Force | Out-Null
Copy-Item "$($src.FullName)\x4mp_windows\extensions\*" "$GameDir\extensions\" -Recurse -Force
Copy-Item "$($src.FullName)\x4mp_windows\x4mp.bat" "$GameDir\x4mp.bat" -Force
Write-Host ">> X4MP-Mod kopiert"

$menu = Join-Path $PSScriptRoot "ui\x4mp_menu.lua"
if (-not (Test-Path $menu)) { $menu = Join-Path $PSScriptRoot "ui\x4mp_menu.lua" ; throw "ui\x4mp_menu.lua fehlt / missing" }
Copy-Item $menu "$GameDir\extensions\x4mp\ui\x4mp_menu.lua" -Force
Write-Host ">> Koop-Menue eingebaut"
# x4koop: setzt die Mod-Einstellungen im Spiel selbst (kein Starter, keine Steam-Startoption)
$kx = Join-Path $PSScriptRoot "x4koop"
New-Item -ItemType Directory "$GameDir\extensions\x4koop\native" -Force | Out-Null
Copy-Item "$kx\content.xml" "$GameDir\extensions\x4koop\content.xml" -Force
Copy-Item "$kx\x4native.windows.json" "$GameDir\extensions\x4koop\x4native.json" -Force
Copy-Item "$kx\native\x4koop.dll" "$GameDir\extensions\x4koop\native\x4koop.dll" -Force
if (-not (Test-Path "$GameDir\extensions\x4koop\x4koop.cfg")) { Copy-Item "$kx\x4koop.cfg" "$GameDir\extensions\x4koop\x4koop.cfg" -Force }
Write-Host ">> x4koop eingebaut"
Set-Content -Path (Join-Path $PSScriptRoot "gamedir.txt") -Value $GameDir -Encoding UTF8

# Geschuetzter UI-Modus: ohne <uisafemode>false</uisafemode> laedt X4 den Mod nicht.
$prof = Get-ChildItem "$env:USERPROFILE\Documents\Egosoft\X4" -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path "$($_.FullName)\save" -PathType Container } | Select-Object -First 1
if (-not $prof) { $prof = Get-ChildItem "$env:USERPROFILE\Documents\Egosoft\X4" -Directory -ErrorAction SilentlyContinue | Select-Object -First 1 }
$doIt = $SetUiSafe
if (-not $Silent -and -not $SetUiSafe) {
    $a = Read-Host "Geschuetzten UI-Modus ausschalten (noetig fuer den Mod; Erweiterungen duerfen dann auf deinen PC zugreifen)? [j/N]"
    $doIt = ($a -match "^(j|ja|y|yes)$")
}
if ($doIt -and $prof) {
    $cfg = "$($prof.FullName)\config.xml"
    if (Test-Path $cfg) {
        $txt = Get-Content $cfg -Raw
        if ($txt -notmatch "<uisafemode>") {
            Copy-Item $cfg "$cfg.vor-koop" -Force
            ($txt -replace "</root>", "  <uisafemode>false</uisafemode>`n</root>") | Set-Content $cfg -Encoding UTF8
            Set-Content -Path (Join-Path $PSScriptRoot "uisafe-added.txt") -Value $cfg -Encoding UTF8
        } elseif ($txt -match "<uisafemode>\s*true\s*</uisafemode>") {
            Copy-Item $cfg "$cfg.vor-koop" -Force
            ($txt -replace "<uisafemode>\s*true\s*</uisafemode>", "<uisafemode>false</uisafemode>") | Set-Content $cfg -Encoding UTF8
            Set-Content -Path (Join-Path $PSScriptRoot "uisafe-added.txt") -Value $cfg -Encoding UTF8
        }
    } else {
        "<?xml version=`"1.0`" encoding=`"UTF-8`"?>`n<root>`n  <uisafemode>false</uisafemode>`n</root>" | Set-Content $cfg -Encoding UTF8
        Set-Content -Path (Join-Path $PSScriptRoot "uisafe-added.txt") -Value $cfg -Encoding UTF8
    }
    Write-Host ">> uisafemode=false gesetzt"
} elseif (-not $prof) {
    Write-Host "   Hinweis: Profilordner (Documents\Egosoft\X4\<ID>) nicht gefunden - bitte <uisafemode>false</uisafemode> in config.xml eintragen."
}
Write-Host "Fertig / Done."
