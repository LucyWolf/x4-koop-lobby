# X4 Koop-Starter (Windows): Spielstand aus der Liste waehlen, mit/ohne Mods, als Host starten.
#   Normal:   Verknuepfung "X4 Koop" (oeffnet das Fenster)
#   -Selbsttest: prueft die Logik ohne Fenster und ohne X4 (fuer CI)
param([switch]$Selbsttest, [string]$GameDir = "", [string]$Profil = "")
$ErrorActionPreference = "Stop"
$de = (Get-Culture).TwoLetterISOLanguageName -eq "de"
function T($d, $e) { if ($de) { $d } else { $e } }

if (-not $GameDir) {
    $f = Join-Path $PSScriptRoot "gamedir.txt"
    if (Test-Path $f) { $GameDir = (Get-Content $f -Raw).Trim() }
}
if (-not $Profil) {
    $docs = [Environment]::GetFolderPath("MyDocuments")
    $cands = @(Get-ChildItem (Join-Path $docs "Egosoft\X4") -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path (Join-Path $_.FullName "save") })
    if ($cands) { $Profil = ($cands | Sort-Object LastWriteTime -Descending | Select-Object -First 1).FullName }
}

$Ext      = "$GameDir\extensions"
$Aus      = "$GameDir\extensions_off"
$Liste    = "$Aus\.verschoben"
$Content  = "$Profil\content.xml"
$Sich     = "$Profil\content.xml.vor-koop-start"
$Menu     = "$Ext\x4mp\ui\x4mp_menu.lua"
$Behalten = '^(x4native|x4mp|x4mp_stream|ego_dlc_.*)$'

function Get-Saves {
    Get-ChildItem "$Profil\save" -Filter "*.xml.gz" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending
}

function Get-Adressen {
    $alle = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
        Where-Object { $_.IPAddress -notmatch '^(127\.|169\.254\.)' })
    $vpn = $alle | Where-Object { $_.InterfaceAlias -match 'tailscale|wireguard|wg|vpn|zerotier' } | Select-Object -First 1
    $std = $null
    $r = Get-NetRoute -DestinationPrefix "0.0.0.0/0" -ErrorAction SilentlyContinue | Sort-Object RouteMetric | Select-Object -First 1
    if ($r) { $std = $alle | Where-Object { $_.InterfaceIndex -eq $r.InterfaceIndex } | Select-Object -First 1 }
    $erste = if ($vpn) { $vpn } elseif ($std) { $std } else { $alle | Select-Object -First 1 }
    $out = @(); if ($erste) { $out += $erste.IPAddress }
    $out += ($alle | ForEach-Object { $_.IPAddress } | Where-Object { $out -notcontains $_ })
    $out
}

function Restore-Mods {
    if (Test-Path $Liste) {
        foreach ($d in (Get-Content $Liste)) {
            if (-not $d) { continue }
            $von = Join-Path $Aus $d; $nach = Join-Path $Ext $d
            if ((Test-Path $von) -and -not (Test-Path $nach)) { Move-Item $von $nach }
        }
        Remove-Item $Liste -Force
        if (-not (Get-ChildItem $Aus -Force -ErrorAction SilentlyContinue)) { Remove-Item $Aus -Force }
    }
    if (Test-Path $Sich) { Copy-Item $Sich $Content -Force; Remove-Item $Sich -Force }
}

function Hide-Mods {
    Restore-Mods
    New-Item -ItemType Directory $Aus -Force | Out-Null
    if (Test-Path $Content) { Copy-Item $Content $Sich -Force }
    $moved = @()
    foreach ($d in (Get-ChildItem $Ext -Directory)) {
        if ($d.Name -match $Behalten) { continue }
        Move-Item $d.FullName (Join-Path $Aus $d.Name)
        $moved += $d.Name
    }
    Set-Content $Liste -Value $moved -Encoding UTF8
}

function Set-MenuEnv($auto, $save, $hostip) {
    function Safe($s) { ($s -replace '[^A-Za-z0-9_.:\- ]', '') }
    $zeile = 'local __ENV = { AUTO = "' + (Safe $auto) + '", SAVE = "' + (Safe $save) + '", HOST_IP = "' + (Safe $hostip) + '", SERVER_IP = "" } -- ENVLINE (vom Startskript ersetzt)'
    $lines = Get-Content $Menu -Encoding UTF8
    $n = 0
    $neu = foreach ($l in $lines) { if ($l -match '^local __ENV = .* -- ENVLINE') { $n++; $zeile } else { $l } }
    if ($n -ne 1) { throw "ENVLINE nicht gefunden" }
    [System.IO.File]::WriteAllLines($Menu, [string[]]$neu, (New-Object System.Text.UTF8Encoding($false)))
}

function Set-Defaults {
    $d = @{ X4MP_PORT="7777"; X4MP_STREAM_PORT="7778"; X4MP_DIFFICULTY="easy"; X4MP_OBJMODE="cache";
        X4MP_STREAMSHIPS="0"; X4MP_CLEANUP="0"; X4MP_STREAMS="0"; X4MP_PAUSE="0"; X4MP_FULLSIM="0"; X4MP_TELEPORT="0";
        X4MP_INERT="1"; X4MP_CONVERGE_GREEDY="1"; X4MP_BIND_RADIUS="1000"; X4MP_CONVERGE_RADIUS="20000";
        X4MP_MAX_LAG_M="300"; X4MP_UPDATE_HZ="15"; X4MP_DELTA_M="0.5"; X4MP_HOST_TIMEOUT="30"; X4MP_CLIENT_TIMEOUT="15";
        X4MP_UNIVERSE_TIMEOUT="180"; X4MP_RELEVANCE_M="20000"; X4MP_GHOSTS="0"; X4MP_PIN_INTERVAL="1";
        X4MP_FRAME_DIAG_S="5"; X4MP_RENDER_INTERVAL="3"; X4MP_SMOOTH_TAU="0.12"; X4MP_HYBRID_GHOST="1";
        X4MP_HYBRID_GHOST_M="3000"; X4MP_SOFT_PIN_SPEED="3000"; X4MP_SOFT_PIN_MIN="50"; X4MP_DRIFT_ALERT_M="5";
        X4MP_DRIFT_VERBOSE_M="1000"; X4MP_TRANSPORT="tcp"; X4MP_LEGACY_NET="0"; X4MP_REGION="0"; X4MP_DEBUG="0" }
    foreach ($k in $d.Keys) { if (-not (Test-Path "env:$k")) { Set-Item "env:$k" $d[$k] } }
}

$B32 = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
function New-Code($ip) {
    $by = @($ip.Split(".") | ForEach-Object { [int]$_ }) + @((Get-Random -Minimum 0 -Maximum 256), 0, 0)
    $bits = ($by | ForEach-Object { [Convert]::ToString($_, 2).PadLeft(8, "0") }) -join ""
    $bits = $bits + ("0" * ((5 - ($bits.Length % 5)) % 5))
    $t = ""
    for ($i = 0; $i -lt $bits.Length; $i += 5) { $t += $B32[[Convert]::ToInt32($bits.Substring($i, 5), 2)] }
    "$($t.Substring(0,4))-$($t.Substring(4,4))-$($t.Substring(8,4))"
}
function Get-IpFromCode($code) {
    $t = ($code.ToUpper() -replace '[^A-Z0-9]', '')
    if ($t.Length -ne 12) { return $null }
    $bits = ""
    foreach ($c in $t.ToCharArray()) {
        $i = $B32.IndexOf($c); if ($i -lt 0) { return $null }
        $bits += [Convert]::ToString($i, 2).PadLeft(5, "0")
    }
    $o = @(); for ($k = 0; $k -lt 4; $k++) { $o += [Convert]::ToInt32($bits.Substring($k * 8, 8), 2) }
    $o -join "."
}
function Get-ClientIdentity {
    $f = Join-Path $PSScriptRoot "x4mp_client.key"
    if (-not (Test-Path $f)) {
        Set-Content $f -Value @("key=" + [guid]::NewGuid().ToString(), "name=" + ($env:USERNAME -replace ' ', '_')) -Encoding ASCII
    }
    $h = @{}; foreach ($l in (Get-Content $f)) { if ($l -match '^(\w+)=(.*)$') { $h[$Matches[1]] = $Matches[2] } }
    $h
}

function Start-Client($saveName, $ohneMods, $serverip) {
    if ($ohneMods) { Hide-Mods } else { Restore-Mods }
    Set-MenuEnv "client" $saveName ""
    Set-Defaults
    $id = Get-ClientIdentity
    $env:X4MP_AUTO = "client"; $env:X4MP_SAVE = $saveName; $env:X4MP_SERVER_IP = $serverip
    $env:X4MP_CLIENT_KEY = $id["key"]; $env:X4MP_CLIENT_NAME = $id["name"]
    $p = Start-Process (Join-Path $GameDir "X4.exe") -ArgumentList "-nologo" -WorkingDirectory $GameDir -PassThru
    $p.WaitForExit()
    Restore-Mods
}

function Start-Host($saveName, $ohneMods, $hostip) {
    if ($ohneMods) { Hide-Mods } else { Restore-Mods }
    Set-MenuEnv "host" $saveName $hostip
    Set-Defaults
    $env:X4MP_AUTO = "host"; $env:X4MP_SAVE = $saveName; $env:X4MP_HOST_IP = $hostip
    $p = Start-Process (Join-Path $GameDir "X4.exe") -ArgumentList "-nologo" -WorkingDirectory $GameDir -PassThru
    $p.WaitForExit()
    Restore-Mods
}

if ($Selbsttest) {
    $t = Join-Path $env:TEMP ("x4k-test-" + [guid]::NewGuid().ToString("N").Substring(0,6))
    $GameDir = "$t\game"; $Profil = "$t\profil"
    $Ext = "$GameDir\extensions"; $Aus = "$GameDir\extensions_off"; $Liste = "$Aus\.verschoben"
    $Content = "$Profil\content.xml"; $Sich = "$Profil\content.xml.vor-koop-start"; $Menu = "$Ext\x4mp\ui\x4mp_menu.lua"
    foreach ($d in "x4native","x4mp\ui","x4mp_stream","ego_dlc_split","irgendein_mod","noch_ein_mod") { New-Item -ItemType Directory "$Ext\$d" -Force | Out-Null }
    New-Item -ItemType Directory "$Profil\save" -Force | Out-Null
    Set-Content "$Menu" 'x'; Set-Content "$Menu" @('-- a','local __ENV = { AUTO = "", SAVE = "", HOST_IP = "", SERVER_IP = "" } -- ENVLINE (vom Startskript ersetzt)','-- b')
    Set-Content $Content "<content>orig</content>"
    Set-Content "$Profil\save\save_001.xml.gz" "a"; Start-Sleep 1; Set-Content "$Profil\save\quicksave.xml.gz" "b"
    $s = @(Get-Saves); if ($s.Count -ne 2 -or $s[0].Name -ne "quicksave.xml.gz") { throw "Spielstandliste falsch" }
    Hide-Mods
    if ((Test-Path "$Ext\irgendein_mod") -or -not (Test-Path "$Ext\ego_dlc_split") -or -not (Test-Path "$Ext\x4mp_stream")) { throw "Mods verschieben falsch" }
    Set-Content $Content "<content>vom-spiel-ueberschrieben</content>"
    Restore-Mods
    if (-not ((Test-Path "$Ext\irgendein_mod") -and (Test-Path "$Ext\noch_ein_mod"))) { throw "Wiederherstellen falsch" }
    if ((Get-Content $Content -Raw) -notmatch "orig") { throw "content.xml nicht zurueck" }
    Set-MenuEnv "host" "quicksave" "100.64.0.1"
    $m = Get-Content $Menu -Raw
    if ($m -notmatch 'SAVE = "quicksave", HOST_IP = "100.64.0.1"' -or $m -notmatch '-- a' -or $m -notmatch '-- b') { throw "ENVLINE falsch" }
    $c = New-Code "100.64.12.7"; if ((Get-IpFromCode $c) -ne "100.64.12.7") { throw "Code-Rundlauf falsch: $c" }
    if ($c -notmatch '^[A-Z2-9]{4}-[A-Z2-9]{4}-[A-Z2-9]{4}$') { throw "Codeform falsch: $c" }
    if ((Get-IpFromCode "XXXX") -ne $null) { throw "ungueltiger Code nicht erkannt" }
    $a = @(Get-Adressen); Write-Host "Adressen: $($a -join ', ')"
    Remove-Item $t -Recurse -Force
    Write-Host "Selbsttest ok"
    exit 0
}

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
if (-not $GameDir -or -not (Test-Path (Join-Path $GameDir "X4.exe"))) {
    [System.Windows.Forms.MessageBox]::Show((T "X4 nicht gefunden. Bitte das Setup erneut ausfuehren." "X4 not found. Please run the setup again."), "X4 Koop") | Out-Null; exit 1
}
if (-not $Profil) {
    [System.Windows.Forms.MessageBox]::Show((T "Kein X4-Profil mit Spielstaenden gefunden. Starte X4 einmal normal." "No X4 profile with saves found. Start X4 once normally."), "X4 Koop") | Out-Null; exit 1
}

$f = New-Object System.Windows.Forms.Form
$f.Text = "X4 Koop"; $f.Size = New-Object System.Drawing.Size(560, 560); $f.StartPosition = "CenterScreen"
$rh = New-Object System.Windows.Forms.RadioButton; $rh.Text = (T "Hosten (du startest die Welt)" "Host (you start the world)"); $rh.Location = '12,12'; $rh.Size = '250,24'; $rh.Checked = $true
$rj = New-Object System.Windows.Forms.RadioButton; $rj.Text = (T "Beitreten (mit Code)" "Join (with code)"); $rj.Location = '270,12'; $rj.Size = '250,24'
$lc = New-Object System.Windows.Forms.Label; $lc.Text = (T "Code vom Host:" "Code from the host:"); $lc.Location = '12,46'; $lc.AutoSize = $true
$tc = New-Object System.Windows.Forms.TextBox; $tc.Location = '12,66'; $tc.Size = '240,24'; $tc.CharacterCasing = "Upper"
$la = New-Object System.Windows.Forms.Label; $la.Text = (T "Meine Adresse fuer den Code (VPN-Adresse, falls vorhanden):" "My address for the code (VPN address if available):"); $la.Location = '12,46'; $la.AutoSize = $true
$ad = New-Object System.Windows.Forms.ComboBox; $ad.Location = '12,66'; $ad.Size = '240,24'
foreach ($a in (Get-Adressen)) { [void]$ad.Items.Add($a) }; if ($ad.Items.Count) { $ad.SelectedIndex = 0 }
$l1 = New-Object System.Windows.Forms.Label; $l1.Text = (T "Spielstand waehlen (neuester oben):" "Choose a save (newest first):"); $l1.Location = '12,104'; $l1.AutoSize = $true
$lv = New-Object System.Windows.Forms.ListView; $lv.View = "Details"; $lv.FullRowSelect = $true; $lv.MultiSelect = $false
$lv.Location = '12,128'; $lv.Size = '520,270'
[void]$lv.Columns.Add((T "Name" "Name"), 220); [void]$lv.Columns.Add((T "Geaendert" "Modified"), 160); [void]$lv.Columns.Add((T "Groesse" "Size"), 100)
foreach ($s in (Get-Saves)) {
    $it = New-Object System.Windows.Forms.ListViewItem($s.Name -replace '\.xml\.gz$','')
    [void]$it.SubItems.Add($s.LastWriteTime.ToString("g")); [void]$it.SubItems.Add(("{0:N1} MB" -f ($s.Length/1MB)))
    [void]$lv.Items.Add($it)
}
if ($lv.Items.Count) { $lv.Items[0].Selected = $true }
$cb = New-Object System.Windows.Forms.CheckBox; $cb.Text = (T "Ohne Mods starten (nur Spiel + DLCs, empfohlen wenn Mitspieler keine Mods hat)" "Start without mods (game + DLCs only, recommended if your partner has no mods)")
$cb.Location = '12,408'; $cb.Size = '520,32'; $cb.Checked = $true
$go = New-Object System.Windows.Forms.Button; $go.Text = (T "Starten" "Start"); $go.Location = '332,462'; $go.Size = '100,32'
$no = New-Object System.Windows.Forms.Button; $no.Text = (T "Abbrechen" "Cancel"); $no.Location = '440,462'; $no.Size = '92,32'
$no.Add_Click({ $f.Close() })
$sync = { $h = $rh.Checked; $la.Visible = $h; $ad.Visible = $h; $lc.Visible = -not $h; $tc.Visible = -not $h }
$rh.Add_CheckedChanged($sync); & $sync
$go.Add_Click({
    if (-not $lv.SelectedItems.Count) { return }
    if ($rh.Checked) {
        if ($ad.Text -notmatch '^\d+\.\d+\.\d+\.\d+$') { [System.Windows.Forms.MessageBox]::Show((T "Keine gueltige Adresse." "No valid address."), "X4 Koop") | Out-Null; return }
        $script:role = "host"; $script:ip = $ad.Text
    } else {
        $ip = Get-IpFromCode $tc.Text
        if (-not $ip) { [System.Windows.Forms.MessageBox]::Show((T "Das ist kein gueltiger Code." "That is not a valid code."), "X4 Koop") | Out-Null; return }
        $script:role = "join"; $script:ip = $ip
    }
    $script:save = $lv.SelectedItems[0].Text; $script:ohne = $cb.Checked; $f.Close()
})
$f.Controls.AddRange(@($rh,$rj,$lc,$tc,$la,$ad,$l1,$lv,$cb,$go,$no))
[void]$f.ShowDialog()
if ($script:save -and $script:role -eq "host") {
    $code = New-Code $script:ip
    try { [System.Windows.Forms.Clipboard]::SetText($code) } catch {}
    [System.Windows.Forms.MessageBox]::Show(((T "Dein Code:" "Your code:") + "`r`n`r`n$code`r`n`r`n" + (T "(liegt in der Zwischenablage)`r`n`r`nGib ihn dem Mitspieler. Er gilt, solange dein Spiel laeuft. Nach OK startet X4." "(copied to the clipboard)`r`n`r`nGive it to your partner. It is valid while your game runs. X4 starts after OK.")), "X4 Koop") | Out-Null
    Start-Host $script:save $script:ohne $script:ip
} elseif ($script:save -and $script:role -eq "join") {
    Start-Client $script:save $script:ohne $script:ip
}
