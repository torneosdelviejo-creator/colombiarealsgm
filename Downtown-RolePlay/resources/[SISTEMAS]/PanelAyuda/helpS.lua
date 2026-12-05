--[[
  Cache de avatares Discord:
  - Memoria por userID (sesion)
  - Disco en avatar_cache/{userID}.png + .url (sobrevive restart del recurso)
  - Una sola fetchRemote por userID si la URL cambio; el resto espera en cola
  - Sin precarga masiva al spawn / restart (solo bajo demanda al abrir F1)
]]

local avatarMemCache = {}
local avatarFetching = {}
local avatarFetchQueue = {}
-- Clientes de crp_chat esperando PNG (se notifican en flushAvatarWaiters)
local chatAvatarWaiters = {}

local CACHE_DIR = "avatar_cache/"
local CACHE_IMG_FMT = CACHE_DIR .. "%d.png"
local CACHE_URL_FMT = CACHE_DIR .. "%d.url"

local function emptyVipInsignias()
    return { [1] = 0, [2] = 0, [3] = 0, [4] = 0 }
end

local function callColocarVip(exportName, ...)
    local ex = exports["colocar-vip"]
    if not ex or type(ex[exportName]) ~= "function" then
        return nil
    end
    local args = { ... }
    local ok, result = pcall(function()
        return ex[exportName](ex, unpack(args))
    end)
    if not ok then
        outputDebugString(
            "[PanelAyuda] colocar-vip:" .. tostring(exportName) .. " — " .. tostring(result),
            2
        )
        return nil
    end
    return result
end

local function md5AvatarUrl(url)
    return md5(tostring(url or ""))
end

local function readCacheFile(path)
    if not fileExists(path) then
        return nil
    end
    local f = fileOpen(path, true)
    if not f then
        return nil
    end
    local size = fileGetSize(f)
    if not size or size <= 0 then
        fileClose(f)
        return nil
    end
    local data = fileRead(f, size)
    fileClose(f)
    if data and #data > 0 then
        return data
    end
    return nil
end

local function writeCacheFile(path, data)
    if fileExists(path) then
        fileDelete(path)
    end
    local f = fileCreate(path)
    if not f then
        return false
    end
    fileWrite(f, data)
    fileClose(f)
    return true
end

local function getCachedAvatar(userID, avatarUrl)
    userID = tonumber(userID)
    if not userID or not avatarUrl or avatarUrl == "" then
        return nil
    end

    local mem = avatarMemCache[userID]
    if mem and mem.url == avatarUrl and mem.data and #mem.data > 0 then
        return mem.data
    end

    local urlPath = string.format(CACHE_URL_FMT, userID)
    local imgPath = string.format(CACHE_IMG_FMT, userID)
    if not fileExists(urlPath) or not fileExists(imgPath) then
        return nil
    end

    local cachedUrl = readCacheFile(urlPath)
    if cachedUrl ~= avatarUrl then
        return nil
    end

    local imgData = readCacheFile(imgPath)
    if imgData then
        avatarMemCache[userID] = { url = avatarUrl, data = imgData }
        return imgData
    end
    return nil
end

local function saveCachedAvatar(userID, avatarUrl, data)
    userID = tonumber(userID)
    if not userID or not avatarUrl or not data or #data == 0 then
        return
    end
    avatarMemCache[userID] = { url = avatarUrl, data = data }
    writeCacheFile(string.format(CACHE_URL_FMT, userID), avatarUrl)
    writeCacheFile(string.format(CACHE_IMG_FMT, userID), data)
end

local function removePlayerFromFetchQueues(playerRef)
    for userID, waiters in pairs(avatarFetchQueue) do
        for i = #waiters, 1, -1 do
            if waiters[i] == playerRef then
                table.remove(waiters, i)
            end
        end
        if #waiters == 0 then
            avatarFetchQueue[userID] = nil
        end
    end
end

local function pushAvatarWaiter(userID, playerRef)
    if not avatarFetchQueue[userID] then
        avatarFetchQueue[userID] = {}
    end
    for _, p in ipairs(avatarFetchQueue[userID]) do
        if p == playerRef then
            return
        end
    end
    table.insert(avatarFetchQueue[userID], playerRef)
end

local function flushAvatarWaiters(userID, avatarUrl, data)
    local waiters = avatarFetchQueue[userID] or {}
    avatarFetchQueue[userID] = nil
    avatarFetching[userID] = nil

    if data and #data > 0 then
        saveCachedAvatar(userID, avatarUrl, data)
    end

    local urlHash = md5AvatarUrl(avatarUrl)
    -- Latent: el PNG del avatar satura el packet normal y causa Network Trouble
    local bandwidth = 50000
    for _, playerRef in ipairs(waiters) do
        if isElement(playerRef) then
            triggerLatentClientEvent(
                playerRef,
                "help:recibirDatos",
                bandwidth,
                false,
                playerRef,
                {
                    avatarOnly = true,
                    avatarRaw = data or "",
                    avatarUserID = userID,
                    avatarUrlHash = urlHash,
                }
            )
        end
    end

    -- También notificar a clientes del chat custom (si pidieron este userID)
    local chatWaiters = chatAvatarWaiters[userID]
    chatAvatarWaiters[userID] = nil
    if chatWaiters and data and #data > 0 and avatarUrl and avatarUrl ~= "" then
        for _, playerRef in ipairs(chatWaiters) do
            if isElement(playerRef) then
                triggerLatentClientEvent(
                    playerRef,
                    "help:avatarChat",
                    40000,
                    false,
                    resourceRoot,
                    {
                        userID = userID,
                        urlHash = urlHash,
                        avatarRaw = data,
                    }
                )
            end
        end
    end
end

local function requestAvatarDownload(playerRef, userID, avatarUrl)
    userID = tonumber(userID)
    if not userID or not avatarUrl or avatarUrl == "" then
        return
    end

    pushAvatarWaiter(userID, playerRef)
    if avatarFetching[userID] then
        return
    end
    avatarFetching[userID] = true

    fetchRemote(avatarUrl, function(data, err)
        local ok = err == 0 and data and #data > 0
        flushAvatarWaiters(userID, avatarUrl, ok and data or nil)
    end)
end

local function obtenerInsigniasVip(charID)
    charID = tonumber(charID)
    if not charID then
        return emptyVipInsignias()
    end
    local data = callColocarVip("getCharacterVipInsignias", charID)
    if type(data) ~= "table" then
        return emptyVipInsignias()
    end
    return {
        [1] = tonumber(data[1]) or 0,
        [2] = tonumber(data[2]) or 0,
        [3] = tonumber(data[3]) or 0,
        [4] = tonumber(data[4]) or 0,
    }
end

local function esVipColocado(charID)
    charID = tonumber(charID)
    if not charID then
        return false
    end
    return callColocarVip("isCharacterVip", charID) == true
end

local function obtenerFaccionesPersonaje(charID)
    charID = tonumber(charID)
    if not charID then
        return {}
    end

    local rows = exports.sql:query_assoc(
        "SELECT cf.factionID, cf.factionLeader, g.groupName " ..
        "FROM character_to_factions cf " ..
        "LEFT JOIN factions f ON f.factionID = cf.factionID " ..
        "LEFT JOIN wcf1_group g ON f.groupID = g.groupID " ..
        "WHERE cf.characterID = " .. charID
    ) or {}

    local list = {}
    for _, r in ipairs(rows) do
        local nombre = r.groupName
        if not nombre or nombre == "" then
            local res = getResourceFromName("factions")
            if res and getResourceState(res) == "running" then
                nombre = exports.factions:getFactionName(r.factionID)
            end
        end
        table.insert(list, {
            factionID = tonumber(r.factionID),
            nombre = nombre or ("Faccion " .. tostring(r.factionID)),
            lider = tonumber(r.factionLeader) == 1,
        })
    end
    return list
end

local function obtenerOtrosPersonajes(userID, charIDActual)
    userID = tonumber(userID)
    charIDActual = tonumber(charIDActual)
    if not userID then
        return {}
    end

    local excluir = charIDActual or 0
    local rows = exports.sql:query_assoc(
        "SELECT characterID, characterName, horas, genero, edad, ck2, " ..
        "DATE_FORMAT(created, '%d/%m/%Y') AS fechaCreacion, " ..
        "DATE_FORMAT(lastLogin, '%d/%m/%Y %H:%i:%s') AS ultimaConexion " ..
        "FROM characters WHERE userID = " .. userID ..
        " AND characterID != " .. excluir ..
        " ORDER BY lastLogin DESC LIMIT 2"
    ) or {}

    local list = {}
    for _, r in ipairs(rows) do
        local cid = tonumber(r.characterID)
        table.insert(list, {
            characterID = cid,
            nombre = tostring(r.characterName or "?"):gsub("_", " "),
            horas = tonumber(r.horas) or 0,
            genero = tonumber(r.genero) or 0,
            edad = tonumber(r.edad) or 0,
            ck2 = tonumber(r.ck2) or 0,
            creacion = r.fechaCreacion or "Sin datos",
            conexion = r.ultimaConexion or "Sin datos",
            vipColocado = esVipColocado(cid),
        })
    end
    return list
end

local function enviarDatosHelp(playerRef, datos)
    local userID = datos.userID
    local avatarUrl = datos.dc_avatar
    local urlHash = avatarUrl and md5AvatarUrl(avatarUrl) or ""

    -- Solo metadatos livianos. El PNG viaja por help:pedirAvatar (latent).
    local payload = {
        nombre = datos.nombre,
        horas = datos.horas,
        creacion = datos.creacion,
        conexion = datos.conexion,
        uid = datos.uid,
        userID = userID,
        edad = datos.edad,
        genero = datos.genero,
        vipColocado = datos.vipColocado,
        vipInsignias = datos.vipInsignias,
        facciones = datos.facciones or {},
        otrosPersonajes = datos.otrosPersonajes or {},
        avatarRaw = "",
        avatarUserID = userID,
        avatarUrlHash = urlHash,
    }

    triggerClientEvent(playerRef, "help:recibirDatos", playerRef, payload)
end

local function enviarAvatarSiHaceFalta(playerRef)
    if not isElement(playerRef) then
        return
    end
    local charID = exports.players:getCharacterID(playerRef)
    if not charID then
        return
    end
    local sql = exports.sql:query_assoc_single(
        "SELECT c.userID, u.dc_avatar FROM characters c " ..
        "LEFT JOIN wcf1_user u ON c.userID = u.userID " ..
        "WHERE c.characterID = " .. tonumber(charID)
    )
    if not sql then
        return
    end
    local userID = tonumber(sql.userID)
    local avatarUrl = sql.dc_avatar
    if not userID or not avatarUrl or avatarUrl == "" then
        return
    end

    local urlHash = md5AvatarUrl(avatarUrl)
    local cached = getCachedAvatar(userID, avatarUrl)
    if cached and #cached > 0 then
        triggerLatentClientEvent(
            playerRef,
            "help:recibirDatos",
            50000,
            false,
            playerRef,
            {
                avatarOnly = true,
                avatarRaw = cached,
                avatarUserID = userID,
                avatarUrlHash = urlHash,
            }
        )
        return
    end
    requestAvatarDownload(playerRef, userID, avatarUrl)
end

function responderDatosHelp()
    local charID = exports.players:getCharacterID(client)
    local playerRef = client

    if charID then
        local sql = exports.sql:query_assoc_single(
            "SELECT c.horas, c.userID, c.edad, c.genero, DATE_FORMAT(c.created, '%d/%m/%Y') AS fechaCreacion, " ..
            "DATE_FORMAT(c.lastLogin, '%d/%m/%Y %H:%i:%s') AS ultimaConexion, u.dc_avatar " ..
            "FROM characters c LEFT JOIN wcf1_user u ON c.userID = u.userID " ..
            "WHERE c.characterID = " .. tonumber(charID)
        )
        if sql then
            enviarDatosHelp(playerRef, {
                nombre = getPlayerName(playerRef):gsub("_", " "),
                horas = tonumber(sql.horas) or 0,
                edad = tonumber(sql.edad) or 0,
                genero = tonumber(sql.genero) or 0,
                creacion = sql.fechaCreacion or "Sin datos",
                conexion = sql.ultimaConexion or "Sin datos",
                uid = charID,
                userID = tonumber(sql.userID),
                vipColocado = esVipColocado(charID),
                vipInsignias = obtenerInsigniasVip(charID),
                facciones = obtenerFaccionesPersonaje(charID),
                otrosPersonajes = obtenerOtrosPersonajes(sql.userID, charID),
                dc_avatar = sql.dc_avatar,
            })
        else
            enviarDatosHelp(playerRef, {
                nombre = getPlayerName(playerRef):gsub("_", " "),
                horas = 0,
                edad = 0,
                genero = 0,
                creacion = "Sin datos",
                conexion = "Sin datos",
                uid = charID,
                userID = nil,
                vipColocado = esVipColocado(charID),
                vipInsignias = obtenerInsigniasVip(charID),
                facciones = obtenerFaccionesPersonaje(charID),
                otrosPersonajes = {},
                dc_avatar = nil,
            })
        end
    else
        triggerClientEvent(playerRef, "help:recibirDatos", playerRef, {
            nombre = getPlayerName(playerRef):gsub("_", " "),
            horas = 0,
            creacion = "Sin datos",
            conexion = "Sin datos",
            uid = "Invitado",
            userID = nil,
            vipColocado = false,
            vipInsignias = emptyVipInsignias(),
            otrosPersonajes = {},
            avatarRaw = "",
        })
    end
end

local pendingCharSwitch = {}
local charSwitchStats = {}
local playerEspectros = {}

local function getCfgCambioPj()
    local base = PanelAyudaConfig and PanelAyudaConfig.cambioPersonaje or {}
    local ui = PanelAyudaConfig and PanelAyudaConfig.ui or {}
    return {
        gratis = tonumber(base.cambiosGratisPorSesion) or 2,
        cooldownMs = (tonumber(base.cooldownSegundos) or 180) * 1000,
        espectroMs = tonumber(base.espectroDuracionMs) or 60000,
        msgCooldown = ui.pjCambioCooldown or "Debes esperar %s antes de volver a cambiar de personaje.",
    }
end

local function formatearTiempoRestante(segundos)
    segundos = math.max(0, math.ceil(segundos))
    if segundos >= 60 then
        local min = math.floor(segundos / 60)
        local sec = segundos % 60
        if sec > 0 then
            return string.format("%d min %d seg", min, sec)
        end
        return string.format("%d min", min)
    end
    return string.format("%d seg", segundos)
end

local function obtenerStatsCambioPj(player)
    if not charSwitchStats[player] then
        charSwitchStats[player] = { count = 0, lastSwitchTick = 0 }
    end
    return charSwitchStats[player]
end

local function puedeCambiarPorCooldown(player)
    local cfg = getCfgCambioPj()
    local stats = obtenerStatsCambioPj(player)
    if stats.count < cfg.gratis then
        return true
    end
    local elapsed = getTickCount() - (stats.lastSwitchTick or 0)
    if elapsed >= cfg.cooldownMs then
        return true
    end
    local restanteSeg = (cfg.cooldownMs - elapsed) / 1000
    return false, string.format(cfg.msgCooldown, formatearTiempoRestante(restanteSeg))
end

local function registrarCambioPjCompletado(player)
    local stats = obtenerStatsCambioPj(player)
    stats.count = stats.count + 1
    stats.lastSwitchTick = getTickCount()
end

local function destruirEspectroJugador(player)
    local data = playerEspectros[player]
    if not data then
        return
    end
    if data.pedTimer and isTimer(data.pedTimer) then
        killTimer(data.pedTimer)
    end
    if data.textTimer and isTimer(data.textTimer) then
        killTimer(data.textTimer)
    end
    if data.ped and isElement(data.ped) then
        destroyElement(data.ped)
    end
    if data.text and isElement(data.text) then
        destroyElement(data.text)
    end
    playerEspectros[player] = nil
end

addEventHandler("onPlayerQuit", root, function()
    removePlayerFromFetchQueues(source)
    pendingCharSwitch[source] = nil
    charSwitchStats[source] = nil
    destruirEspectroJugador(source)
end)

local function esSecuestroBloqueando(player)
    return getElementData(player, "crp_tomarehen:isHostage") == true
        or getElementData(player, "crp_tomarehen:isKidnapper") == true
end

local function puedeCambiarPersonajeServidor(player)
    if not isElement(player) or not exports.players:isLoggedIn(player) then
        return false, "No tienes un personaje activo."
    end

    local tj = tonumber(getElementData(player, "tjail")) or 0
    local aj = tonumber(getElementData(player, "ajail")) or 0
    if tj > 0 or aj > 0 then
        return false, "No puedes cambiar de personaje mientras estas en jail."
    end

    if esSecuestroBloqueando(player) then
        return false, "No puedes cambiar de personaje durante un secuestro activo."
    end

    if getElementData(player, "muerto") == true
        or getElementData(player, "tazed") == true
        or getElementData(player, "accidente") == true then
        return false, "No puedes cambiar de personaje en esta situacion."
    end

    if getElementData(player, "asaltobarco_hackeo") == true then
        return false, "No puedes cambiar de personaje durante el hackeo."
    end

    local resTomar = getResourceFromName("crp_tomarehen")
    if resTomar and getResourceState(resTomar) == "running"
        and exports.crp_tomarehen and exports.crp_tomarehen.isPlayerInActiveKidnap then
        if exports.crp_tomarehen:isPlayerInActiveKidnap(player) then
            return false, "No puedes cambiar de personaje durante un secuestro activo."
        end
    end

    return true
end

local function crearEspectroCambioPj(player, nombreDestino)
    if not isElement(player) then
        return
    end

    destruirEspectroJugador(player)

    local cfg = getCfgCambioPj()
    local espectroMs = cfg.espectroMs
    local x, y, z = getElementPosition(player)
    local rot = getPedRotation(player)
    local interior = getElementInterior(player)
    local dimension = getElementDimension(player)
    local playerName = getPlayerName(player):gsub("_", " ")

    local espectro = { ped = nil, text = nil, pedTimer = nil, textTimer = nil }

    -- Mismo espectro blanco/sem transparente que sistema-antiER al desconectar
    local cjPed = createPed(0, x, y, z)
    if cjPed then
        espectro.ped = cjPed
        setElementRotation(cjPed, 0, 0, rot)
        setElementInterior(cjPed, interior)
        setElementDimension(cjPed, dimension)
        setElementAlpha(cjPed, 150)
        setElementCollisionsEnabled(cjPed, false)

        espectro.pedTimer = setTimer(function()
            if isElement(cjPed) then
                destroyElement(cjPed)
            end
            if playerEspectros[player] then
                playerEspectros[player].ped = nil
                playerEspectros[player].pedTimer = nil
            end
        end, espectroMs, 1)
    end

    local time = getRealTime(getRealTime().timestamp - (5 * 3600))
    local dateStr = string.format(
        "%04d-%02d-%02d %02d:%02d:%02d",
        time.year + 1900,
        time.month + 1,
        time.monthday,
        time.hour,
        time.minute,
        time.second
    )

    local floatingText = string.format(
        "%s ha cambiado de personaje.\nNuevo PJ: %s\nFecha y Hora: %s",
        playerName,
        tostring(nombreDestino or "?"),
        dateStr
    )

    local textElement = createElement("text")
    if textElement then
        espectro.text = textElement
        setElementPosition(textElement, x, y, z + 1.5)
        setElementInterior(textElement, interior)
        setElementDimension(textElement, dimension)
        setElementData(textElement, "text", floatingText)

        espectro.textTimer = setTimer(function()
            if isElement(textElement) then
                destroyElement(textElement)
            end
            if playerEspectros[player] then
                playerEspectros[player].text = nil
                playerEspectros[player].textTimer = nil
            end
        end, espectroMs, 1)
    end

    if espectro.ped or espectro.text then
        playerEspectros[player] = espectro
    end
end

local function enviarMensajeCambioPersonaje(player)
    local res = getResourceFromName("chat")
    if not res or getResourceState(res) ~= "running" then
        return
    end
    local nombre = getPlayerName(player):gsub("_", " ")
    exports.chat:sendLocalOOC(
        player,
        "[Conexión] " .. nombre .. " ha cambiado de personaje."
    )
end

addEvent("help:cambiarPersonaje", true)
addEventHandler("help:cambiarPersonaje", root, function(targetCharID)
    if source ~= client then
        return
    end

    targetCharID = tonumber(targetCharID)
    if not targetCharID then
        return
    end

    local actualCharID = tonumber(exports.players:getCharacterID(client))
    if not actualCharID or actualCharID == targetCharID then
        return
    end

    if pendingCharSwitch[client] then
        outputChatBox("Ya tienes un cambio de personaje en progreso.", client, 255, 200, 0)
        return
    end

    local ok, motivo = puedeCambiarPersonajeServidor(client)
    if not ok then
        outputChatBox(motivo or "No puedes cambiar de personaje ahora.", client, 255, 80, 80)
        return
    end

    local okCooldown, motivoCooldown = puedeCambiarPorCooldown(client)
    if not okCooldown then
        outputChatBox(motivoCooldown or "Debes esperar antes de volver a cambiar de personaje.", client, 255, 200, 0)
        return
    end

    local userID = tonumber(exports.players:getUserID(client))
    if not userID then
        outputChatBox("No se pudo validar tu cuenta.", client, 255, 80, 80)
        return
    end

    local row = exports.sql:query_assoc_single(
        "SELECT characterName, ck2 FROM characters WHERE characterID = " .. targetCharID .. " AND userID = " .. userID
    )
    if not row or not row.characterName then
        outputChatBox("Ese personaje no pertenece a tu cuenta.", client, 255, 80, 80)
        return
    end

    if tonumber(row.ck2) == 1 then
        outputChatBox("Este personaje posee CK2 y no se puede utilizar.", client, 255, 50, 50)
        return
    end

    local nombre = tostring(row.characterName):gsub("_", " ")
    pendingCharSwitch[client] = {
        charID = targetCharID,
        nombre = nombre,
    }
    triggerClientEvent(client, "help:iniciarCuentaRegresivaCambioPj", client, targetCharID, nombre)
end)

addEvent("help:finalizarCambioPersonaje", true)
addEventHandler("help:finalizarCambioPersonaje", root, function(targetCharID)
    if source ~= client then
        return
    end

    targetCharID = tonumber(targetCharID)
    local pending = pendingCharSwitch[client]
    if not pending or pending.charID ~= targetCharID then
        triggerClientEvent(client, "help:cancelarCambioPersonaje", client, "El cambio de personaje ya no es valido.")
        return
    end

    local ok, motivo = puedeCambiarPersonajeServidor(client)
    if not ok then
        pendingCharSwitch[client] = nil
        triggerClientEvent(client, "help:cancelarCambioPersonaje", client, motivo or "No puedes cambiar de personaje ahora.")
        return
    end

    pendingCharSwitch[client] = nil
    registrarCambioPjCompletado(client)
    enviarMensajeCambioPersonaje(client)
    crearEspectroCambioPj(client, pending.nombre)
    triggerClientEvent(client, "help:ejecutarCambioPersonaje", client, pending.charID, pending.nombre)
end)

addEvent("help:obtenerDatos", true)
addEventHandler("help:obtenerDatos", root, responderDatosHelp)

addEvent("help:pedirAvatar", true)
addEventHandler("help:pedirAvatar", root, function()
    enviarAvatarSiHaceFalta(client)
end)

-- Avatar para chat (solo cache; sin precarga masiva). Rate-limit por cliente.
local chatAvatarNextOk = {}
local CHAT_AVATAR_COOLDOWN_MS = 500

local function pushChatAvatarWaiter(userID, playerRef)
    if not chatAvatarWaiters[userID] then
        chatAvatarWaiters[userID] = {}
    end
    for _, p in ipairs(chatAvatarWaiters[userID]) do
        if p == playerRef then
            return
        end
    end
    table.insert(chatAvatarWaiters[userID], playerRef)
end

local function sendChatAvatarPayload(playerRef, userID, avatarUrl, data)
    if not isElement(playerRef) or not data or #data == 0 then
        return
    end
    triggerLatentClientEvent(
        playerRef,
        "help:avatarChat",
        40000,
        false,
        resourceRoot,
        {
            userID = userID,
            urlHash = md5AvatarUrl(avatarUrl),
            avatarRaw = data,
        }
    )
end

local function resolveAvatarUrlForUser(userID)
    userID = tonumber(userID)
    if not userID then
        return nil
    end
    local mem = avatarMemCache[userID]
    if mem and mem.url and mem.url ~= "" then
        return mem.url
    end
    local cachedUrl = readCacheFile(string.format(CACHE_URL_FMT, userID))
    if cachedUrl and cachedUrl ~= "" then
        return cachedUrl
    end
    -- Jugador online con ese userID → URL desde SQL (1 query)
    for _, p in ipairs(getElementsByType("player")) do
        if tonumber(getElementData(p, "data.userid")) == userID then
            local charID = exports.players and exports.players.getCharacterID and exports.players:getCharacterID(p)
            if charID then
                local sql = exports.sql:query_assoc_single(
                    "SELECT u.dc_avatar FROM characters c " ..
                    "LEFT JOIN wcf1_user u ON c.userID = u.userID " ..
                    "WHERE c.characterID = " .. tonumber(charID) .. " LIMIT 1"
                )
                if sql and sql.dc_avatar and sql.dc_avatar ~= "" then
                    return sql.dc_avatar
                end
            end
            break
        end
    end
    return nil
end

addEvent("help:pedirAvatarChat", true)
addEventHandler("help:pedirAvatarChat", root, function(userID)
    local playerRef = client
    if not isElement(playerRef) then
        return
    end
    userID = tonumber(userID)
    if not userID then
        return
    end

    local now = getTickCount()
    if (chatAvatarNextOk[playerRef] or 0) > now then
        return
    end
    chatAvatarNextOk[playerRef] = now + CHAT_AVATAR_COOLDOWN_MS

    local avatarUrl = resolveAvatarUrlForUser(userID)
    if not avatarUrl then
        return
    end

    local cached = getCachedAvatar(userID, avatarUrl)
    if cached and #cached > 0 then
        sendChatAvatarPayload(playerRef, userID, avatarUrl, cached)
        return
    end

    -- Sin cache: misma cola que F1; al terminar flush manda help:avatarChat
    pushChatAvatarWaiter(userID, playerRef)
    requestAvatarDownload(playerRef, userID, avatarUrl)
end)

addEventHandler("onPlayerQuit", root, function()
    chatAvatarNextOk[source] = nil
    for userID, waiters in pairs(chatAvatarWaiters) do
        for i = #waiters, 1, -1 do
            if waiters[i] == source then
                table.remove(waiters, i)
            end
        end
        if #waiters == 0 then
            chatAvatarWaiters[userID] = nil
        end
    end
end)

addEvent("PanelAyuda:camuflajeRequest", true)
addEventHandler("PanelAyuda:camuflajeRequest", root, function()
    local player = client
    if not isElement(player) then
        return
    end
    triggerEvent("AKSkin.helpPanelRequest", player)
end)

addEvent("PanelAyuda:camuflajeEquip", true)
addEventHandler("PanelAyuda:camuflajeEquip", root, function(weap, key)
    local player = client
    if not isElement(player) then
        return
    end
    triggerEvent("AKSkin.helpPanelEquip", player, weap, key)
end)

addEvent("PanelAyuda:camuflajeBuy", true)
addEventHandler("PanelAyuda:camuflajeBuy", root, function(weap, key)
    local player = client
    if not isElement(player) then
        return
    end
    triggerEvent("AKSkin.helpPanelBuy", player, weap, key)
end)
