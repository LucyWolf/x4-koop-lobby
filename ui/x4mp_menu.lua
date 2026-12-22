-- X4MP - Multiplayer menu integration
--
-- Adds "Host Multiplayer" / "Join Multiplayer" entries to the X4 main menu
-- (OptionsMenu). Clicking a button triggers the native x4mp bridge:
--
--   Lua (this file)  -> api.raise_event("x4mp_host_request")
--     C++ (x4native) -> dispatches to event bus
--       C++ (x4mp)   -> on_host_request() -> NewMultiplayerGame()
--
-- The same pattern applies for "x4mp_join_request" (with the server IP as arg).
--
-- Menu injection strategy:
--   The main menu is the vanilla "OptionsMenu" (gameoptions.lua). Its options
--   live in `config.optionDefinitions["main"]`, where `config` is a local
--   upvalue of menu.displayOptions. We pull that upvalue (same trick as
--   x4n_settings_menu.lua) and append two rows to the main menu. We then wrap
--   menu.submenuHandler to intercept our custom submenu names and trigger the
--   host/join actions instead of navigating.
--
-- IMPORTANT: this file may execute BEFORE x4native.lua sets
-- _G.__X4NATIVE_API. We therefore do NOT fail at load time when the API is
-- missing; instead we retry on every UI-init event until the API appears.

local api = _G.__X4NATIVE_API

-- Werte vom Startskript: ui/x4mp_env.lua setzt _G.__X4MP_ENV (os.getenv und ffi.getenv sind in X4s Lua gesperrt).
local __ENV = { AUTO = "", SAVE = "koop_start", HOST_IP = "", SERVER_IP = "" } -- ENVLINE (vom Startskript ersetzt)
local function env(name)
    local t = __ENV
    local key = tostring(name):gsub("^X4MP_", "")
    if type(t) == "table" and t[key] ~= nil and t[key] ~= "" then return tostring(t[key]) end
    local v
    if os and os.getenv then v = os.getenv(name) end
    if v and v ~= "" then return v end
    return nil
end

local function server_address()
    local addr = env("X4MP_SERVER_IP")
    if addr and addr ~= "" then return addr end
    return "192.168.1.16"
end

-- ---------------------------------------------------------------------------
-- Trigger helpers (round-trip through the x4native bridge)
-- ---------------------------------------------------------------------------

local function trigger_host()
    if api and api.log then api.log(1, "X4MP menu: requesting HOST") end
    -- Call the C++ event directly. The x4mp extension subscribes to
    -- "x4mp_host_request" via api->subscribe(). api.raise_event() dispatches
    -- through the core event bus to all matching subscriptions.
    pcall(function()
        api.raise_event("x4mp_host_request")
    end)
end

local function trigger_join(addr_override)
    local addr = addr_override or server_address()
    if api and api.log then api.log(1, "X4MP menu: requesting JOIN -> " .. tostring(addr)) end
    -- Call the C++ event directly. The x4mp extension subscribes to
    -- "x4mp_join_request" via api->subscribe(). api.raise_event() dispatches
    -- through the core event bus to all matching subscriptions.
    pcall(function()
        api.raise_event("x4mp_join_request", addr)
    end)
end

-- ---------------------------------------------------------------------------
-- Menu injection (OptionsMenu upvalue pattern)
-- ---------------------------------------------------------------------------

local function find_options_menu()
    if type(Menus) ~= "table" then return nil end
    for _, m in ipairs(Menus) do
        if m and m.name == "OptionsMenu" then return m end
    end
    return nil
end

local _debug
local function load_debug()
    if _debug ~= nil then return _debug end
    local ok, lib = pcall(require, "debug")
    _debug = (ok and type(lib) == "table") and lib or false
    return _debug
end

local function get_config_upvalue(fn)
    if type(fn) ~= "function" then return nil end
    local d = load_debug()
    if not d or not d.getupvalue then return nil end
    for i = 1, 100 do
        local name, val = d.getupvalue(fn, i)
        if not name then return nil end
        if name == "config" then return val end
    end
    return nil
end


-- ---------------------------------------------------------------------------
-- Koop-Lobby: ein Eintrag "Koop" im Hauptmenue (Startmenue und Optionsmenue)
-- mit Untermenue: Hosten (zeigt Code + Mod-Liste), Beitreten (Code eingeben,
-- Mod-Fingerabdruck wird geprueft). Der Code enthaelt IPv4 + Zufallswert +
-- Fingerabdruck der aktiven Erweiterungen.
-- ---------------------------------------------------------------------------
-- SPRACHEN-BEGIN (erzeugt von tools/sprachen.py - nicht von Hand aendern)
local TR = {
  [44] = {
    koop = "Co-op",
    host_h = "Host",
    host_btn = "Host co-op game",
    already = "This game is already hosting (save %s).",
    server_on = "Server: running (port 7778) - waiting for players",
    no_addr = "No address found (X4MP_HOST_IP missing). Start X4 with the co-op launcher.",
    vpn_hint = "Note: players outside your network need a VPN (WireGuard). The code contains this computer's VPN address.",
    code_label = "Your code:",
    code_note = "The code is valid until you restart X4. Give it to your co-op partner.",
    join_h = "Join",
    code_desc = "Address or code",
    join_btn = "Join",
    err_code = "Invalid address or code. Example: 192.168.178.46",
    err_mods = "The mods do not match. Compare the host's mod list with yours (below) and load the same extensions.",
    connecting = "Connecting to %s ...",
    host_newgame = "Hosting and joining work only through the X4 Koop launcher (pick your save there), not from this menu. This page shows the code and the mod list.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Active mods in this game (%d, fingerprint %s)",
  },
  [49] = {
    koop = "Koop",
    host_h = "Hosten",
    host_btn = "Koop-Spiel hosten",
    already = "Dieses Spiel hostet bereits (Spielstand %s).",
    server_on = "Server: gestartet (Port 7778) - wartet auf Mitspieler",
    no_addr = "Keine Adresse gefunden (X4MP_HOST_IP fehlt). Starte X4 über das Koop-Startskript.",
    vpn_hint = "Hinweis: Mitspieler außerhalb deines Netzes brauchen ein VPN (WireGuard). Der Code enthält die VPN-Adresse dieses Rechners.",
    code_label = "Dein Code:",
    code_note = "Der Code gilt, bis du X4 neu startest. Gib ihn deinem Mitspieler.",
    join_h = "Beitreten",
    code_desc = "Adresse oder Code",
    join_btn = "Beitreten",
    err_code = "Ungültige Adresse oder Code. Beispiel: 192.168.178.46",
    err_mods = "Die Mods sind nicht gleich. Vergleiche die Mod-Liste des Hosts mit deiner (unten) und lade dieselben Erweiterungen.",
    connecting = "Verbinde mit %s ...",
    host_newgame = "Hosten und Beitreten gehen nur über den Starter X4 Koop (dort den Spielstand wählen), nicht aus diesem Menü. Hier siehst du Code und Mod-Liste.",
    restart_msg = "Deine Welt wird gespeichert. Nach etwa 10 Sekunden lädt X4 sie als Host neu (Ladebildschirm) - dein Code steht unten.",
    join_hint = "Adresse des Hosts (z. B. 192.168.178.46) oder Code eintragen. Vorher den Spielstand des Hosts als koop_start.xml.gz in deinen Speicherordner legen. Der Host ist beim Start von X4 automatisch online.",
    addr_label = "Meine Adresse für den Code (VPN- oder Heimnetz-Adresse dieses PCs, z. B. 192.168.178.20):",
    addr_missing = "Bitte zuerst deine Adresse eintragen (vier Zahlen mit Punkten).",
    mods_h = "Aktive Mods dieses Spiels (%d, Fingerabdruck %s)",
  },
  [33] = {
    koop = "Coop",
    host_h = "Héberger",
    host_btn = "Héberger une partie coop",
    already = "Cette partie est déjà hébergée (sauvegarde %s).",
    server_on = "Serveur : démarré (port 7778) - en attente de joueurs",
    no_addr = "Aucune adresse trouvée (X4MP_HOST_IP manquant). Lancez X4 avec le lanceur coop.",
    vpn_hint = "Remarque : les joueurs hors de votre réseau ont besoin d'un VPN (WireGuard). Le code contient l'adresse VPN de cet ordinateur.",
    code_label = "Votre code :",
    code_note = "Le code reste valable jusqu'au redémarrage de X4. Donnez-le à votre partenaire.",
    join_h = "Rejoindre",
    code_desc = "Code du salon",
    join_btn = "Rejoindre",
    err_code = "Code invalide. Format : XXXX-XXXX-XXXX",
    err_mods = "Les mods ne correspondent pas. Comparez la liste de l'hôte avec la vôtre (ci-dessous) et chargez les mêmes extensions.",
    connecting = "Connexion à %s ...",
    host_newgame = "Depuis ce menu, le mod ne peut héberger qu'une NOUVELLE partie. Pour héberger votre sauvegarde : quittez X4 et utilisez le lanceur coop.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Mods actifs dans cette partie (%d, empreinte %s)",
  },
  [34] = {
    koop = "Cooperativo",
    host_h = "Alojar",
    host_btn = "Alojar partida cooperativa",
    already = "Esta partida ya está alojada (partida guardada %s).",
    server_on = "Servidor: iniciado (puerto 7778) - esperando jugadores",
    no_addr = "No se encontró dirección (falta X4MP_HOST_IP). Inicia X4 con el lanzador cooperativo.",
    vpn_hint = "Nota: los jugadores fuera de tu red necesitan una VPN (WireGuard). El código contiene la dirección VPN de este equipo.",
    code_label = "Tu código:",
    code_note = "El código es válido hasta que reinicies X4. Dáselo a tu compañero.",
    join_h = "Unirse",
    code_desc = "Código de sala",
    join_btn = "Unirse",
    err_code = "Código no válido. Formato: XXXX-XXXX-XXXX",
    err_mods = "Los mods no coinciden. Compara la lista del anfitrión con la tuya (abajo) y carga las mismas extensiones.",
    connecting = "Conectando con %s ...",
    host_newgame = "Desde este menú el mod solo puede alojar una partida NUEVA. Para alojar tu partida guardada: cierra X4 y usa el lanzador cooperativo.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Mods activos en esta partida (%d, huella %s)",
  },
  [39] = {
    koop = "Co-op",
    host_h = "Ospita",
    host_btn = "Ospita partita co-op",
    already = "Questa partita è già ospitata (salvataggio %s).",
    server_on = "Server: avviato (porta 7778) - in attesa di giocatori",
    no_addr = "Nessun indirizzo trovato (manca X4MP_HOST_IP). Avvia X4 con il launcher co-op.",
    vpn_hint = "Nota: i giocatori fuori dalla tua rete hanno bisogno di una VPN (WireGuard). Il codice contiene l'indirizzo VPN di questo computer.",
    code_label = "Il tuo codice:",
    code_note = "Il codice è valido finché non riavvii X4. Dallo al tuo compagno.",
    join_h = "Unisciti",
    code_desc = "Codice lobby",
    join_btn = "Unisciti",
    err_code = "Codice non valido. Formato: XXXX-XXXX-XXXX",
    err_mods = "Le mod non corrispondono. Confronta l'elenco dell'host con il tuo (sotto) e carica le stesse estensioni.",
    connecting = "Connessione a %s ...",
    host_newgame = "Da questo menu la mod può ospitare solo una NUOVA partita. Per ospitare il tuo salvataggio: chiudi X4 e usa il launcher co-op.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Mod attive in questa partita (%d, impronta %s)",
  },
  [55] = {
    koop = "Co-op",
    host_h = "Hospedar",
    host_btn = "Hospedar jogo cooperativo",
    already = "Este jogo já está hospedando (jogo salvo %s).",
    server_on = "Servidor: iniciado (porta 7778) - aguardando jogadores",
    no_addr = "Nenhum endereço encontrado (falta X4MP_HOST_IP). Inicie o X4 pelo iniciador cooperativo.",
    vpn_hint = "Observação: jogadores fora da sua rede precisam de uma VPN (WireGuard). O código contém o endereço VPN deste computador.",
    code_label = "Seu código:",
    code_note = "O código vale até você reiniciar o X4. Passe-o ao seu parceiro.",
    join_h = "Entrar",
    code_desc = "Código da sala",
    join_btn = "Entrar",
    err_code = "Código inválido. Formato: XXXX-XXXX-XXXX",
    err_mods = "Os mods não são iguais. Compare a lista do anfitrião com a sua (abaixo) e carregue as mesmas extensões.",
    connecting = "Conectando a %s ...",
    host_newgame = "Neste menu o mod só pode hospedar um jogo NOVO. Para hospedar seu jogo salvo: feche o X4 e use o iniciador cooperativo.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Mods ativos neste jogo (%d, impressão digital %s)",
  },
  [48] = {
    koop = "Koop",
    host_h = "Hostuj",
    host_btn = "Hostuj grę kooperacyjną",
    already = "Ta gra już jest hostowana (zapis %s).",
    server_on = "Serwer: uruchomiony (port 7778) - czeka na graczy",
    no_addr = "Nie znaleziono adresu (brak X4MP_HOST_IP). Uruchom X4 przez program startowy koop.",
    vpn_hint = "Uwaga: gracze spoza Twojej sieci potrzebują VPN (WireGuard). Kod zawiera adres VPN tego komputera.",
    code_label = "Twój kod:",
    code_note = "Kod jest ważny do ponownego uruchomienia X4. Przekaż go współgraczowi.",
    join_h = "Dołącz",
    code_desc = "Kod lobby",
    join_btn = "Dołącz",
    err_code = "Nieprawidłowy kod. Format: XXXX-XXXX-XXXX",
    err_mods = "Mody się różnią. Porównaj listę hosta ze swoją (poniżej) i załaduj te same rozszerzenia.",
    connecting = "Łączenie z %s ...",
    host_newgame = "Z tego menu mod może hostować tylko NOWĄ grę. Aby hostować swój zapis: zamknij X4 i użyj programu startowego koop.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Aktywne mody w tej grze (%d, odcisk %s)",
  },
  [7] = {
    koop = "Кооп",
    host_h = "Хостинг",
    host_btn = "Создать кооперативную игру",
    already = "Эта игра уже запущена как хост (сохранение %s).",
    server_on = "Сервер: запущен (порт 7778) - ожидание игроков",
    no_addr = "Адрес не найден (нет X4MP_HOST_IP). Запустите X4 через кооп-лаунчер.",
    vpn_hint = "Примечание: игрокам вне вашей сети нужен VPN (WireGuard). Код содержит VPN-адрес этого компьютера.",
    code_label = "Ваш код:",
    code_note = "Код действует до перезапуска X4. Передайте его напарнику.",
    join_h = "Присоединиться",
    code_desc = "Код лобби",
    join_btn = "Присоединиться",
    err_code = "Неверный код. Формат: XXXX-XXXX-XXXX",
    err_mods = "Моды не совпадают. Сравните список хоста со своим (ниже) и загрузите те же расширения.",
    connecting = "Подключение к %s ...",
    host_newgame = "Из этого меню мод может создать только НОВУЮ игру. Чтобы запустить своё сохранение: закройте X4 и используйте кооп-лаунчер.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Активные моды в этой игре (%d, отпечаток %s)",
  },
  [90] = {
    koop = "Koop",
    host_h = "Sunucu ol",
    host_btn = "Koop oyunu barındır",
    already = "Bu oyun zaten barındırılıyor (kayıt %s).",
    server_on = "Sunucu: çalışıyor (bağlantı noktası 7778) - oyuncular bekleniyor",
    no_addr = "Adres bulunamadı (X4MP_HOST_IP eksik). X4'ü koop başlatıcısıyla çalıştırın.",
    vpn_hint = "Not: ağınızın dışındaki oyuncuların VPN'e (WireGuard) ihtiyacı vardır. Kod, bu bilgisayarın VPN adresini içerir.",
    code_label = "Kodunuz:",
    code_note = "Kod, X4'ü yeniden başlatana kadar geçerlidir. Koop arkadaşınıza verin.",
    join_h = "Katıl",
    code_desc = "Lobi kodu",
    join_btn = "Katıl",
    err_code = "Geçersiz kod. Biçim: XXXX-XXXX-XXXX",
    err_mods = "Modlar eşleşmiyor. Sunucunun mod listesini kendi listenizle (aşağıda) karşılaştırın ve aynı uzantıları yükleyin.",
    connecting = "%s adresine bağlanılıyor ...",
    host_newgame = "Bu menüden mod yalnızca YENİ bir oyun barındırabilir. Kaydınızı barındırmak için: X4'ü kapatın ve koop başlatıcısını kullanın.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "Bu oyundaki etkin modlar (%d, parmak izi %s)",
  },
  [81] = {
    koop = "協力プレイ",
    host_h = "ホスト",
    host_btn = "協力プレイをホストする",
    already = "このゲームはすでにホスト中です（セーブ %s）。",
    server_on = "サーバー: 起動中（ポート 7778）- 参加者を待っています",
    no_addr = "アドレスが見つかりません（X4MP_HOST_IP がありません）。協力プレイ用ランチャーから X4 を起動してください。",
    vpn_hint = "注意: ネットワーク外のプレイヤーには VPN（WireGuard）が必要です。コードにはこのコンピューターの VPN アドレスが含まれます。",
    code_label = "あなたのコード:",
    code_note = "コードは X4 を再起動するまで有効です。協力相手に伝えてください。",
    join_h = "参加",
    code_desc = "ロビーコード",
    join_btn = "参加する",
    err_code = "コードが無効です。形式: XXXX-XXXX-XXXX",
    err_mods = "MOD が一致しません。ホストの MOD 一覧と自分の一覧（下）を比べ、同じ拡張機能を読み込んでください。",
    connecting = "%s に接続しています ...",
    host_newgame = "このメニューからは新規ゲームしかホストできません。セーブをホストするには、X4 を終了して協力プレイ用ランチャーを使ってください。",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "このゲームで有効な MOD（%d 件、フィンガープリント %s）",
  },
  [82] = {
    koop = "협동",
    host_h = "호스트",
    host_btn = "협동 게임 호스트",
    already = "이 게임은 이미 호스트 중입니다 (저장 파일 %s).",
    server_on = "서버: 실행 중 (포트 7778) - 플레이어 대기 중",
    no_addr = "주소를 찾을 수 없습니다 (X4MP_HOST_IP 없음). 협동 실행기로 X4를 시작하세요.",
    vpn_hint = "참고: 네트워크 밖의 플레이어는 VPN(WireGuard)이 필요합니다. 코드에는 이 컴퓨터의 VPN 주소가 들어 있습니다.",
    code_label = "내 코드:",
    code_note = "코드는 X4를 다시 시작할 때까지 유효합니다. 협동 상대에게 알려 주세요.",
    join_h = "참가",
    code_desc = "로비 코드",
    join_btn = "참가",
    err_code = "잘못된 코드입니다. 형식: XXXX-XXXX-XXXX",
    err_mods = "모드가 일치하지 않습니다. 호스트의 모드 목록과 내 목록(아래)을 비교하고 같은 확장 기능을 불러오세요.",
    connecting = "%s에 연결하는 중 ...",
    host_newgame = "이 메뉴에서는 새 게임만 호스트할 수 있습니다. 저장 파일을 호스트하려면 X4를 종료하고 협동 실행기를 사용하세요.",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "이 게임의 활성 모드 (%d개, 지문 %s)",
  },
  [86] = {
    koop = "合作",
    host_h = "主持",
    host_btn = "主持合作游戏",
    already = "此游戏已在主持中（存档 %s）。",
    server_on = "服务器：已启动（端口 7778）- 等待玩家",
    no_addr = "未找到地址（缺少 X4MP_HOST_IP）。请通过合作启动器启动 X4。",
    vpn_hint = "提示：你网络之外的玩家需要 VPN（WireGuard）。代码包含这台电脑的 VPN 地址。",
    code_label = "你的代码：",
    code_note = "代码在你重启 X4 之前有效。请把它告诉你的合作伙伴。",
    join_h = "加入",
    code_desc = "大厅代码",
    join_btn = "加入",
    err_code = "代码无效。格式：XXXX-XXXX-XXXX",
    err_mods = "模组不一致。请对比主机的模组列表与你的列表（下方），并加载相同的扩展。",
    connecting = "正在连接 %s ...",
    host_newgame = "通过此菜单，模组只能主持新游戏。要主持你的存档：请退出 X4 并使用合作启动器。",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "本游戏中已启用的模组（%d 个，指纹 %s）",
  },
  [88] = {
    koop = "合作",
    host_h = "主持",
    host_btn = "主持合作遊戲",
    already = "此遊戲已在主持中（存檔 %s）。",
    server_on = "伺服器：已啟動（連接埠 7778）- 等待玩家",
    no_addr = "找不到位址（缺少 X4MP_HOST_IP）。請透過合作啟動器啟動 X4。",
    vpn_hint = "提示：你網路之外的玩家需要 VPN（WireGuard）。代碼包含這台電腦的 VPN 位址。",
    code_label = "你的代碼：",
    code_note = "代碼在你重新啟動 X4 之前有效。請告訴你的合作夥伴。",
    join_h = "加入",
    code_desc = "大廳代碼",
    join_btn = "加入",
    err_code = "代碼無效。格式：XXXX-XXXX-XXXX",
    err_mods = "模組不一致。請比對主機的模組清單與你的清單（下方），並載入相同的擴充。",
    connecting = "正在連線到 %s ...",
    host_newgame = "透過此選單，模組只能主持新遊戲。要主持你的存檔：請結束 X4 並使用合作啟動器。",
    restart_msg = "Saving your world. After about 10 seconds X4 reloads it as host (loading screen) - your code is shown below.",
    join_hint = "Enter the host's address (e.g. 192.168.178.46) or code. First put the host's save as koop_start.xml.gz into your save folder. The host goes online automatically when starting X4.",
    addr_label = "My address for the code (the VPN or home-network address of this PC, e.g. 192.168.178.20):",
    addr_missing = "Please enter your address first (four numbers separated by dots).",
    mods_h = "本遊戲中已啟用的模組（%d 個，指紋 %s）",
  },
}
-- SPRACHEN-ENDE

-- Spielsprache (X4-Sprach-ID) ermitteln; Rueckfall Englisch (44).
local _lang
local function game_language()
    if _lang then return _lang end
    _lang = 44
    local ok, id = pcall(function()
        local f = require("ffi")
        return f.C.GetCurrentLanguage()
    end)
    if ok and tonumber(id) then _lang = tonumber(id) end
    return _lang
end

local function T(key, ...)
    local d = TR[game_language()] or TR[44]
    local txt = d[key] or TR[44][key] or key
    if select("#", ...) > 0 then
        local ok, r = pcall(string.format, txt, ...)
        if ok then return r end
    end
    return txt
end

local K = { menu = nil, cfg = nil, code = nil, nonce = nil, joinText = "", joinMsg = nil, joinOk = false }
local B32 = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
local show_koop

local function mods_list()
    local list = {}
    local ok, exts = pcall(GetExtensionList)
    if ok and type(exts) == "table" then
        for _, e in ipairs(exts) do
            if e.enabled then
                list[#list + 1] = { id = tostring(e.id or ""), name = tostring(e.name or e.id or ""), version = tostring(e.version or "") }
            end
        end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end

local function mods_fingerprint()
    local h = 7
    for _, m in ipairs(mods_list()) do
        local t = m.id .. ":" .. m.version .. ";"
        for i = 1, #t do h = (h * 31 + t:byte(i)) % 65536 end
    end
    return h
end

local function encode_code(bytes)
    local bits = {}
    for _, b in ipairs(bytes) do
        for i = 7, 0, -1 do bits[#bits + 1] = math.floor(b / 2 ^ i) % 2 end
    end
    while #bits % 5 ~= 0 do bits[#bits + 1] = 0 end
    local out = {}
    for i = 1, #bits, 5 do
        local v = 0
        for j = 0, 4 do v = v * 2 + bits[i + j] end
        out[#out + 1] = B32:sub(v + 1, v + 1)
    end
    local t = table.concat(out)
    return t:sub(1, 4) .. "-" .. t:sub(5, 8) .. "-" .. t:sub(9, 12)
end

local function decode_code(text)
    local t = (tostring(text or ""):upper():gsub("[^A-Z0-9]", ""))
    if #t ~= 12 then return nil end
    local bits = {}
    for i = 1, #t do
        local idx = B32:find(t:sub(i, i), 1, true)
        if not idx then return nil end
        local v = idx - 1
        for j = 4, 0, -1 do bits[#bits + 1] = math.floor(v / 2 ^ j) % 2 end
    end
    local bytes = {}
    for i = 0, 6 do
        local v = 0
        for j = 1, 8 do v = v * 2 + bits[i * 8 + j] end
        bytes[#bytes + 1] = v
    end
    return bytes
end

local function host_ip_bytes()
    local ip = K.addr
    if not ip or ip == "" then ip = env("X4MP_HOST_IP") end
    if not ip then return nil end
    local a, b, c, d = tostring(ip):match("^(%d+)%.(%d+)%.(%d+)%.(%d+)$")
    if not a then return nil end
    return { tonumber(a), tonumber(b), tonumber(c), tonumber(d) }
end

local function make_code()
    local ip = host_ip_bytes()
    if not ip then return nil end
    if not K.nonce then
        local t = 12345
        if type(getElapsedTime) == "function" then t = math.floor(getElapsedTime() * 1000) end
        if type(GetCurRealTime) == "function" then
            local ok, r = pcall(GetCurRealTime)
            if ok and type(r) == "number" then t = t + math.floor(r) end
        end
        math.randomseed(t)
        K.nonce = math.random(0, 255)
    end
    local fp = mods_fingerprint()
    return encode_code({ ip[1], ip[2], ip[3], ip[4], K.nonce, math.floor(fp / 256), fp % 256 })
end


local function delayed(fn)
    if type(Helper) == "table" and Helper.addDelayedOneTimeCallbackOnUpdate and getElapsedTime then
        Helper.addDelayedOneTimeCallbackOnUpdate(fn, true, getElapsedTime() + 0.1)
    else
        fn()
    end
end

local function on_host()
    -- Der Mod laedt zum Hosten den Spielstand, der beim Start vorgemerkt wurde (Starter: "Spielen").
    -- Wir speichern die laufende Welt unter genau diesem Namen und loesen danach das Hosten aus:
    -- der Mod laedt sie neu (Ladebildschirm) und hostet.
    if env("X4MP_SAVE") ~= "koop_start" then
        K.hostMsg = T("host_newgame")
        return show_koop()
    end
    if not host_ip_bytes() then
        K.hostMsg = T("addr_missing")
        return show_koop()
    end
    K.hostMsg = T("restart_msg")
    K.code = make_code() or false
    pcall(function() SaveGame("koop_start", "Koop-Start") end)
    local function go() trigger_host() end
    if type(Helper) == "table" and Helper.addDelayedOneTimeCallbackOnUpdate and getElapsedTime then
        Helper.addDelayedOneTimeCallbackOnUpdate(go, true, getElapsedTime() + 10)
    else
        go()
    end
    show_koop()
end

local function plain_ip(text)
    local a, b2, c, d = tostring(text or ""):match("^%s*(%d+)%.(%d+)%.(%d+)%.(%d+)%s*$")
    if not a then return nil end
    local t = { tonumber(a), tonumber(b2), tonumber(c), tonumber(d) }
    for _, v in ipairs(t) do if v > 255 then return nil end end
    return { t[1], t[2], t[3], t[4], 0, 0, 0 }
end

local function on_join()
    local bytes = plain_ip(K.joinText) or decode_code(K.joinText)
    if not bytes then
        K.joinMsg, K.joinOk = T("err_code"), false
        return show_koop()
    end
    local fp = bytes[6] * 256 + bytes[7]
    if fp ~= 0 and fp ~= mods_fingerprint() then
        K.joinMsg, K.joinOk = T("err_mods"), false
        return show_koop()
    end
    local addr = bytes[1] .. "." .. bytes[2] .. "." .. bytes[3] .. "." .. bytes[4]
    K.joinMsg, K.joinOk = T("connecting", addr), true
    delayed(function() trigger_join(addr) end)
    show_koop()
end

local function show_koop_inner()
    local menu, config = K.menu, K.cfg
    do
        local a = _G.__X4NATIVE_API
        if a and a.log then
            a.log(1, "X4MP menu: Koop geoeffnet; AUTO=" .. tostring(env("X4MP_AUTO")) .. " SAVE=" .. tostring(env("X4MP_SAVE")) .. " HOST_IP=" .. tostring(env("X4MP_HOST_IP")))
        end
    end
    if not menu or not config then return end
    Helper.clearDataForRefresh(menu, config.optionsLayer)
    menu.selectedOption = nil
    menu.currentOption = "x4mp_koop"

    local frame = menu.createOptionsFrame()
    local ftable = frame:addTable(5, { tabOrder = 1, x = menu.table.x, y = menu.table.y, width = menu.table.width, maxVisibleHeight = menu.table.height })
    ftable:setColWidth(1, menu.table.arrowColumnWidth, false)
    ftable:setColWidth(3, menu.table.infoColumnWidth / 2, false)
    ftable:setColWidth(4, menu.table.infoColumnWidth / 2 - Helper.scaleY(config.infoTextHeight) - Helper.borderSize, false)
    ftable:setColWidth(5, Helper.scaleY(config.infoTextHeight), false)
    ftable:setDefaultColSpan(3, 3)
    ftable:setDefaultCellProperties("button", { height = config.standardTextHeight })
    ftable:setDefaultComplexCellProperties("button", "text", { x = config.standardTextOffsetX, fontsize = config.standardFontSize })

    local row = ftable:addRow(true, { fixed = true })
    row[1]:setBackgroundColSpan(5)
    row[1]:createButton({ height = config.headerTextHeight }):setIcon(config.backarrow, { x = config.backarrowOffsetX })
    row[1].handlers.onClick = function() return menu.onCloseElement("back") end
    row[2]:setColSpan(4):createText(T("koop"), config.headerTextProperties)

    local function text_row(txt, props)
        local r = ftable:addRow(false, {})
        r[2]:setColSpan(4):createText(txt, props or config.standardTextProperties)
        r[2].properties.wordwrap = true
    end
    local function header_row(txt)
        local r = ftable:addRow(false, {})
        r[2]:setColSpan(4):createText(txt, config.subHeaderTextProperties)
    end
    local function button_row(txt, fn)
        local r = ftable:addRow(true, {})
        r[2]:setColSpan(4):createButton({}):setText(txt, { halign = "center" })
        r[2].handlers.onClick = fn
    end

    if K.code == nil and env("X4MP_AUTO") == "host" then
        K.code = make_code() or false
    end
    if menu.isStartmenu then
        header_row(T("join_h"))
        text_row(T("join_hint"))
        text_row(T("vpn_hint"))
        local er = ftable:addRow(true, {})
        er[2]:setColSpan(4):createEditBox({ height = config.standardTextHeight, description = T("code_desc") }):setText(K.joinText or "", { x = Helper.standardTextOffsetx })
        er[2].handlers.onTextChanged = function(_, text) K.joinText = text end
        er[2].handlers.onEditBoxDeactivated = function(_, text) K.joinText = text end
        button_row(T("join_btn"), on_join)
        if K.joinMsg then
            text_row(K.joinMsg, K.joinOk and config.standardTextProperties or config.warningTextProperties)
        end
    else
        header_row(T("host_h"))
        if env("X4MP_AUTO") == "host" then
            text_row(T("already", tostring(env("X4MP_SAVE") or "?")))
        elseif env("X4MP_SAVE") == "koop_start" then
            if not env("X4MP_HOST_IP") then
                text_row(T("addr_label"))
                local ar = ftable:addRow(true, {})
                ar[2]:setColSpan(4):createEditBox({ height = config.standardTextHeight, description = T("addr_label") }):setText(K.addr or "", { x = Helper.standardTextOffsetx })
                ar[2].handlers.onTextChanged = function(_, text) K.addr = text end
                ar[2].handlers.onEditBoxDeactivated = function(_, text) K.addr = text end
            end
            button_row(T("host_btn"), on_host)
        else
            text_row(T("host_newgame"))
        end
        if K.hostMsg then text_row(K.hostMsg, config.warningTextProperties) end
        text_row(T("vpn_hint"))
        if env("X4MP_AUTO") == "host" then
            text_row(T("server_on"), config.standardTextProperties)
        end
        if K.code then
            text_row(T("code_label") .. "  " .. K.code, config.headerTextProperties)
            text_row(T("code_note"))
        elseif K.code == false then
            text_row(T("no_addr"), config.warningTextProperties)
        end

    end

    local mods = mods_list()
    header_row(T("mods_h", #mods, string.format("%04X", mods_fingerprint())))
    for _, m in ipairs(mods) do
        text_row(m.name .. "  (" .. m.version .. ")")
    end

    ftable:setTopRow(1)
    frame:display()
end

show_koop = function()
    local ok, err = pcall(show_koop_inner)
    if not ok then
        local a = _G.__X4NATIVE_API
        if a and a.log then a.log(0, "X4MP menu: Koop-Anzeige fehlgeschlagen: " .. tostring(err)) end
        -- Oberflaeche nicht tot lassen: Hauptmenue neu aufbauen.
        pcall(function()
            if K.menu then
                K.menu.history = {}
                K.menu.displayOptions("main")
            end
        end)
    end
end

local function install()

    -- Refresh the API handle in case it was set after this file loaded.
    api = _G.__X4NATIVE_API
    if not api then return false end

    local menu = find_options_menu()
    if not menu then return false end

    local config = get_config_upvalue(menu.displayOptions)
    if not config or type(config) ~= "table" then
        if api.log then api.log(0, "X4MP menu: could not access OptionsMenu.config upvalue") end
        return false
    end

    local main_defs = config.optionDefinitions and config.optionDefinitions["main"]
    if type(main_defs) ~= "table" then
        if api.log then api.log(0, "X4MP menu: main optionDefinitions not found") end
        return false
    end

    for _, o in ipairs(main_defs) do
        if o and o.id == "x4mp_koop" and K.menu == menu then return true end
    end
    K.menu, K.cfg = menu, config

    -- Remove any previously injected rows (idempotent).
    for i = #main_defs, 1, -1 do
        local o = main_defs[i]
        if o and (o.id == "x4mp_host" or o.id == "x4mp_join" or o.id == "x4mp_koop") then
            table.remove(main_defs, i)
        end
    end

    -- Ein Eintrag "Koop" vor der Trennlinie ueber "Einstellungen".
    local pos = #main_defs + 1
    for i, o in ipairs(main_defs) do
        if o and o.id == "settings" then
            pos = i
            if i > 1 and main_defs[i - 1] and main_defs[i - 1].id == "line" then pos = i - 1 end
            break
        end
    end
    -- Nur im Titelbild (Beitreten). Gehostet wird automatisch beim Spielstart (Erweiterung x4koop).
    table.insert(main_defs, pos, { id = "x4mp_koop", name = function() return T("koop") end, submenu = "x4mp_koop",
        display = function() return menu.isStartmenu and true or false end })

    -- Wrap submenuHandler to intercept our custom submenu.
    local orig_handler = menu.submenuHandler
    if type(orig_handler) == "function" and not menu.__koop_wrapped then
        menu.__koop_wrapped = true
        menu.submenuHandler = function(optionParameter)
            if optionParameter == "x4mp_koop" then
                K.joinMsg = nil
                show_koop()
                return
            end
            return orig_handler(optionParameter)
        end
    end

    -- Jedes Oeffnen der Optionen prueft, ob der Eintrag noch da ist
    -- (nach "Zurueck zum Hauptmenue" wird die Oberflaeche neu aufgebaut).
    -- Laden eines Spielstands: an x4koop melden. Mit host=1 kopiert x4koop ihn
    -- nach koop_start und laesst x4mp ihn als Host laden (online). Sonst, oder
    -- ohne Antwort binnen 3 Sekunden, laedt X4 ganz normal.
    for _, fname in ipairs({ "loadGameCallback", "loadSaveCallback" }) do
        local orig = menu[fname]
        if type(orig) == "function" and not menu["__koop_" .. fname] then
            menu["__koop_" .. fname] = orig
            menu[fname] = function(a1, a2)
                -- loadGameCallback(filename, checked) / loadSaveCallback(_, filename)
                local filename = (fname == "loadGameCallback") and a1 or a2
                if K.loadBypass or type(filename) ~= "string" or not (api and api.raise_event) then
                    return orig(a1, a2)
                end
                local p = { orig = orig, a1 = a1, a2 = a2 }
                K.pendingLoad = p
                pcall(function() api.raise_event("x4koop_load", filename) end)
                if K.pendingLoad == p and type(Helper) == "table" and Helper.addDelayedOneTimeCallbackOnUpdate and getElapsedTime then
                    Helper.addDelayedOneTimeCallbackOnUpdate(function()
                        if K.pendingLoad == p then
                            K.pendingLoad = nil
                            if api and api.log then api.log(1, "X4MP menu: keine Antwort von x4koop - normal laden") end
                            K.loadBypass = true; pcall(orig, a1, a2); K.loadBypass = false
                        end
                    end, true, getElapsedTime() + 3)
                end
            end
        end
    end

    -- "Zurueck zum Hauptmenue" ruft QuitModule(). Nach NewMultiplayerGame baut X4
    -- darauf die Multiplayer-Welt neu auf (= neues Spiel statt Titelbild).
    -- Das Titelbild selbst ist NewGame("startmenu") - genau das aufrufen.
    if type(menu.callbackExit) == "function" and not menu.__koop_exit then
        menu.__koop_exit = true
        local orig_exit = menu.callbackExit
        menu.callbackExit = function(quit, ...)
            if quit then return orig_exit(quit, ...) end
            if api and api.log then api.log(1, "X4MP menu: Hauptmenue -> NewGame(startmenu)") end
            local ok = pcall(function() NewGame("startmenu") end)
            if not ok then return orig_exit(quit, ...) end
            menu.closeMenu("close")
        end
    end

    if type(menu.displayOptions) == "function" and not menu.__koop_disp then
        menu.__koop_disp = true
        local orig_disp = menu.displayOptions
        menu.displayOptions = function(...)
            pcall(install)
            return orig_disp(...)
        end
    end

    if api.log then api.log(1, "X4MP menu: main-menu buttons installed") end
    return true
end

-- Try immediately; retry on UI-init events if the menu isn't loaded yet.
do
    local a0 = _G.__X4NATIVE_API
    if a0 and a0.log then a0.log(1, "X4MP menu: Datei geladen") end
    install()
    local function retry(ev)
        local ok = install()
        local a1 = _G.__X4NATIVE_API
        if a1 and a1.log then a1.log(1, "X4MP menu: Ereignis " .. tostring(ev) .. " -> " .. tostring(ok)) end
    end
    pcall(function()
        RegisterEvent("x4koop_ack", function(_, mode)
            local p = K.pendingLoad
            K.pendingLoad = nil
            if api and api.log then api.log(1, "X4MP menu: x4koop -> " .. tostring(mode)) end
            if not p then return end
            if mode == "host" then
                if K.menu and K.menu.displayInit then pcall(K.menu.displayInit) end
            else
                K.loadBypass = true; pcall(p.orig, p.a1, p.a2); K.loadBypass = false
            end
        end)
    end)
    pcall(function()
        RegisterEvent("gfx_ok", function() retry("gfx_ok") end)
        RegisterEvent("show",   function() retry("show") end)
    end)
end

-- ---------------------------------------------------------------------------
-- THIN CLIENT: pause/unpause the local simulation on command from C++.
-- The host is authoritative; the client must NOT simulate. C++ raises
-- "x4mp.pause" / "x4mp.unpause" (via api->raise_lua_event) to freeze/thaw
-- the local universe so we only render host-streamed state.
-- ---------------------------------------------------------------------------
pcall(function()
    RegisterEvent("x4mp.pause", function()
        local a = _G.__X4NATIVE_API
        if type(Pause) == "function" then
            Pause()
            if a and a.log then a.log(1, "X4MP: client simulation PAUSED (Pause() called)") end
        else
            if a and a.log then a.log(1, "X4MP: Pause() NOT available in this environment") end
        end
    end)
    RegisterEvent("x4mp.unpause", function()
        local a = _G.__X4NATIVE_API
        if type(Unpause) == "function" then
            Unpause()
            if a and a.log then a.log(1, "X4MP: client simulation UNPAUSED") end
        end
    end)
    -- Debug: enumerate which Lua game-API functions are available for object
    -- enumeration (so we know what the host can use to stream the universe).
    -- The game exposes its API via global tables like C, Helper, MD, and also
    -- as globals. Probe all of them.
    RegisterEvent("x4mp.debug_api", function()
        local a = _G.__X4NATIVE_API
        local function dump(tblname)
            local t = _G[tblname]
            if type(t) ~= "table" then
                if a and a.log then a.log(1, "X4MP: table [" .. tblname .. "] is " .. type(t)) end
                return
            end
            local keys = {}
            for k, v in pairs(t) do
                if type(k) == "string" then table.insert(keys, k) end
            end
            table.sort(keys)
            if a and a.log then a.log(1, "X4MP: table [" .. tblname .. "] has " .. #keys .. " keys") end
            local interesting = {}
            for _, k in ipairs(keys) do
                if k:find("Object") or k:find("Sector") or k:find("Zone") or k:find("Ship")
                   or k:find("GetPlayer") or k:find("GetComponent") then
                    table.insert(interesting, k)
                end
            end
            if #interesting > 0 then
                if a and a.log then a.log(1, "X4MP: [" .. tblname .. "] object/sector keys: " .. table.concat(interesting, ", ")) end
            end
        end
        dump("C")
        dump("Helper")
        dump("MD")
    end)
end)