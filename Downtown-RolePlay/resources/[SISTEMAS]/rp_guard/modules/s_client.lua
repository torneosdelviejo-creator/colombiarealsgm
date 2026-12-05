--[[
    Telemetría de cliente (binds, heartbeat e integridad de Lua). Servidor.

    El cliente puede manipularse, así que estas señales pesan poco por sí solas. Su valor está en:
    - Avisar al staff de teclas típicas de menús de cheats (client_menu_key) y añadirlas como
      contexto a cualquier otra detección cercana en el tiempo.
    - Detectar que el código inyectado neutraliza el anticheat: debug hooks ajenos, handlers
      bloqueados, hook de integridad muerto o heartbeats que dejan de llegar.
    - Detectar llamadas a funciones sensibles desde código que no pertenece a ningún archivo
      del resource (loadstring / ejecutores).
]]

local CLIENT_EVENTS = { hb = "rpg:hb", ev = "rpg:ev", cfg = "rpg:cfg", manifest = "rpg:mf" }
addEvent(CLIENT_EVENTS.hb, true)
addEvent(CLIENT_EVENTS.ev, true)

local hbRule = GuardValidator.compile({
    rate = 0.5, burst = 3, source = "any",
    args = { { type = "string", maxLen = 64 }, { type = "number", int = true, min = 0 }, { type = "table", maxItems = 16 } },
})
local evRule = GuardValidator.compile({
    rate = 1, burst = 5, source = "any",
    args = { { type = "string", maxLen = 64 }, { type = "string", maxLen = 32 }, { type = "table", maxItems = 16 } },
})
local buckets = {}

local EVENT_CODES = {
    menu_key = "client_menu_key",
    debughook = "client_debughook",
    string_code = "client_string_code",
    unknown_origin = "client_unknown_origin",
    loadstring = "client_loadstring",
    handler_blocked = "client_handler_blocked",
    hook_dead = "client_hook_dead",
}

---------------------------------------------------------------------------------------------
-- Manifiesto de scripts de cliente por resource (nombre de archivo sin ruta)
---------------------------------------------------------------------------------------------

local manifest = {}
local manifestAvailable = true
local manifestTimer

local function readClientScripts(res)
    local name = getResourceName(res)
    local meta = xmlLoadFile(":" .. name .. "/meta.xml", true)
    if not meta then return nil end
    local files = {}
    local count = 0
    for _, node in ipairs(xmlNodeGetChildren(meta)) do
        if xmlNodeGetName(node) == "script" then
            local scriptType = xmlNodeGetAttribute(node, "type") or "server"
            local src = xmlNodeGetAttribute(node, "src")
            if src and (scriptType == "client" or scriptType == "shared") then
                files[src:match("([^/\\]+)$")] = true
                count = count + 1
            end
        end
    end
    xmlUnloadFile(meta)
    return count > 0 and files or false
end

local function rebuildManifest()
    if not manifestAvailable or not Guard.cfg.client_check_unknown_origin then return end
    local result = {}
    for _, res in ipairs(getResources()) do
        if getResourceState(res) == "running" then
            local files = readClientScripts(res)
            if files == nil then
                manifestAvailable = false
                outputDebugString("[rp_guard] no se pudo leer meta.xml de otros resources (ACL general.ModifyOtherObjects); se desactiva client_unknown_origin", 2)
                return
            end
            if files then result[getResourceName(res)] = files end
        end
    end
    manifest = result
    for player, s in pairs(Guard.players) do
        if s.cl and s.cl.configured then
            triggerLatentClientEvent(player, CLIENT_EVENTS.manifest, resourceRoot, manifest)
        end
    end
end

local function scheduleManifest()
    if isTimer(manifestTimer) then killTimer(manifestTimer) end
    manifestTimer = setTimer(rebuildManifest, 3000, 1)
end

addEventHandler("onResourceStart", root, scheduleManifest)
addEventHandler("onResourceStop", root, function(res)
    if res ~= resource then scheduleManifest() end
end)

---------------------------------------------------------------------------------------------
-- Arranque del cliente y configuración
---------------------------------------------------------------------------------------------

local function clientState(s)
    s.cl = s.cl or { seq = -1 }
    return s.cl
end

local function sendConfig(player)
    local s = Guard.getState(player)
    local cl = clientState(s)
    local now = getTickCount()
    cl.started = now
    cl.lastHb = now
    cl.seq = -1
    cl.token = md5(getPlayerSerial(player) .. now .. math.random(1, 2 ^ 30))
    cl.configured = true

    local menuKeys = {}
    for _, k in ipairs(GuardTables.menu_keys) do menuKeys[k] = true end
    local function set(list)
        local t = {}
        for _, v in ipairs(list) do t[v] = true end
        return t
    end

    triggerClientEvent(player, CLIENT_EVENTS.cfg, resourceRoot, {
        token = cl.token,
        heartbeat = Guard.cfg.client_heartbeat_ms,
        menuKeys = menuKeys,
        watched = GuardTables.client_watched_functions,
        loadstringWhitelist = set(GuardTables.client_loadstring_whitelist),
        debughookWhitelist = set(GuardTables.client_debughook_whitelist),
        checkOrigin = Guard.cfg.client_check_unknown_origin and manifestAvailable,
    })
    if Guard.cfg.client_check_unknown_origin and manifestAvailable then
        triggerLatentClientEvent(player, CLIENT_EVENTS.manifest, resourceRoot, manifest)
    end
end

addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if startedResource == resource and Guard.cfg.client_enabled then sendConfig(source) end
end)

---------------------------------------------------------------------------------------------
-- Recepción
---------------------------------------------------------------------------------------------

local function checkToken(player, token)
    local s = Guard.players[player]
    local cl = s and s.cl
    if not cl or not cl.configured or token ~= cl.token then
        Guard.flag(player, "client", "client_heartbeat_invalid", nil, { reason = "token" })
        return nil
    end
    return s, cl
end

local function handleClientEvent(player, s, kind, data)
    local code = EVENT_CODES[kind]
    if not code then return end
    local details = {}
    for k, v in pairs(data) do
        if type(k) == "string" and (type(v) == "string" or type(v) == "number" or type(v) == "boolean") then
            details[k] = type(v) == "string" and v:sub(1, 96) or v
        end
    end

    if kind == "menu_key" then
        local now = getTickCount()
        s.menuKey = { key = tostring(details.key), t = now }
        Guard.flag(player, "client", code, nil, details)
        if not s.keyNotifyAt or now - s.keyNotifyAt >= Guard.cfg.client_key_notify_cooldown_ms then
            s.keyNotifyAt = now
            local id = Guard.playerIdentity(player)
            Guard.notifyAdmins(("[rp_guard] %s (%s) pulsó '%s' (tecla típica de menú de cheats)"):format(
                id.name, id.account, s.menuKey.key))
        end
        return
    end
    Guard.flag(player, "client", code, nil, details)
end

addEventHandler(CLIENT_EVENTS.hb, resourceRoot, function(token, seq, report)
    if not client or not Guard.cfg.client_enabled then return end
    local ok, reason = GuardValidator.validate(CLIENT_EVENTS.hb, hbRule, buckets, client, source, token, seq, report)
    if not ok then
        Guard.flag(client, "client", "client_heartbeat_invalid", nil, { reason = reason })
        return
    end
    local s, cl = checkToken(client, token)
    if not s then return end

    if seq <= cl.seq then
        Guard.flag(client, "client", "client_heartbeat_replay", nil, { seq = seq, last = cl.seq })
        return
    end
    cl.seq = seq
    cl.lastHb = getTickCount()
    cl.missReported = nil

    if report.handler == false then
        handleClientEvent(client, s, "handler_blocked", { handler = "onClientKey" })
    end
    if report.hook == false then
        handleClientEvent(client, s, "hook_dead", {})
    end
end)

addEventHandler(CLIENT_EVENTS.ev, resourceRoot, function(token, kind, data)
    if not client or not Guard.cfg.client_enabled then return end
    local ok, reason = GuardValidator.validate(CLIENT_EVENTS.ev, evRule, buckets, client, source, token, kind, data)
    if not ok then
        if reason ~= "rate_limit" then
            Guard.flag(client, "client", "client_heartbeat_invalid", nil, { reason = reason, kind = tostring(kind) })
        end
        return
    end
    local s = checkToken(client, token)
    if s then handleClientEvent(client, s, kind, data) end
end)

addEventHandler("onPlayerQuit", root, function() buckets[source] = nil end)

---------------------------------------------------------------------------------------------
-- Muestreo: cliente que no arranca o deja de enviar heartbeats
---------------------------------------------------------------------------------------------

local function sample(player, s, now)
    local cfg = Guard.cfg
    local cl = clientState(s)
    cl.firstSample = cl.firstSample or now

    if not cl.configured then
        if not cl.missingReported and now - cl.firstSample >= cfg.client_start_timeout_ms then
            cl.missingReported = true
            Guard.flag(player, "client", "client_resource_missing", nil, { waited_s = (now - cl.firstSample) / 1000 })
        end
        return
    end

    local limit = cfg.client_heartbeat_ms * cfg.client_heartbeat_misses
    if now - cl.lastHb > limit and not Guard.inGrace(s, "heartbeat", now)
        and (not cl.missReported or now - cl.missReported > 300000) then
        cl.missReported = now
        Guard.flag(player, "client", "client_heartbeat_missing", nil, {
            silent_s = (now - cl.lastHb) / 1000, ping = getPlayerPing(player),
        })
    end
end

local function init()
    rebuildManifest()
    -- Clientes que ya tenían el resource iniciado (reinicio de rp_guard): el cliente se reinicia
    -- con el resource y volverá a disparar onPlayerResourceStart.
end

Guard.registerModule({ name = "client", enabledKey = "client_enabled", init = init, sample = sample })
