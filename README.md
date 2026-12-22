# X4 Koop-Lobby

Ein **Koop-Menü mit Code** für den X4-Multiplayer-Mod von
[Neresco](https://github.com/Neresco/X4Multiplayer_Mod) (X4MP).

Dieses Repo enthält **nicht** den Mod selbst, sondern nur Ergänzungen. Die Installationsskripte holen den
Mod bei jedem Einrichten frisch von seiner GitHub-Seite. Alle Rechte am Mod liegen beim Autor.

## Was dazukommt

- Der Starter **„X4 Koop"** (Linux: Startmenü-Eintrag, Windows: Verknüpfung) startet X4 **ganz normal**, ohne Fragen.
  Alles Weitere passiert im Spiel unter Optionen → **Koop**:
  - **Im Titelbild: Beitreten** mit Code (der Spielstand des Hosts muss als `koop_start.xml.gz` im Speicherordner liegen).
  - **Im Spiel: Koop-Spiel hosten.** Das Menü speichert die Welt als `koop_start`, der Mod lädt sie und hostet; der Code steht im Menü.
  - Dazu Serverstatus und Mod-Liste als Information.
- **„X4 Koop (Auswahl)"**: Fenster mit Spielstandliste. **Hosten** lädt gleich einen gewählten Spielstand, **Beitreten** mit Code und gleichem
  Spielstand. Ohne Mods: Die Mods werden für die Sitzung beiseitegelegt und danach samt `content.xml` zurückgeholt.
- Steam: Als Startoption `~/.local/bin/x4-koop-starten %command%` eintragen, dann startet „Spielen" in Steam den Starter.
- Anpassungen am Startskript des Mods: AMD-Grafiktreiber nicht mehr fest vorgegeben, Ton und Eingabe nicht mehr abgeschaltet,
  richtige Steam-ID, Startart „Hauptmenü".

## Wichtig zu wissen

- Der Mod verbindet **direkt per TCP (Port 7778)**. Spieler außerhalb deines Netzes brauchen ein **VPN** (zum Beispiel Tailscale),
  der Code enthält die Adresse des Hosts. Eine Portfreigabe im Router geht auch, der Server hat aber **kein Passwort**.
- Der Mod hostet nur über „Spielstand laden und hosten". Aus einer laufenden Welt heraus kann er nicht hosten,
  deshalb startest du als Host über den Starter „X4 Koop".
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
curl -fsSL https://raw.githubusercontent.com/LucyWolf/x4-koop-lobby/master/install.sh | bash
```

Oder: aus dem Release den **Doppelklick-Installer** (`x4-koop-installer.desktop`, für Arch/CachyOS `…-arch-…`, für Debian/Ubuntu `…-deb-…`) laden und doppelklicken. Er richtet Pakete und Menüeintrag ein; beim ersten Start des Eintrags wird der Mod eingerichtet.

Danach gibt es im Startmenü den Eintrag **X4 Koop** (oder `x4-koop-starten`). Anderer Spielordner: `X4_DIR="/pfad/zu/X4 Foundations"` vor `bash` setzen.

Voraussetzung: `git`, `python3`, Steam läuft. Danach in X4 unter Einstellungen → Erweiterungen `x4native`, `x4mp`, `x4mp_stream` einschalten.

### Windows (Doppelklick)

1. Unter [Releases](https://github.com/LucyWolf/x4-koop-lobby/releases) die Datei **`X4-Koop-Setup.exe`** laden und starten.
   Windows meldet „Der Computer wurde durch Windows geschützt", weil die Datei nicht signiert ist: **Weitere Informationen → Trotzdem ausführen**.
2. Den X4-Ordner bestätigen (wird meist selbst gefunden) und die Frage zum geschützten UI-Modus beantworten.
3. In X4 unter Einstellungen → Erweiterungen `x4native`, `x4mp`, `x4mp_stream` einschalten und im Hauptmenü **Koop** wählen.

Das Setup ist in 10 Sprachen. Entfernen: Windows-Einstellungen → Apps → „X4 Koop-Lobby".
Das Setup und die Deinstallation laufen bei jeder Änderung automatisch in einer Windows-Testumgebung von GitHub (mit vorgetäuschtem X4-Ordner).
**Mit einem echten X4 unter Windows ist es noch nicht ausprobiert.**

Zum **Beitreten** startest du X4 über das mitgelieferte `x4mp.bat` im Spielordner (Startart „IN-GAME MENU", denselben Spielstandnamen wie der Host)
und gibst dann unter **Koop** den Code ein. Der Spielstand des Hosts muss bei dir liegen
(`Documents\Egosoft\X4\<ID>\save`).

Ohne Setup, per Hand: `.\install-windows.ps1 -GameDir "C:\...\X4 Foundations"` im entpackten Repo.

## Sprachen

Das Menü im Spiel folgt der Spielsprache: Deutsch, Englisch, Französisch, Spanisch, Italienisch, Brasilianisches Portugiesisch,
Polnisch, Russisch, Türkisch, Japanisch, Koreanisch, Chinesisch (vereinfacht und traditionell), sonst Englisch.
Deutsch und Englisch sind von Hand geschrieben, **alle anderen sind maschinell übersetzt**. Korrekturen sind willkommen
(`tools/sprachen.py`, danach `python3 tools/sprachen.py ui/x4mp_menu.lua`).

## Technik in Kürze

- X4s Lua darf keine Umgebungsvariablen lesen (`os` und `ffi.getenv` sind gesperrt). Das Startskript schreibt deshalb
  Startart, Spielstand und Adresse als Zeile `local __ENV = { … } -- ENVLINE` direkt in `x4mp_menu.lua`.
- Der Code besteht aus der IPv4-Adresse (4 Byte), einem Zufallswert und einem 16-Bit-Fingerabdruck der aktiven
  Erweiterungen, Base32-kodiert.
- Die Menüseite hängt sich in `optionDefinitions["main"]` des Optionsmenüs ein, das im Startmenü und im Spiel dasselbe ist.

## Lizenz

Die Ergänzungen in diesem Repo stehen unter der MIT-Lizenz (siehe `LICENSE`). `ui/x4mp_menu.lua` ist eine erweiterte
Fassung der gleichnamigen Datei aus dem X4MP-Mod; der Mod selbst hat keine Lizenzangabe.
