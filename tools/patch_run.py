#!/usr/bin/env python3
"""Passt scripts/x4mp_run.sh des X4MP-Mods an (idempotent):
 - Startart "menu" (Hauptmenue statt Auto-Host/Join)
 - eigene Adresse fuer den Koop-Code (Tailscale, sonst Heimnetz (auch per WireGuard der Fritzbox))
 - schreibt Startart/Spielstand/Adresse in die Menue-Datei (X4s Lua darf keine Umgebungsvariablen lesen)
 - entfernt feste AMD-Grafikeinstellung, -nosound/-noinput und die falsche Steam-ID
"""
import sys

p = sys.argv[1]
s = open(p).read()
orig = s

s = s.replace('if [ "$ROLE" != "host" ] && [ "$ROLE" != "client" ]; then',
              'if [ "$ROLE" != "host" ] && [ "$ROLE" != "client" ] && [ "$ROLE" != "menu" ]; then', 1)

if 'Koop-Lobby' not in s:
    s = s.replace('export X4MP_AUTO="${ROLE}"', '''if [ "$ROLE" = "menu" ]; then unset X4MP_AUTO; else export X4MP_AUTO="${ROLE}"; fi
# --- Koop-Lobby: eigene Adresse fuer den Code ---
# 1) vorgegeben (X4MP_HOST_IP), 2) Tailscale, 3) oeffentliche IPv4 (nur mit X4MP_PUBLIC=1 und Portfreigabe), 4) Heimnetz
if [ -z "${X4MP_HOST_IP:-}" ]; then
    X4MP_HOST_IP="$(tailscale ip -4 2>/dev/null | head -1 || true)"
fi
if [ -z "${X4MP_HOST_IP:-}" ] && [ "${X4MP_PUBLIC:-0}" = "1" ]; then
    X4MP_HOST_IP="$(curl -s -4 --max-time 5 https://api.ipify.org 2>/dev/null | grep -E '^[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+$' | head -1 || true)"
fi
if [ -z "${X4MP_HOST_IP:-}" ]; then
    X4MP_HOST_IP="$(ip -4 route get 1.1.1.1 2>/dev/null | sed -n 's/.* src \\([0-9.]*\\).*/\\1/p' | head -1 || true)"
fi
export X4MP_HOST_IP''', 1)

if 'ENVLINE' not in s:
    marker = '# --- Launch ----------------------------------------------------------------'
    add = '''# --- Werte fuers Koop-Menue (X4s Lua darf keine Umgebungsvariablen lesen) ---
safe() { printf '%s' "$1" | tr -cd 'A-Za-z0-9._-'; }
MENU_LUA="${GAME_DIR}/extensions/x4mp/ui/x4mp_menu.lua"
if [ -f "${MENU_LUA}" ]; then
    sed -i "s|^local __ENV = .* -- ENVLINE.*\\$|local __ENV = { AUTO = \\"$(safe "${ROLE}")\\", SAVE = \\"$(safe "${X4MP_SAVE:-}")\\", HOST_IP = \\"$(safe "${X4MP_HOST_IP:-}")\\", SERVER_IP = \\"$(safe "${X4MP_SERVER_IP:-}")\\" } -- ENVLINE (vom Startskript ersetzt)|" "${MENU_LUA}" || true
fi

'''
    if marker in s:
        s = s.replace(marker, add + marker, 1)

s = s.replace('if [ "$ROLE" = "client" ] && [ -n "${X4MP_SAVE:-}" ]; then',
              'if [ "$ROLE" = "client" ] && [ -n "${X4MP_SAVE:-}" ] && [ "${X4MP_NO_SYNC:-0}" != "1" ]; then', 1)
s = s.replace('export SteamAppId="294140"', 'export SteamAppId="392160"')
s = s.replace('export SteamGameId="294140"', 'export SteamGameId="392160"')
s = s.replace('export VK_ICD_FILENAMES="/usr/share/vulkan/icd.d/radeon_icd.x86_64.json"',
              '# (Original erzwang hier den AMD-Vulkan-Treiber; entfernt, damit NVIDIA/Intel gehen)')
s = s.replace(' -nologo -nosound -noinput ', ' -nologo ')

if s == orig:
    print("nichts zu aendern (schon angepasst)")
else:
    open(p, "w").write(s)
    print("angepasst:", p)
