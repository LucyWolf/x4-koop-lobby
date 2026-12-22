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
local __ENV = { AUTO = "", SAVE = "", HOST_IP = "", SERVER_IP = "" } -- ENVLINE (vom Startskript ersetzt)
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
    local ip = env("X4MP_HOST_IP")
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
    if not env("X4MP_SAVE") then
        -- Ohne vorgegebenen Spielstand startet der Mod ein NEUES Spiel. Das nicht ausloesen.
        K.hostMsg = "Aus dem Menue hostet der Mod nur ein NEUES Spiel. Zum Hosten deines Spielstands: X4 beenden und ~/x4-koop-starten benutzen."
        return show_koop()
    end
    K.hostMsg = nil
    K.code = make_code() or false
    delayed(function() trigger_host() end)
    show_koop()
end

local function on_join()
    local bytes = decode_code(K.joinText)
    if not bytes then
        K.joinMsg, K.joinOk = "Ungueltiger Code. Format: XXXX-XXXX-XXXX", false
        return show_koop()
    end
    local fp = bytes[6] * 256 + bytes[7]
    if fp ~= mods_fingerprint() then
        K.joinMsg, K.joinOk = "Die Mods sind nicht gleich. Vergleiche die Mod-Liste des Hosts mit deiner (unten) und lade dieselben Erweiterungen.", false
        return show_koop()
    end
    local addr = bytes[1] .. "." .. bytes[2] .. "." .. bytes[3] .. "." .. bytes[4]
    K.joinMsg, K.joinOk = "Verbinde mit " .. addr .. " ...", true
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
    row[2]:setColSpan(4):createText("Koop", config.headerTextProperties)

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
    header_row("Hosten")
    if env("X4MP_AUTO") == "host" then
        text_row("Dieses Spiel hostet bereits (Spielstand " .. tostring(env("X4MP_SAVE") or "?") .. ").")
    else
        button_row("Koop-Spiel hosten", on_host)
    end
    if K.hostMsg then text_row(K.hostMsg, config.warningTextProperties) end
    text_row("Hinweis: Mitspieler ausserhalb deines Netzes brauchen ein VPN (Tailscale). Der Code enthaelt die VPN-Adresse dieses Rechners.")
    if env("X4MP_AUTO") == "host" then
        text_row("Server: gestartet (Port 7778) - wartet auf Mitspieler", config.standardTextProperties)
    end
    if K.code then
        text_row("Dein Code:  " .. K.code, config.headerTextProperties)
        text_row("Der Code gilt, bis du X4 neu startest. Gib ihn deinem Mitspieler.")
    elseif K.code == false then
        text_row("Keine Adresse gefunden (X4MP_HOST_IP fehlt). Starte X4 ueber das Koop-Startskript.", config.warningTextProperties)
    end

    header_row("Beitreten")
    local er = ftable:addRow(true, {})
    er[2]:setColSpan(4):createEditBox({ height = config.standardTextHeight, description = "Lobby-Code" }):setText(K.joinText or "", { x = Helper.standardTextOffsetx })
    er[2].handlers.onTextChanged = function(_, text) K.joinText = text end
    er[2].handlers.onEditBoxDeactivated = function(_, text) K.joinText = text end
    button_row("Beitreten", on_join)
    if K.joinMsg then
        text_row(K.joinMsg, K.joinOk and config.standardTextProperties or config.warningTextProperties)
    end

    local mods = mods_list()
    header_row("Aktive Mods dieses Spiels (" .. #mods .. ", Fingerabdruck " .. string.format("%04X", mods_fingerprint()) .. ")")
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

local installed = false

local function install()
    if installed then return true end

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
    table.insert(main_defs, pos, { id = "x4mp_koop", name = "Koop", submenu = "x4mp_koop" })

    -- Wrap submenuHandler to intercept our custom submenu.
    local orig_handler = menu.submenuHandler
    if type(orig_handler) == "function" then
        menu.submenuHandler = function(optionParameter)
            if optionParameter == "x4mp_koop" then
                K.joinMsg = nil
                show_koop()
                return
            end
            return orig_handler(optionParameter)
        end
    end

    installed = true
    if api.log then api.log(1, "X4MP menu: main-menu buttons installed") end
    return true
end

-- Try immediately; retry on UI-init events if the menu isn't loaded yet.
if not install() then
    local function retry()
        if install() then
            -- installed; nothing else to do
        end
    end
    pcall(function()
        RegisterEvent("gfx_ok", retry)
        RegisterEvent("show",    retry)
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