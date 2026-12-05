local SESSION_FILE = "data/sesion.json"
local STRIKES_FILE = "data/strikes.json"
local LOG_FILE = "data/actividad.log"
local HEARTBEAT_MS = 5000

local logHandle
local session = { limpio = false, latido = 0, jugadores = {} }
local strikes = {}
local commandCounter = {}

local function setting(name, default)
    local value = get(name)
    if value == nil or value == false then
        return default
    end
    if type(default) == "number" then
        return tonumber(value) or default
    end
    if type(default) == "boolean" then
        return value == true or value == "true"
    end
    return value
end

local function now()
    return getRealTime().timestamp
end

local function timestamp(seconds)
    local t = getRealTime(seconds)
    return string.format("%04d-%02d-%02d %02d:%02d:%02d", t.year + 1900, t.month + 1, t.monthday, t.hour, t.minute, t.second)
end

local function readFile(path)
    if not fileExists(path) then
        return nil
    end
    local file = fileOpen(path, true)
    if not file then
        return nil
    end
    local content = fileRead(file, fileGetSize(file))
    fileClose(file)
    return content
end

local function writeFile(path, content)
    if fileExists(path) then
        fileDelete(path)
    end
    local file = fileCreate(path)
    if file then
        fileWrite(file, content)
        fileClose(file)
    end
end

local function loadJSON(path)
    local content = readFile(path)
    if not content or content == "" then
        return nil
    end
    return fromJSON(content)
end

local function writeLog(fmt, ...)
    local line = string.format("[%s] " .. fmt, timestamp(), ...)
    outputServerLog("[ac-anticrash] " .. line)
    if logHandle then
        fileWrite(logHandle, line .. "\n")
        -- El servidor puede caerse en cualquier instante; sin flush la linea se pierde
        fileFlush(logHandle)
    end
end

local function describePlayer(player)
    return string.format("%s (serial=%s ip=%s)", getPlayerName(player), getPlayerSerial(player) or "?", getPlayerIP(player) or "?")
end

local function isAdmin(player)
    local account = getPlayerAccount(player)
    if not account or isGuestAccount(account) then
        return false
    end
    local group = aclGetGroup("Admin")
    return group and isObjectInACLGroup("user." .. getAccountName(account), group) or false
end

local function saveSession()
    session.latido = now()
    writeFile(SESSION_FILE, toJSON(session))
end

local function saveStrikes()
    writeFile(STRIKES_FILE, toJSON(strikes))
end

local function banSerial(serial, name, reason)
    local seconds = setting("dias_ban", 0) * 86400
    addBan(nil, nil, serial, nil, reason, seconds)
    writeLog("BAN serial=%s nombre=%s motivo=%s", serial, tostring(name), reason)
end

local function punish(player, action, reason)
    writeLog("%s -> %s: %s", action:upper(), describePlayer(player), reason)
    if action == "log" or isAdmin(player) then
        return
    end
    if action == "ban" then
        banSerial(getPlayerSerial(player), getPlayerName(player), "ac-anticrash: " .. reason)
        if isElement(player) then
            kickPlayer(player, "ac-anticrash", reason)
        end
    elseif action == "kick" then
        kickPlayer(player, "ac-anticrash", reason)
    end
end

local function analyzePreviousCrash()
    local previous = loadJSON(SESSION_FILE)
    if not previous or previous.limpio ~= false then
        return
    end

    local window = setting("ventana_sospecha", 120)
    local threshold = setting("strikes_para_ban", 2)
    local lastBeat = tonumber(previous.latido) or 0

    writeLog("=== El servidor NO se apago limpio. Ultimo latido: %s ===", lastBeat > 0 and timestamp(lastBeat) or "?")

    local suspects = {}
    for serial, info in pairs(previous.jugadores or {}) do
        writeLog("  conectado al caer: %s serial=%s ip=%s entro_hace=%ss admin=%s", tostring(info.nombre), serial, tostring(info.ip),
                 tostring(lastBeat - (tonumber(info.entrada) or 0)), tostring(info.admin))
        if not info.admin and lastBeat - (tonumber(info.entrada) or 0) <= window then
            suspects[#suspects + 1] = { serial = serial, info = info }
        end
    end

    local banSingle = setting("ban_sospechoso_unico", true) and #suspects == 1
    for _, suspect in ipairs(suspects) do
        local entry = strikes[suspect.serial] or { nombre = suspect.info.nombre, ip = suspect.info.ip, crashes = 0 }
        entry.crashes = entry.crashes + 1
        entry.ultimo = now()
        strikes[suspect.serial] = entry
        writeLog("  SOSPECHOSO: %s serial=%s crashes=%d", tostring(entry.nombre), suspect.serial, entry.crashes)

        if banSingle or entry.crashes >= threshold then
            banSerial(suspect.serial, entry.nombre, string.format("ac-anticrash: presente en %d crash(es) del servidor", entry.crashes))
        end
    end
    saveStrikes()
end

local function trackPlayer(player)
    session.jugadores[getPlayerSerial(player)] = {
        nombre = getPlayerName(player),
        ip = getPlayerIP(player),
        entrada = now(),
        admin = isAdmin(player),
    }
end

addEventHandler("onResourceStart", resourceRoot, function()
    logHandle = fileExists(LOG_FILE) and fileOpen(LOG_FILE) or fileCreate(LOG_FILE)
    if logHandle then
        fileSetPos(logHandle, fileGetSize(logHandle))
    end

    strikes = loadJSON(STRIKES_FILE) or {}
    analyzePreviousCrash()

    session = { limpio = false, latido = now(), jugadores = {} }
    for _, player in ipairs(getElementsByType("player")) do
        trackPlayer(player)
    end
    saveSession()
    setTimer(saveSession, HEARTBEAT_MS, 0)

    if setting("registrar_eventos_cliente", true) then
        addDebugHook("preEvent", function(sourceResource, eventName, eventSource, eventClient)
            if eventClient and isElement(eventClient) then
                writeLog("EVENTO %s por %s", eventName, describePlayer(eventClient))
            end
        end)
    end

    writeLog("ac-anticrash iniciado")
end)

addEventHandler("onResourceStop", resourceRoot, function()
    session.limpio = true
    saveSession()
    writeLog("ac-anticrash detenido limpiamente")
    if logHandle then
        fileClose(logHandle)
    end
end)

addEventHandler("onPlayerConnect", root, function(nick, ip, username, serial)
    writeLog("CONECTANDO %s serial=%s ip=%s", nick, tostring(serial), tostring(ip))
end)

addEventHandler("onPlayerJoin", root, function()
    trackPlayer(source)
    saveSession()
    writeLog("ENTRO %s", describePlayer(source))
end)

addEventHandler("onPlayerLogin", root, function()
    local entry = session.jugadores[getPlayerSerial(source)]
    if entry then
        entry.admin = isAdmin(source)
        saveSession()
    end
end)

addEventHandler("onPlayerQuit", root, function(reason)
    session.jugadores[getPlayerSerial(source)] = nil
    commandCounter[source] = nil
    saveSession()
    writeLog("SALIO %s motivo=%s", describePlayer(source), tostring(reason))
end)

addEventHandler("onPlayerTriggerInvalidEvent", root, function(eventName, isAdded, isRemote)
    punish(source, setting("accion_evento_invalido", "ban"),
           string.format("evento invalido '%s' (existe=%s remoto=%s)", tostring(eventName), tostring(isAdded), tostring(isRemote)))
end)

addEventHandler("onPlayerTriggerEventThreshold", root, function(eventName)
    punish(source, setting("accion_spam_eventos", "kick"), string.format("spam de eventos (ultimo: '%s')", tostring(eventName)))
end)

addEventHandler("onPlayerCommand", root, function(command)
    local tick = getTickCount()
    local counter = commandCounter[source]
    if not counter or tick - counter.inicio >= 1000 then
        counter = { inicio = tick, total = 0 }
        commandCounter[source] = counter
    end
    counter.total = counter.total + 1
    if counter.total > setting("max_comandos_segundo", 15) then
        cancelEvent()
        punish(source, setting("accion_spam_comandos", "kick"), "spam de comandos")
    end
end)

local function valueLength(value)
    local kind = type(value)
    if kind == "string" then
        return #value
    elseif kind == "table" then
        return #(toJSON(value) or "")
    end
    return 0
end

addEventHandler("onElementDataChange", root, function(key, oldValue, newValue)
    if not client then
        return
    end

    if #tostring(key) > 128 or valueLength(newValue) > setting("max_elementdata", 10000) then
        cancelEvent()
        punish(client, setting("accion_elementdata_grande", "kick"), string.format("element data demasiado grande (clave '%s')", tostring(key):sub(1, 64)))
        return
    end

    if source ~= client then
        local action = setting("accion_elementdata_ajeno", "log")
        if action ~= "log" then
            cancelEvent()
        end
        punish(client, action, string.format("cambio element data '%s' de otro elemento (%s)", tostring(key), getElementType(source)))
    end
end)
