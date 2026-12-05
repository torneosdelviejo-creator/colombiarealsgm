--[[
    Comandos (requieren el permiso ACL resource.rp_guard.admin; la consola siempre puede):
        /acstatus [jugador]   top de puntuaciones o detalle de un jugador
        /aclog [n]            últimas n detecciones (máx. 20)
        /acwatch              activa/desactiva los avisos en tu chat
        /acreset <jugador>    pone la puntuación a 0 y reinicia contadores e infracciones acumuladas
        /acselftest           pruebas unitarias internas (tests/s_selftest.lua)
        /acaim <jugador>      estadísticas de puntería (sesión y ventana actual)
        /acshot <jugador>     captura de pantalla del jugador (rp_guard/evidence/)
        /acflush              fuerza la escritura de logs pendientes
        /acbloquear <ip|ip/rango|serial|jugador> [minutos] [motivo]   0 minutos = permanente
        /acdesbloquear <ip|ip/rango|serial>
        /acbloqueos           bloqueos activos
        /acconexiones [n]     últimas n líneas del registro de conexiones (máx. 30)
        /acpais <jugador|ip>  país de un jugador o IP
        /acgeoexcepcion <serial|jugador>   admite/retira a un serial aunque su país esté filtrado
        /acgeoestado          modo, rangos cargados y excepciones
        /acgeorecargar        vuelve a leer data/geoip.csv tras actualizarlo
]]

local function reply(target, msg, r, g, b)
    if getElementType(target) == "console" then
        outputServerLog(msg)
    else
        outputChatBox(msg, target, r or 255, g or 200, b or 0)
    end
end

local function findPlayer(partial)
    if not partial then return nil end
    partial = partial:lower()
    local exact = getPlayerFromName(partial)
    if exact then return exact end
    for _, p in ipairs(getElementsByType("player")) do
        local name = getPlayerName(p):gsub("#%x%x%x%x%x%x", ""):lower()
        if name:find(partial, 1, true) then return p end
    end
    return nil
end

local function formatEntry(e)
    return ("%s %s %s/%s +%d=%d %s"):format(e.time:sub(12), e.name, e.module, e.code, e.weight, e.score, e.text)
end

local function command(name, handler)
    addCommandHandler(name, function(player, cmd, ...)
        if not Guard.isAdmin(player) then return end
        handler(player, ...)
    end)
end

command("acstatus", function(player, targetName)
    if targetName then
        local target = findPlayer(targetName)
        if not target then return reply(player, "[rp_guard] jugador no encontrado") end
        local s = Guard.getState(target)
        local id = Guard.playerIdentity(target)
        reply(player, ("[rp_guard] %s acc=%s serial=%s score=%d ping=%d"):format(
            id.name, id.account, id.serial, math.floor(Guard.getScore(target)), getPlayerPing(target)))
        for _, e in ipairs(s.recent) do reply(player, "  " .. formatEntry(e), 200, 200, 200) end
        return
    end

    local list = {}
    for _, p in ipairs(getElementsByType("player")) do
        local score = Guard.getScore(p)
        if score > 0 then list[#list + 1] = { p = p, score = score } end
    end
    table.sort(list, function(a, b) return a.score > b.score end)
    if #list == 0 then return reply(player, "[rp_guard] sin puntuaciones activas") end
    for i = 1, math.min(10, #list) do
        reply(player, ("[rp_guard] %d. %s score=%d"):format(i, getPlayerName(list[i].p), math.floor(list[i].score)))
    end
end)

command("aclog", function(player, n)
    n = math.min(20, math.max(1, tonumber(n) or 10))
    local recent = Guard.recent
    if #recent == 0 then return reply(player, "[rp_guard] sin detecciones") end
    for i = math.max(1, #recent - n + 1), #recent do
        reply(player, formatEntry(recent[i]), 200, 200, 200)
    end
end)

command("acwatch", function(player)
    if getElementType(player) == "console" then return end
    local s = Guard.getState(player)
    s.watchOff = not s.watchOff
    reply(player, "[rp_guard] avisos " .. (s.watchOff and "desactivados" or "activados"))
end)

command("acreset", function(player, targetName)
    local target = findPlayer(targetName)
    if not target then return reply(player, "[rp_guard] uso: /acreset <jugador>") end
    Guard.resetScore(target)
    local adminName = getElementType(player) == "console" and "consola" or getPlayerName(player)
    Guard.flag(target, "admin", "score_reset", 0, { by = adminName })
    reply(player, "[rp_guard] puntuación reiniciada para " .. getPlayerName(target))
end)

command("acaim", function(player, targetName)
    local target = findPlayer(targetName)
    if not target then return reply(player, "[rp_guard] uso: /acaim <jugador>") end
    local total, window, server = Guard.aimSummary(target)
    if not total then return reply(player, "[rp_guard] sin disparos registrados para " .. getPlayerName(target)) end
    reply(player, "[rp_guard] " .. getPlayerName(target) .. " | " .. server)
    reply(player, "  sesión: " .. total, 200, 200, 200)
    reply(player, "  ventana actual: " .. window, 200, 200, 200)
end)

command("acshot", function(player, targetName)
    local target = findPlayer(targetName)
    if not target then return reply(player, "[rp_guard] uso: /acshot <jugador>") end
    local requester = getElementType(player) == "player" and player or nil
    if Guard.takeEvidence(target, "manual", requester or "consola") then
        reply(player, "[rp_guard] captura solicitada a " .. getPlayerName(target))
    else
        reply(player, "[rp_guard] no se pudo solicitar la captura")
    end
end)

command("acflush", function(player)
    Guard.flushLogs()
    reply(player, "[rp_guard] logs escritos")
end)

local function adminName(player)
    return getElementType(player) == "console" and "consola" or getPlayerName(player)
end

command("acbloquear", function(player, value, minutes, ...)
    if not value then return reply(player, "[rp_guard] uso: /acbloquear <ip|ip/rango|serial|jugador> [minutos, 0=permanente] [motivo]") end
    local reason = table.concat({ ... }, " ")
    if reason == "" then reason = "manual" end

    -- Un jugador conectado se bloquea por serial (su IP puede ser compartida).
    local target = findPlayer(value)
    if target and not value:find("^[%d%./]+$") and #value ~= 32 then
        local serial, ip = getPlayerSerial(target), getPlayerIP(target)
        Guard.blockConnection(serial, minutes, reason, adminName(player))
        reply(player, ("[rp_guard] serial de %s bloqueado (IP %s; bloquéala aparte si hace falta)"):format(getPlayerName(target), ip))
        kickPlayer(target, "rp_guard", "Conexión bloqueada")
        return
    end

    local ok, list, key = Guard.blockConnection(value, minutes, reason, adminName(player))
    if not ok then return reply(player, "[rp_guard] valor no reconocido: usa una IP, un rango (1.2.3.0/24), un serial o un jugador conectado") end
    reply(player, ("[rp_guard] bloqueado %s %s"):format(list, key))
    for _, p in ipairs(getElementsByType("player")) do
        if (list == "serials" and getPlayerSerial(p) == key) or (list == "ips" and getPlayerIP(p) == key) then
            kickPlayer(p, "rp_guard", "Conexión bloqueada")
        end
    end
end)

command("acdesbloquear", function(player, value)
    if not value then return reply(player, "[rp_guard] uso: /acdesbloquear <ip|ip/rango|serial>") end
    reply(player, Guard.unblockConnection(value) and ("[rp_guard] desbloqueado " .. value) or "[rp_guard] no estaba bloqueado")
end)

command("acbloqueos", function(player)
    local list = Guard.listBlocks()
    if #list == 0 then return reply(player, "[rp_guard] sin bloqueos activos") end
    for _, line in ipairs(list) do reply(player, "  " .. line, 200, 200, 200) end
end)

command("acpais", function(player, value)
    if not value then return reply(player, "[rp_guard] uso: /acpais <jugador|ip>") end
    local target = findPlayer(value)
    local ip = target and getPlayerIP(target) or value
    local blocked, country = Guard.geoCheck(ip, target and getPlayerSerial(target) or "")
    reply(player, ("[rp_guard] %s ip=%s país=%s%s"):format(target and getPlayerName(target) or "", ip,
        country or "desconocido", blocked and " (filtrado)" or ""))
end)

command("acgeoexcepcion", function(player, value)
    if not value then return reply(player, "[rp_guard] uso: /acgeoexcepcion <serial|jugador>") end
    local target = #value ~= 32 and findPlayer(value)
    local serial = target and getPlayerSerial(target) or value
    local state = Guard.toggleGeoException(serial)
    if state == nil then return reply(player, "[rp_guard] serial no válido") end
    reply(player, ("[rp_guard] serial %s %s"):format(serial, state and "admitido aunque su país esté filtrado" or "sin excepción"))
end)

command("acgeoestado", function(player)
    local st = Guard.geoStatus()
    reply(player, ("[rp_guard] geo: modo=%s rangos=%d%s excepciones=%d"):format(st.mode, st.ranges,
        st.loading and " (cargando...)" or "", st.exceptions))
end)

command("acgeorecargar", function(player)
    if Guard.loadGeoDatabase() then
        reply(player, "[rp_guard] recargando base de datos geo; mira el log del servidor")
    else
        reply(player, "[rp_guard] no se encontró " .. Guard.cfg.geo_db_file)
    end
end)

command("acconexiones", function(player, n)
    n = math.min(30, math.max(1, tonumber(n) or 15))
    local lines = Guard.recentConnections(n)
    if #lines == 0 then return reply(player, "[rp_guard] sin conexiones registradas") end
    for _, line in ipairs(lines) do reply(player, line, 200, 200, 200) end
end)
