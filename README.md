# X4 Koop-Lobby

Ein **Koop-Menü mit Code** für den X4-Multiplayer-Mod von
[Neresco](https://github.com/Neresco/X4Multiplayer_Mod) (X4MP).

Dieses Repo enthält **nicht** den Mod selbst, sondern nur Ergänzungen. Die Installationsskripte holen den
Mod bei jedem Einrichten frisch von seiner GitHub-Seite. Alle Rechte am Mod liegen beim Autor.

## Was dazukommt

- Im Hauptmenü und im Optionsmenü (Esc) ein Eintrag **Koop**.
  - **Hosten:** zeigt, ob das Spiel schon hostet, den **Code** (`XXXX-XXXX-XXXX`) und die Mod-Liste.
  - **Beitreten:** Code eingeben, der Mod verbindet sich mit der Adresse darin.
  - **Mod-Prüfung:** Der Code enthält einen Fingerabdruck der aktiven Erweiterungen (DLCs, Mods).
    Stimmt er beim Beitreten nicht, bricht das Menü ab und zeigt die eigene Liste zum Vergleichen.
- **`x4-koop-starten`** (Linux): fragt *mit Mods / ohne Mods* und den Spielstand und startet X4
  als Host. „Ohne Mods" verschiebt deine Workshop-Mods für diese Sitzung nach `extensions_off/` und stellt sie danach wieder her.
- Anpassungen am Startskript des Mods: AMD-Grafiktreiber nicht mehr fest vorgegeben, Ton und Eingabe nicht mehr abgeschaltet,
  richtige Steam-ID, Startart „Hauptmenü".

## Wichtig zu wissen

- Der Mod verbindet **direkt per TCP (Port 7778)**. Spieler außerhalb deines Netzes brauchen ein **VPN** (zum Beispiel Tailscale),
  der Code enthält die Adresse des Hosts. Eine Portfreigabe im Router geht auch, der Server hat aber **kein Passwort**.
- Der Mod hostet nur über „Spielstand laden und hosten". Aus einer laufenden Welt heraus kann er nicht hosten,
  deshalb startest du als Host über `x4-koop-starten`.
- Alle Spieler brauchen **dieselben Erweiterungen** und **denselben Spielstand**. Die Spielstand-Übertragung macht der Mod
  per `scp` oder du kopierst die Datei von Hand.
- **Geschützter UI-Modus muss aus sein**, sonst darf der Mod seine Dateien nicht laden. X4 speichert den Schalter nicht;
  die Installationsskripte tragen ihn in die `config.xml` ein (`<uisafemode>false</uisafemode>`), dort bleibt er.
  Das heißt: Erweiterungen dürfen auf deinen Rechner zugreifen. Nur Mods installieren, denen du traust.
- Stand: Hosten, Code und Statusanzeige sind unter Linux getestet. **Beitreten per Code** und die **Windows-Fassung** wurden noch nicht
  vollständig gegengetestet.

## Installation

### Linux (X4-Linux-Fassung)

```bash
git clone https://github.com/LucyWolf/x4-koop-lobby.git
cd x4-koop-lobby
X4_DIR="/pfad/zu/X4 Foundations" ./install.sh     # X4_DIR weglassen = automatisch suchen
x4-koop-starten
```

Voraussetzung: `git`, `python3`, Steam läuft. Danach in X4 unter Einstellungen → Erweiterungen `x4native`, `x4mp`, `x4mp_stream` einschalten.

### Windows

PowerShell im entpackten Ordner:

```powershell
.\install-windows.ps1 -GameDir "C:\...\X4 Foundations"
```

Das Skript ist **ungetestet**. Danach X4 starten, Erweiterungen einschalten, im Hauptmenü **Koop** wählen.
Zum Beitreten braucht dein Gerät den Spielstand des Hosts (gleicher Dateiname).

## Technik in Kürze

- X4s Lua darf keine Umgebungsvariablen lesen (`os` und `ffi.getenv` sind gesperrt). Das Startskript schreibt deshalb
  Startart, Spielstand und Adresse als Zeile `local __ENV = { … } -- ENVLINE` direkt in `x4mp_menu.lua`.
- Der Code besteht aus der IPv4-Adresse (4 Byte), einem Zufallswert und einem 16-Bit-Fingerabdruck der aktiven
  Erweiterungen, Base32-kodiert.
- Die Menüseite hängt sich in `optionDefinitions["main"]` des Optionsmenüs ein, das im Startmenü und im Spiel dasselbe ist.

## Lizenz

Die Ergänzungen in diesem Repo stehen unter der MIT-Lizenz (siehe `LICENSE`). `ui/x4mp_menu.lua` ist eine erweiterte
Fassung der gleichnamigen Datei aus dem X4MP-Mod; der Mod selbst hat keine Lizenzangabe.
