--[[
    Conexiones (basado en rp_guard y ac-anticrash).
    - Rechaza en onPlayerConnect, antes de descargar recursos: ráfagas de conexiones por IP,
      clientes de MTA compilados por su cuenta y cadenas de versión no oficiales.
    - Registro de conexiones escrito al instante (fileFlush) en logs/conexiones.log.
    - Detección de caídas: data/en_marcha.txt se actualiza cada 30 s y se borra al parar el
      recurso. Si sigue ahí al arrancar, el servidor murió y se guarda logs/caida_<fecha>.log
      con las últimas conexiones.
]]

if returnClaireSetting("connectionGuard") then
    local LOG_FILE = "logs/conexiones.log"
    local LOG_MAX_BYTES = 5 * 1024 * 1024
    local MARKER_FILE = "data/en_marcha.txt"
    local CRASH_REPORT_LINES = 40
    local TAIL_BYTES = 16384
    local FLOOD_WINDOW_MS = 60000
    local FLOOD_BLOCK_SECONDS = 15 * 60

    local floodMax = tonumber(returnClaireSetting("connectionFloodMax")) or 6
    local connLog
    local connectTimes = {}
    local tempBlocks = {}
    local joinedAt = {}

    local function timestamp()
        local t = getRealTime()
        return string.format("%04d-%02d-%02d %02d:%02d:%02d", t.year + 1900, t.month + 1, t.monthday, t.hour, t.minute, t.second)
    end

    local function openLog()
        if fileExists(LOG_FILE) then
            local f = fileOpen(LOG_FILE, true)
            local size = f and fileGetSize(f) or 0
            if f then fileClose(f) end
            if size > LOG_MAX_BYTES then
                if fileExists(LOG_FILE .. ".old") then fileDelete(LOG_FILE .. ".old") end
                fileRename(LOG_FILE, LOG_FILE .. ".old")
            end
        end
        local f = fileExists(LOG_FILE) and fileOpen(LOG_FILE) or fileCreate(LOG_FILE)
        if f then fileSetPos(f, fileGetSize(f)) end
        return f
    end

    local function connWrite(kind, text)
        if not connLog then return end
        fileWrite(connLog, string.format("%s %-9s %s\n", timestamp(), kind, text))
        fileFlush(connLog)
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
        local tail = {}
        for i = math.max(1, #lines - maxLines + 1), #lines do tail[#tail + 1] = lines[i] end
        return tail
    end

    local function writeMarker()
        local f = fileCreate(MARKER_FILE)
        if f then
            fileWrite(f, timestamp())
            fileClose(f)
        end
    end

    local function checkPreviousCrash()
        if not fileExists(MARKER_FILE) then return end
        local f = fileOpen(MARKER_FILE, true)
        local lastAlive = f and fileRead(f, 64) or "?"
        if f then fileClose(f) end

        local tail = readTail(LOG_FILE, CRASH_REPORT_LINES)
        local t = getRealTime()
        local reportPath = string.format("logs/caida_%04d%02d%02d_%02d%02d%02d.log",
            t.year + 1900, t.month + 1, t.monthday, t.hour, t.minute, t.second)
        local report = fileCreate(reportPath)
        if report then
            fileWrite(report, "Cierre inesperado. Último latido: " .. lastAlive .. " (la caída fue en los 30 s siguientes)\n")
            fileWrite(report, "Últimas conexiones:\n" .. table.concat(tail, "\n") .. "\n")
            fileClose(report)
        end
        outputServerLog("[Claire] CIERRE INESPERADO. Último latido " .. lastAlive .. ". Informe: " .. reportPath)
        connWrite("CAIDA", "último latido " .. lastAlive .. " | informe " .. reportPath)
    end

    local function isFlooding(ip)
        local now = getTickCount()
        local kept = {}
        for _, at in ipairs(connectTimes[ip] or {}) do
            if now - at <= FLOOD_WINDOW_MS then kept[#kept + 1] = at end
        end
        kept[#kept + 1] = now
        connectTimes[ip] = kept
        return #kept > floodMax, #kept
    end

    local function reject(nick, ip, serial, version, why, message)
        connWrite("RECHAZO", string.format("%s ip=%s serial=%s version=%s motivo=%s", nick, ip, serial, version, why))
        cancelEvent(true, message)
    end

    addEventHandler("onPlayerConnect", root, function(nick, ip, username, serial, versionNumber, versionString)
        nick, ip, serial, versionString = tostring(nick), tostring(ip), tostring(serial), tostring(versionString)
        connWrite("CONEXION", string.format("%s ip=%s serial=%s version=%s", nick, ip, serial, versionString))

        if isSerialWhitelisted(serial) then return end

        local block = tempBlocks[ip]
        if block and block > getRealTime().timestamp then
            return reject(nick, ip, serial, versionString, "rafaga_bloqueada", "Demasiadas conexiones. Espera unos minutos.")
        end

        local flooding, count = isFlooding(ip)
        if flooding then
            tempBlocks[ip] = getRealTime().timestamp + FLOOD_BLOCK_SECONDS
            return reject(nick, ip, serial, versionString, "rafaga_conexiones:" .. count, "Demasiadas conexiones. Espera unos minutos.")
        end

        local buildType = versionString:match("^%d+%.%d+%.%d+%-(%d+)%.%d+%.%d+$")
        if not buildType then
            return reject(nick, ip, serial, versionString, "version_malformada", "Cliente de MTA no válido. Descarga MTA desde mtasa.com")
        elseif buildType == "1" then
            return reject(nick, ip, serial, versionString, "cliente_compilado", "Cliente de MTA no oficial. Descarga MTA desde mtasa.com")
        end
    end)

    addEventHandler("onPlayerJoin", root, function()
        joinedAt[source] = getTickCount()
        connWrite("ENTRA", string.format("%s ip=%s serial=%s", getPlayerName(source), tostring(getPlayerIP(source)), tostring(getPlayerSerial(source))))
    end)

    addEventHandler("onPlayerQuit", root, function(reason)
        local since = joinedAt[source]
        joinedAt[source] = nil
        connWrite("SALE", string.format("%s ip=%s serial=%s motivo=%s tiempo=%ds", getPlayerName(source), tostring(getPlayerIP(source)),
            tostring(getPlayerSerial(source)), tostring(reason), since and math.floor((getTickCount() - since) / 1000) or -1))
    end)

    connLog = openLog()
    checkPreviousCrash()
    connWrite("INICIO", "acspoof iniciado")
    writeMarker()
    for _, player in ipairs(getElementsByType("player")) do joinedAt[player] = getTickCount() end

    setTimer(function()
        writeMarker()
        local now = getTickCount()
        for ip, times in pairs(connectTimes) do
            if now - times[#times] > FLOOD_WINDOW_MS then connectTimes[ip] = nil end
        end
        local ts = getRealTime().timestamp
        for ip, untilTs in pairs(tempBlocks) do
            if untilTs <= ts then tempBlocks[ip] = nil end
        end
    end, 30000, 0)

    addEventHandler("onResourceStop", resourceRoot, function()
        connWrite("PARADA", "acspoof detenido correctamente")
        if connLog then
            fileClose(connLog)
            connLog = nil
        end
        if fileExists(MARKER_FILE) then fileDelete(MARKER_FILE) end
    end)
end
