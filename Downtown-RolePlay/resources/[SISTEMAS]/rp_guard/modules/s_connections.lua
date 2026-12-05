--[[
    Forense y bloqueo de conexiones.
    - Escribe cada conexión, rechazo, entrada y salida en conn_log_file al instante (fileFlush),
      para que tras una caída del servidor las últimas líneas indiquen quién estaba entrando.
    - Detecta cierres inesperados: un archivo marcador se actualiza cada 30 s y se borra al parar
      el resource. Si sigue ahí al arrancar, el proceso murió (crash o kill) y se guarda un
      informe con las últimas conexiones en logs/caida_<fecha>.log.
    - Rechaza en onPlayerConnect (antes de entrar al juego) IPs, rangos CIDR y seriales bloqueados,
      clientes compilados por su cuenta (tipo de build 1), versiones malformadas e IPs que
      reconectan en ráfaga.
    Si lo que tumba el servidor llega antes de onPlayerConnect, solo el firewall o el anti-DDoS
    del hosting pueden frenarlo; este registro sirve para obtener las IPs que bloquear allí.
]]

local BLOCKLIST_FILE = "data/bloqueos.json"
local MARKER_FILE = "data/en_marcha.txt"
local MEMORY_LINES = 60
local TAIL_BYTES = 16384

local connLog
local memory = {}
local blocklist = { ips = {}, ranges = {}, serials = {} }
local tempBlocks = {}
local connectTimes = {}
local notifyAt = {}
local joinedAt = {}
local markerTimer

local function now() return getRealTime().timestamp end

---------------------------------------------------------------------------------------------
-- Registro inmediato
---------------------------------------------------------------------------------------------

local function openConnLog()
    local path = Guard.cfg.conn_log_file
    if fileExists(path) then
        local f = fileOpen(path, true)
        local size = f and fileGetSize(f) or 0
        if f then fileClose(f) end
        if size > Guard.cfg.conn_log_max_kb * 1024 then
            if fileExists(path .. ".old") then fileDelete(path .. ".old") end
            fileRename(path, path .. ".old")
        end
    end
    local f = fileExists(path) and fileOpen(path) or fileCreate(path)
    if f then fileSetPos(f, fileGetSize(f)) end
    return f
end

local function connWrite(kind, text)
    local line = ("%s %-9s %s"):format(Guard.timestamp(), kind, text)
    memory[#memory + 1] = line
    if #memory > MEMORY_LINES then table.remove(memory, 1) end
    if connLog then
        fileWrite(connLog, line .. "\n")
        fileFlush(connLog)
    end
end

local function readTail(path, maxLines)
    if not fileExists(path) then return {} end
    local f = fileOpen(path, true)
    if not f then return {} end
    local size = fileGetSize(f)
    local start = math.max(0, size - TAIL_BYTES)
    fileSetPos(f, start)
    local data = fileRead(f, size - start) or ""
    fileClose(f)
    local lines = {}
    for line in data:gmatch("[^\n]+") do lines[#lines + 1] = line end
    if start > 0 then table.remove(lines, 1) end
    local first = math.max(1, #lines - maxLines + 1)
    local tail = {}
    for i = first, #lines do tail[#tail + 1] = lines[i] end
    return tail
end

---------------------------------------------------------------------------------------------
-- Detección de cierres inesperados
---------------------------------------------------------------------------------------------

local function writeMarker()
    local f = fileCreate(MARKER_FILE)
    if f then
        fileWrite(f, Guard.timestamp())
        fileClose(f)
    end
end

local function checkPreviousCrash()
    if not fileExists(MARKER_FILE) then return end
    local f = fileOpen(MARKER_FILE, true)
    local lastAlive = f and fileRead(f, 64) or "?"
    if f then fileClose(f) end

    local tail = readTail(Guard.cfg.conn_log_file, Guard.cfg.conn_crash_report_lines)
    local t = getRealTime()
    local reportPath = ("logs/caida_%04d%02d%02d_%02d%02d%02d.log"):format(
        t.year + 1900, t.month + 1, t.monthday, t.hour, t.minute, t.second)
    local report = fileCreate(reportPath)
    if report then
        fileWrite(report, ("Cierre inesperado detectado al arrancar. Último latido: %s (la caída ocurrió en los 30 s siguientes)\n"):format(lastAlive))
        fileWrite(report, "Últimas conexiones registradas:\n" .. table.concat(tail, "\n") .. "\n")
        fileClose(report)
    end
    outputServerLog(("[rp_guard] CIERRE INESPERADO detectado. Último latido %s. Informe: %s"):format(lastAlive, reportPath))
    for _, line in ipairs(tail) do outputServerLog("[rp_guard]   " .. line) end
    connWrite("CAIDA", "cierre inesperado; último latido " .. lastAlive .. " | informe " .. reportPath)
end

---------------------------------------------------------------------------------------------
-- Lista de bloqueo
---------------------------------------------------------------------------------------------

local ipToNumber = Guard.ipToNumber

local function parseRange(text)
    local ip, bits = tostring(text):match("^([%d%.]+)/(%d+)$")
    bits = tonumber(bits)
    local base = ip and ipToNumber(ip)
    if not base or bits < 8 or bits > 32 then return nil end
    local size = 2 ^ (32 - bits)
    return math.floor(base / size), size
end

local function saveBlocklist()
    local f = fileCreate(BLOCKLIST_FILE)
    if not f then return false end
    fileWrite(f, toJSON(blocklist, false))
    fileClose(f)
    return true
end

local function loadBlocklist()
    if not fileExists(BLOCKLIST_FILE) then return end
    local f = fileOpen(BLOCKLIST_FILE, true)
    if not f then return end
    local data = fileRead(f, fileGetSize(f))
    fileClose(f)
    local parsed = data and fromJSON(data)
    if type(parsed) == "table" then
        blocklist.ips = type(parsed.ips) == "table" and parsed.ips or {}
        blocklist.ranges = type(parsed.ranges) == "table" and parsed.ranges or {}
        blocklist.serials = type(parsed.serials) == "table" and parsed.serials or {}
    end
end

local function active(entry, t)
    return entry and (not entry.expires or entry.expires == 0 or entry.expires > t)
end

-- Devuelve la entrada de bloqueo aplicable o nil.
local function findBlock(ip, serial)
    local t = now()
    local temp = tempBlocks[ip]
    if temp and temp.expires > t then return temp end
    if serial and active(blocklist.serials[serial], t) then return blocklist.serials[serial] end
    if active(blocklist.ips[ip], t) then return blocklist.ips[ip] end
    local num = ipToNumber(ip)
    if num then
        for range, entry in pairs(blocklist.ranges) do
            local network, size = parseRange(range)
            if network and math.floor(num / size) == network and active(entry, t) then return entry end
        end
    end
    return nil
end

local function classify(value)
    value = tostring(value or "")
    if value:upper():match("^[A-F0-9]+$") and #value == 32 then return "serials", value:upper() end
    if parseRange(value) then return "ranges", value end
    if ipToNumber(value) then return "ips", value end
    return nil
end

function Guard.blockConnection(value, minutes, reason, by)
    local list, key = classify(value)
    if not list then return false end
    minutes = tonumber(minutes) or 0
    blocklist[list][key] = {
        reason = tostring(reason or "sin motivo"), by = tostring(by or "?"),
        at = Guard.timestamp(), expires = minutes > 0 and (now() + minutes * 60) or 0,
    }
    saveBlocklist()
    connWrite("BLOQUEO", ("%s %s (%s) por %s, %s"):format(list, key, reason or "sin motivo", by or "?",
        minutes > 0 and (minutes .. " min") or "permanente"))
    return true, list, key
end

function Guard.unblockConnection(value)
    local removed = tempBlocks[tostring(value)] ~= nil
    tempBlocks[tostring(value)] = nil
    local list, key = classify(value)
    if list and blocklist[list][key] then
        blocklist[list][key] = nil
        saveBlocklist()
        removed = true
    end
    if removed then connWrite("DESBLOQ", tostring(key or value)) end
    return removed
end

function Guard.listBlocks()
    local out, t = {}, now()
    for _, list in ipairs({ "serials", "ips", "ranges" }) do
        for key, e in pairs(blocklist[list]) do
            if active(e, t) then
                out[#out + 1] = ("%s %s - %s (%s, %s)"):format(list, key, e.reason, e.by,
                    e.expires == 0 and "permanente" or ("%d min restantes"):format(math.ceil((e.expires - t) / 60)))
            end
        end
    end
    for ip, e in pairs(tempBlocks) do
        if e.expires > t then
            out[#out + 1] = ("temporal %s - %s (%d min restantes)"):format(ip, e.reason, math.ceil((e.expires - t) / 60))
        end
    end
    return out
end

function Guard.recentConnections(n)
    local first = math.max(1, #memory - n + 1)
    local out = {}
    for i = first, #memory do out[#out + 1] = memory[i] end
    return out
end

---------------------------------------------------------------------------------------------
-- Conexiones
---------------------------------------------------------------------------------------------

local function notifyOnce(key, msg)
    local t = getTickCount()
    if notifyAt[key] and t - notifyAt[key] < 30000 then return end
    notifyAt[key] = t
    Guard.notifyAdmins(msg)
end

local function isFlooding(ip, cfg)
    local t = getTickCount()
    local kept = {}
    for _, at in ipairs(connectTimes[ip] or {}) do
        if t - at <= cfg.conn_flood_window_ms then kept[#kept + 1] = at end
    end
    kept[#kept + 1] = t
    connectTimes[ip] = kept
    return #kept > cfg.conn_flood_max, #kept
end

local function reject(nick, ip, serial, version, why, message)
    connWrite("RECHAZO", ("%s ip=%s serial=%s version=%s motivo=%s"):format(nick, ip, serial, version, why))
    notifyOnce(ip .. why, ("[rp_guard] conexión rechazada: %s (%s) motivo=%s"):format(nick, ip, why))
    cancelEvent(true, message)
end

addEventHandler("onPlayerConnect", root, function(nick, ip, username, serial, versionNumber, versionString)
    local cfg = Guard.cfg
    if not cfg.conn_enabled then return end
    nick, ip, serial, versionString = tostring(nick), tostring(ip), tostring(serial), tostring(versionString)
    local geoBlocked, country = Guard.geoCheck(ip, serial)
    connWrite("CONEXION", ("%s ip=%s pais=%s serial=%s version=%s"):format(nick, ip, country or "?", serial, versionString))

    local flooding, count = isFlooding(ip, cfg)
    if flooding then
        tempBlocks[ip] = { reason = ("ráfaga de %d conexiones"):format(count), expires = now() + cfg.conn_flood_block_minutes * 60 }
        return reject(nick, ip, serial, versionString, "rafaga_conexiones", "Demasiadas conexiones. Espera unos minutos.")
    end

    local block = findBlock(ip, serial)
    if block then
        return reject(nick, ip, serial, versionString, "bloqueado:" .. tostring(block.reason), "Conexión rechazada por el servidor.")
    end

    if geoBlocked then
        return reject(nick, ip, serial, versionString, "pais:" .. country, cfg.geo_message)
    end

    local buildType = versionString:match("^%d+%.%d+%.%d+%-(%d+)%.%d+%.%d+$")
    if not buildType then
        if cfg.conn_block_bad_version then
            return reject(nick, ip, serial, versionString, "version_malformada", "Cliente de MTA no válido. Descarga MTA desde mtasa.com")
        end
    elseif buildType == "1" and cfg.conn_block_custom_clients then
        return reject(nick, ip, serial, versionString, "cliente_compilado", "Cliente de MTA no oficial. Descarga MTA desde mtasa.com")
    end
end)

addEventHandler("onPlayerJoin", root, function()
    if not Guard.cfg.conn_enabled then return end
    joinedAt[source] = getTickCount()
    connWrite("ENTRA", ("%s ip=%s serial=%s"):format(getPlayerName(source), getPlayerIP(source), getPlayerSerial(source)))
end)

addEventHandler("onPlayerQuit", root, function(reason)
    local since = joinedAt[source]
    joinedAt[source] = nil
    if not Guard.cfg.conn_enabled then return end
    connWrite("SALE", ("%s ip=%s serial=%s motivo=%s tiempo=%ds"):format(getPlayerName(source), getPlayerIP(source),
        getPlayerSerial(source), tostring(reason), since and math.floor((getTickCount() - since) / 1000) or -1))
end)

---------------------------------------------------------------------------------------------
-- Ciclo de vida
---------------------------------------------------------------------------------------------

local function init()
    loadBlocklist()
    connLog = openConnLog()
    checkPreviousCrash()
    connWrite("INICIO", "rp_guard iniciado")
    writeMarker()
    if isTimer(markerTimer) then killTimer(markerTimer) end
    markerTimer = setTimer(function()
        writeMarker()
        local t = getTickCount()
        for ip, times in pairs(connectTimes) do
            if t - times[#times] > Guard.cfg.conn_flood_window_ms then connectTimes[ip] = nil end
        end
        local ts = now()
        for ip, e in pairs(tempBlocks) do
            if e.expires <= ts then tempBlocks[ip] = nil end
        end
    end, 30000, 0)
    for _, p in ipairs(getElementsByType("player")) do joinedAt[p] = getTickCount() end
end

addEventHandler("onResourceStop", resourceRoot, function()
    connWrite("PARADA", "rp_guard detenido correctamente")
    if connLog then
        fileClose(connLog)
        connLog = nil
    end
    if fileExists(MARKER_FILE) then fileDelete(MARKER_FILE) end
end)

Guard.registerModule({ name = "connections", enabledKey = "conn_enabled", init = init })
