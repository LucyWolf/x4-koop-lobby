#!/bin/bash
# Installiert den X4MP-Mod (Neresco) + Koop-Lobby-Menue + Startskript (Linux).
#   X4_DIR="/pfad/zu/X4 Foundations" ./install.sh
set -eu
HIER="$(cd "$(dirname "$0")" && pwd)"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}/x4-koop-lobby"
MOD_REPO="https://github.com/Neresco/X4Multiplayer_Mod.git"

suche_spiel() {
    for d in "$HOME/.local/share/Steam/steamapps/common/X4 Foundations" \
             "$HOME/.steam/steam/steamapps/common/X4 Foundations" \
             /mnt/*/SteamLibrary/steamapps/common/"X4 Foundations" \
             /run/media/*/*/SteamLibrary/steamapps/common/"X4 Foundations"; do
        [ -f "$d/X4" ] && { echo "$d"; return; }
    done
}
GAME="${X4_DIR:-$(suche_spiel)}"
[ -n "$GAME" ] && [ -f "$GAME/X4" ] || { echo "X4 (Linux-Fassung) nicht gefunden. Setze X4_DIR." >&2; exit 1; }
command -v git >/dev/null && command -v python3 >/dev/null || { echo "git und python3 werden gebraucht." >&2; exit 1; }
echo ">> Spiel: $GAME"

mkdir -p "$DATA"
if [ -d "$DATA/x4mp-release/.git" ]; then
    git -C "$DATA/x4mp-release" pull -q --ff-only || true
else
    git clone -q --depth 1 "$MOD_REPO" "$DATA/x4mp-release"
fi
echo ">> X4MP-Mod geholt (unveraendert von $MOD_REPO)"

X4MP_GAME_DIR="$GAME" bash "$DATA/x4mp-release/install.sh"
cp "$HIER/ui/x4mp_menu.lua" "$GAME/extensions/x4mp/ui/x4mp_menu.lua"
echo ">> Koop-Menue eingebaut"
python3 "$HIER/tools/patch_run.py" "$DATA/x4mp-release/scripts/x4mp_run.sh"

mkdir -p "$HOME/.local/bin"
cp "$HIER/x4-koop-starten" "$HOME/.local/bin/x4-koop-starten"
chmod +x "$HOME/.local/bin/x4-koop-starten"
echo ">> Starter: x4-koop-starten  (liegt in ~/.local/bin)"

PROFIL="$(ls -d "$HOME"/.config/EgoSoft/X4/*/save 2>/dev/null | head -1 | xargs -r dirname)"
echo
echo "NOCH ZU TUN: In X4 muss der geschuetzte UI-Modus aus sein, sonst laedt der Mod nicht."
if [ -n "$PROFIL" ] && [ ! -e "$PROFIL/config.xml" ]; then
    read -r -p "Soll ich dafuer $PROFIL/config.xml mit <uisafemode>false</uisafemode> anlegen? [j/N] " J
    case "$J" in j|J|ja|Ja)
        printf '<?xml version="1.0" encoding="UTF-8"?>\n<root>\n  <uisafemode>false</uisafemode>\n</root>\n' > "$PROFIL/config.xml"
        echo ">> config.xml angelegt." ;;
    esac
else
    echo "   config.xml existiert schon oder Profil nicht gefunden: Zeile <uisafemode>false</uisafemode> vor </root> eintragen."
fi
echo "Fertig. Start: x4-koop-starten"
