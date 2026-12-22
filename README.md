# X4 Koop-Lobby

Ein **Koop-Menü mit Code** für den X4-Multiplayer-Mod von
[Neresco](https://github.com/Neresco/X4Multiplayer_Mod) (X4MP).

Dieses Repo enthält **nicht** den Mod selbst, sondern nur Ergänzungen. Die Installationsskripte holen den
Mod bei jedem Einrichten frisch von seiner GitHub-Seite. Alle Rechte am Mod liegen beim Autor.

## Was dazukommt

- **X4 ganz normal starten** (Steam „Spielen“), ohne Starter und ohne Steam-Startoption. X4 startet wie immer im
  Titelbild. Die kleine Erweiterung **`x4koop`** lädt vor dem Mod und stellt ihn im Spiel selbst ein
  (`extensions/x4koop/x4koop.cfg`):
  - **`host=1`**: Lädst du einen Spielstand (Laden-Menü), wird er nach `koop_start` kopiert und vom Mod **als Host
    geladen**. Es gibt nur einen Ladebildschirm, danach wartet der Server auf Port 7778.
  - **`host=0`** (Standard): Laden bleibt ganz normal.
- **Beitreten im Titelbild**: Optionen → **Koop**, die Adresse des Hosts eintragen (zum Beispiel `192.168.178.46`,
  ein Code geht auch) → **Beitreten**. Der Spielstand des Hosts muss vorher als `koop_start.xml.gz` im eigenen
  Speicherordner liegen.
- **„Zurück zum Hauptmenü“** führt auch nach dem Hosten ins Titelbild. Ohne die Anpassung baut X4 dort die
  Multiplayer-Welt neu auf, und man landet in einem neuen Spiel.
- Weiterhin dabei, aber nicht mehr nötig: der Starter **„X4 Koop“** und **„X4 Koop (Auswahl)“** (Fenster mit
  Spielstandliste, „ohne Mods“). Was der Starter setzt, lässt `x4koop` unangetastet.
- Anpassungen am Startskript des Mods: AMD-Grafiktreiber nicht mehr fest vorgegeben, Ton und Eingabe nicht mehr abgeschaltet,
  richtige Steam-ID, Startart „Hauptmenü“.

## Wichtig zu wissen

- Der Mod verbindet **direkt per TCP (Port 7778)**. Spieler außerhalb deines Netzes brauchen ein **VPN** (zum Beispiel Tailscale),
  der Code enthält die Adresse des Hosts. Eine Portfreigabe im Router geht auch, der Server hat aber **kein Passwort**.
- Der Mod hostet nur über „Spielstand laden und hosten“. Aus einer laufenden Welt heraus kann er nicht hosten,
  deshalb hängt `x4koop` sich ans Laden.
- Linux-Firewall (ufw): `sudo ufw allow from 192.168.178.0/24 to any port 7778 proto tcp` (eigenes Netz anpassen).
- Alle Spieler brauchen **dieselben Erweiterungen** und **denselben Spielstand**. Die Spielstand-Übertragung macht der Mod
  per `scp` oder du kopierst die Datei von Hand.
- **Geschützter UI-Modus muss aus sein**, sonst darf der Mod seine Dateien nicht laden. X4 speichert den Schalter nicht;
  die Installationsskripte tragen ihn in die `config.xml` ein (`<uisafemode>false</uisafemode>`), dort bleibt er.
  Das heißt: Erweiterungen dürfen auf deinen Rechner zugreifen. Nur Mods installieren, denen du traust.
- Stand: Unter Linux sind getestet: normaler Start ins Titelbild, Laden als Host (online, von einem zweiten Rechner
  erreichbar) und „Zurück zum Hauptmenü“. Die Windows-Fassung von `x4koop` ist nur unter Wine geprüft.
  **Beitreten** von einem zweiten Rechner ist noch nicht gegengetestet.

## Installation

### Linux (X4-Linux-Fassung)

```bash
curl -fsSL https://raw.githubusercontent.com/LucyWolf/x4-koop-lobby/master/install.sh | bash
```

Oder: aus dem Release den **Doppelklick-Installer** (`x4-koop-installer.desktop`, für Arch/CachyOS `…-arch-…`, für Debian/Ubuntu `…-deb-…`) laden und doppelklicken. Er richtet Pakete und Menüeintrag ein; beim ersten Start des Eintrags wird der Mod eingerichtet.

Danach gibt es im Startmenü den Eintrag **X4 Koop** (oder `x4-koop-starten`). Anderer Spielordner: `X4_DIR="/pfad/zu/X4 Foundations"` vor `bash` setzen.

Voraussetzung: `git`, `python3`, Steam läuft. Danach in X4 unter Einstellungen → Erweiterungen `x4native`, `x4koop`, `x4mp`, `x4mp_stream` einschalten.
Wer hosten will, setzt in `extensions/x4koop/x4koop.cfg` die Zeile `host=1`.

### Windows (Doppelklick)

1. Unter [Releases](https://github.com/LucyWolf/x4-koop-lobby/releases) die Datei **`X4-Koop-Setup.exe`** laden und starten.
   Windows meldet „Der Computer wurde durch Windows geschützt", weil die Datei nicht signiert ist: **Weitere Informationen → Trotzdem ausführen**.
2. Den X4-Ordner bestätigen (wird meist selbst gefunden) und die Frage zum geschützten UI-Modus beantworten.
3. In X4 unter Einstellungen → Erweiterungen `x4native`, `x4koop`, `x4mp`, `x4mp_stream` einschalten.

Das Setup ist in 10 Sprachen. Entfernen: Windows-Einstellungen → Apps → „X4 Koop-Lobby".
Das Setup und die Deinstallation laufen bei jeder Änderung automatisch in einer Windows-Testumgebung von GitHub (mit vorgetäuschtem X4-Ordner).
**Mit einem echten X4 unter Windows ist es noch nicht ausprobiert.**

Zum **Beitreten** X4 ganz normal über Steam starten, den Spielstand des Hosts als `koop_start.xml.gz` nach
`Documents\Egosoft\X4\<ID>\save` legen und im Titelbild unter Optionen → **Koop** die Adresse des Hosts eintragen.

Ohne Setup, per Hand: `.\install-windows.ps1 -GameDir "C:\...\X4 Foundations"` im entpackten Repo.

## Sprachen

Das Menü im Spiel folgt der Spielsprache: Deutsch, Englisch, Französisch, Spanisch, Italienisch, Brasilianisches Portugiesisch,
Polnisch, Russisch, Türkisch, Japanisch, Koreanisch, Chinesisch (vereinfacht und traditionell), sonst Englisch.
Deutsch und Englisch sind von Hand geschrieben, **alle anderen sind maschinell übersetzt**. Korrekturen sind willkommen
(`tools/sprachen.py`, danach `python3 tools/sprachen.py ui/x4mp_menu.lua`).

## Technik in Kürze

- X4MP liest seine Einstellungen nur per `getenv()` in seinem `x4native_init`. `x4koop` (Quelltext in `x4koop/native/x4koop.c`,
  gebaut mit `tools/build_x4koop.sh`) hat bei x4native die kleinere Priorität (10 statt 50) und setzt die Werte vorher im
  laufenden Prozess. Unter Windows geschieht das in der UCRT, aus der `x4mp.dll` liest.
- Laden: Das Menü schickt den Namen des Spielstands per x4native-Ereignis `x4koop_load` an `x4koop`. Das kopiert ihn
  nach `koop_start`, setzt für diesen einen Ladevorgang `X4MP_AUTO=host` (x4native lädt beim Laden alle Erweiterungen
  neu, der Mod würde den Auftrag sonst vergessen) und sendet `x4mp_host_request`. Ist die Welt geladen, wird
  `X4MP_AUTO` zurückgenommen. Antwortet `x4koop` nicht binnen 3 Sekunden, lädt X4 normal.
- Testschalter: `X4KOOP_TEST=<spielstand>` löst im Titelbild einmal „Laden“ aus, ohne Mausklick.
- X4s Lua darf keine Umgebungsvariablen lesen (`os` und `ffi.getenv` sind gesperrt). Das Startskript schreibt deshalb
  Startart, Spielstand und Adresse als Zeile `local __ENV = { … } -- ENVLINE` direkt in `x4mp_menu.lua`.
- Der Code besteht aus der IPv4-Adresse (4 Byte), einem Zufallswert und einem 16-Bit-Fingerabdruck der aktiven
  Erweiterungen, Base32-kodiert.
- Die Menüseite hängt sich in `optionDefinitions["main"]` des Optionsmenüs ein, das im Startmenü und im Spiel dasselbe ist.

## Lizenz

Die Ergänzungen in diesem Repo stehen unter der MIT-Lizenz (siehe `LICENSE`). `ui/x4mp_menu.lua` ist eine erweiterte
Fassung der gleichnamigen Datei aus dem X4MP-Mod; der Mod selbst hat keine Lizenzangabe.
