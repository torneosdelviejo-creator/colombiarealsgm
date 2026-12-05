--[[
    Colombia Reals — scoreboard
    Misma informacion y exports que el tab anterior.
]]

local dummyScoreboard
local temporizadorInfoOnline
local avataresCache = {}
local horasJugador = {}
local monitoreoHoras = {}
local temporizadorHorasGlobal
local ultimoInfoOnline = {}
local estadoActosGlobal = false
local estadoAkGlobal = false
local avatarEnviadoTick = {}
local avatarFetchPendiente = {}
local clienteTabListo = {}
local AVATAR_REENVIAR_MS = 45000

local listaBlancaMecanicos = {
    ["tony_escobar_|vip|"] = true,
    ["[dev]_mark_zuckerberg"] = true,
}

local function notificar(jugador, tipo, titulo, mensaje)
    local recurso = getResourceFromName("crp_notify")
    if recurso and getResourceState(recurso) == "running" then
        if tipo == "success" then
            exports["crp_notify"]:AddSuccess(jugador, titulo, mensaje)
        elseif tipo == "warning" then
            exports["crp_notify"]:AddWarning(jugador, titulo, mensaje)
        else
            exports["crp_notify"]:AddInfo(jugador, titulo, mensaje)
        end
        return
    end
    outputChatBox("[" .. tostring(titulo) .. "] " .. tostring(mensaje), jugador, 255, 255, 255)
end

local function cajaInfo(jugador, tipo, titulo, mensaje)
    local recurso = getResourceFromName("Infobox-ByToto")
    if recurso and getResourceState(recurso) == "running" then
        if tipo == "success" then
            exports["Infobox-ByToto"]:AddSuccess(jugador, titulo, mensaje)
        else
            exports["Infobox-ByToto"]:AddInfo(jugador, titulo, mensaje)
        end
        return
    end
    notificar(jugador, tipo, titulo, mensaje)
end

local function enFaccion(jugador, idFaccion)
    local id = getElementData(jugador, "faction:id")
    if id == idFaccion or id == tostring(idFaccion) then
        return true
    end
    local res = getResourceFromName("factions")
    if not res or getResourceState(res) ~= "running" then
        return false
    end
    local ok, result = pcall(function()
        return exports.factions:isPlayerInFaction(jugador, idFaccion)
    end)
    return ok and result and true or false
end

function canUseF5MecanicoWhitelist(jugador)
    if not isElement(jugador) or getElementType(jugador) ~= "player" then
        return false
    end
    local nombre = (getPlayerName(jugador) or ""):gsub(" ", "_")
    return listaBlancaMecanicos[string.lower(nombre)] == true
end

function getPoliciasEnDuty()
    local cantidad = 0
    for _, jugador in ipairs(getElementsByType("player")) do
        if getElementData(jugador, "duty") == true and enFaccion(jugador, 1) then
            cantidad = cantidad + 1
        end
    end
    return cantidad
end

function getMedicEnDuty()
    local cantidad = 0
    for _, jugador in ipairs(getElementsByType("player")) do
        if getElementData(jugador, "dutyS") == true and enFaccion(jugador, 2) then
            cantidad = cantidad + 1
        end
    end
    return cantidad
end

function getMechanicsEnServicio()
    local cantidad = 0
    for _, jugador in ipairs(getElementsByType("player")) do
        if getElementData(jugador, "dutym") and enFaccion(jugador, 3) then
            cantidad = cantidad + 1
        end
    end
    return cantidad
end

function getTransitoEnDuty()
    local cantidad = 0
    for _, jugador in ipairs(getElementsByType("player")) do
        if getElementData(jugador, "dutyTr") == true and enFaccion(jugador, 21) then
            cantidad = cantidad + 1
        end
    end
    return cantidad
end

function getEjer()
    local cantidad = 0
    for _, jugador in ipairs(getElementsByType("player")) do
        if getElementData(jugador, "duty") == true and enFaccion(jugador, 13) then
            cantidad = cantidad + 1
        end
    end
    return cantidad
end

local function contarServiciosOnline()
    local pd, med, mec, tr, ejer = 0, 0, 0, 0, 0
    for _, jugador in ipairs(getElementsByType("player")) do
        if getElementData(jugador, "duty") == true then
            if enFaccion(jugador, 1) then pd = pd + 1 end
            if enFaccion(jugador, 13) then ejer = ejer + 1 end
        end
        if getElementData(jugador, "dutyS") == true and enFaccion(jugador, 2) then med = med + 1 end
        if getElementData(jugador, "dutym") and enFaccion(jugador, 3) then mec = mec + 1 end
        if getElementData(jugador, "dutyTr") == true and enFaccion(jugador, 21) then tr = tr + 1 end
    end
    return pd, med, mec, tr, ejer
end

local function setInfoOnline(clave, valor)
    if ultimoInfoOnline[clave] ~= valor then
        ultimoInfoOnline[clave] = valor
        setElementData(dummyScoreboard, clave, valor)
    end
end

function cumpleRequisitoPoliciaEjercitoParaFabricar()
    local policias = getPoliciasEnDuty()
    local ejercito = getEjer()
    if policias >= 2 or ejercito >= 2 then
        return true
    end
    return policias >= 1 and ejercito >= 1
end

local function actualizarInfoOnline()
    if not dummyScoreboard or not isElement(dummyScoreboard) then
        return
    end
    local pd, med, mec, tr, ejer = contarServiciosOnline()
    setInfoOnline("f7_pd", pd)
    setInfoOnline("f7_med", med)
    setInfoOnline("f7_mec", mec)
    setInfoOnline("f7_transito", tr)
    setInfoOnline("f7_ejer", ejer)
    setInfoOnline("f7_actos", estadoActosGlobal)
    setInfoOnline("f7_ak", estadoAkGlobal)
    setInfoOnline("maxPlayers", getMaxPlayers())
end

local function revisarHorasOnline()
    if not exports.players then return end
    local ids, jugadorPorId = {}, {}
    for jugador, idPersonaje in pairs(monitoreoHoras) do
        if not isElement(jugador) or not exports.players:isLoggedIn(jugador) then
            monitoreoHoras[jugador] = nil
        elseif tonumber(exports.players:getCharacterID(jugador)) == idPersonaje then
            ids[#ids + 1] = idPersonaje
            jugadorPorId[idPersonaje] = jugador
        end
    end
    if #ids == 0 then return end
    local filas = exports.sql:query_assoc("SELECT characterID, horas FROM characters WHERE characterID IN (" .. table.concat(ids, ",") .. ")")
    for _, fila in ipairs(filas or {}) do
        local jugador = jugadorPorId[tonumber(fila.characterID)]
        if jugador and isElement(jugador) and fila.horas then
            local horasNuevas = tonumber(fila.horas) or 0
            local horasViejas = horasJugador[jugador] or 0
            if horasNuevas > horasViejas then
                horasJugador[jugador] = horasNuevas
                setElementData(jugador, "Level", horasNuevas)
                notificar(jugador, "success", "Exito", "Felicidades, Has alcanzado el nivel " .. horasNuevas .. ".")
            end
        end
    end
end

local function iniciarMonitoreoHoras(jugador, idPersonaje)
    if not isElement(jugador) then return end
    monitoreoHoras[jugador] = idPersonaje
    if not (temporizadorHorasGlobal and isTimer(temporizadorHorasGlobal)) then
        temporizadorHorasGlobal = setTimer(revisarHorasOnline, 60000, 0)
    end
end

local function precargarAvatar(jugador)
    if not isElement(jugador) or avatarFetchPendiente[jugador] then return end
    if not exports.players or not exports.players.getCharacterID then return end
    local idPersonaje = tonumber(exports.players:getCharacterID(jugador))
    if not idPersonaje then return end
    local consulta = exports.sql:query_assoc_single("SELECT u.dc_avatar FROM characters c LEFT JOIN wcf1_user u ON c.userID = u.userID WHERE c.characterID = " .. idPersonaje)
    if not consulta or not consulta.dc_avatar or consulta.dc_avatar == "" then return end
    avatarFetchPendiente[jugador] = true
    fetchRemote(consulta.dc_avatar, function(datos, errorCodigo)
        avatarFetchPendiente[jugador] = nil
        if not isElement(jugador) then return end
        if errorCodigo == 0 and datos and #datos > 0 then
            avataresCache[jugador] = datos
            if clienteTabListo[jugador] then
                avatarEnviadoTick[jugador] = getTickCount()
                triggerClientEvent(jugador, "tab:recibirAvatar", jugador, datos)
            end
        end
    end)
end

local function enviarAvatarCliente(jugador)
    if not isElement(jugador) or not clienteTabListo[jugador] then
        return
    end
    local datos = avataresCache[jugador]
    if type(datos) ~= "string" or #datos == 0 then
        return
    end
    avatarEnviadoTick[jugador] = getTickCount()
    triggerClientEvent(jugador, "tab:recibirAvatar", jugador, datos)
end

local function pedirAvatarServidor()
    local jugador = client
    if not isElement(jugador) then return end
    clienteTabListo[jugador] = true
    local ahora = getTickCount()
    local ultimo = avatarEnviadoTick[jugador] or 0
    if avataresCache[jugador] then
        if (ahora - ultimo) < AVATAR_REENVIAR_MS then return end
        enviarAvatarCliente(jugador)
        return
    end
    precargarAvatar(jugador)
end
addEvent("tab:pedirAvatar", true)
addEventHandler("tab:pedirAvatar", root, pedirAvatarServidor)

addEventHandler("onPlayerResourceStart", root, function(startedResource)
    if startedResource ~= resource then
        return
    end
    clienteTabListo[source] = true
    if avataresCache[source] then
        enviarAvatarCliente(source)
    else
        precargarAvatar(source)
    end
end)

local function cargarHoras(jugador)
    if not isElement(jugador) or not exports.players or not exports.players:isLoggedIn(jugador) then return end
    local idPersonaje = tonumber(exports.players:getCharacterID(jugador))
    if not idPersonaje then return end
    local consulta = exports.sql:query_assoc_single("SELECT horas FROM characters WHERE characterID = " .. idPersonaje)
    local hs = consulta and tonumber(consulta.horas) or 0
    setElementData(jugador, "Level", hs)
    horasJugador[jugador] = hs
    iniciarMonitoreoHoras(jugador, idPersonaje)
    setTimer(precargarAvatar, 1500, 1, jugador)
end

addEventHandler("onResourceStart", resourceRoot, function()
    local elementos = getElementsByType("scoreboard")
    if #elementos > 0 then
        dummyScoreboard = elementos[1]
    else
        dummyScoreboard = createElement("scoreboard")
    end
    setElementData(dummyScoreboard, "serverName", "Colombia Reals")
    setElementData(dummyScoreboard, "maxPlayers", getMaxPlayers())
    setElementData(dummyScoreboard, "allow", true)
    actualizarInfoOnline()
    temporizadorInfoOnline = setTimer(actualizarInfoOnline, 5000, 0)
    for _, jugador in ipairs(getElementsByType("player")) do
        cargarHoras(jugador)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    if temporizadorInfoOnline and isTimer(temporizadorInfoOnline) then
        killTimer(temporizadorInfoOnline)
    end
    if temporizadorHorasGlobal and isTimer(temporizadorHorasGlobal) then
        killTimer(temporizadorHorasGlobal)
    end
end)

addEventHandler("onPlayerJoin", root, function()
    actualizarInfoOnline()
end)

addEventHandler("onPlayerQuit", root, function()
    avataresCache[source] = nil
    avatarEnviadoTick[source] = nil
    avatarFetchPendiente[source] = nil
    clienteTabListo[source] = nil
    horasJugador[source] = nil
    monitoreoHoras[source] = nil
    actualizarInfoOnline()
end)

addEventHandler("onCharacterLogin", root, function()
    cargarHoras(source)
end)

local function comandoDuty(jugador)
    if not isElement(jugador) or getElementType(jugador) ~= "player" then return end
    if not exports.players or not exports.players:isLoggedIn(jugador) then return end
    if enFaccion(jugador, 2) then
        if getElementDimension(jugador) ~= 8 then
            outputChatBox("Debes estar en la dimension 8 para usar este comando.", jugador, 255, 100, 100)
            return
        end
        if getElementData(jugador, "dutyS") == true then
            outputChatBox("Estas fuera de servicio agente.", jugador, 211, 211, 211)
            removeElementData(jugador, "dutyS")
            removeElementData(jugador, "wid")
        else
            outputChatBox("Estas de servicio agente.", jugador, 211, 211, 211)
            setElementData(jugador, "dutyS", true)
        end
        actualizarInfoOnline()
    end
end
addCommandHandler("duty", comandoDuty)

local function avisarOficial(jugador, tipoCaja, tituloCaja, mensajeCaja, tipoAviso, mensajeAviso)
    if not (enFaccion(jugador, 1) or enFaccion(jugador, 13)) then return end
    if tipoCaja == "actos" then
        estadoActosGlobal = mensajeCaja
    else
        estadoAkGlobal = mensajeCaja
    end
    actualizarInfoOnline()
    local nombre = getPlayerName(jugador):gsub("_", " ")
    if tipoCaja == "actos" then
        cajaInfo(jugador, estadoActosGlobal and "success" or "info", estadoActosGlobal and "Exito" or "Info", estadoActosGlobal and "Has encendido los actos." or "Has desactivado los actos.")
        local aviso = estadoActosGlobal and "ha encendido los actos." or "ha apagado los actos."
        local tipo = estadoActosGlobal and "info" or "warning"
        for _, plr in ipairs(getElementsByType("player")) do
            notificar(plr, tipo, "Aviso", "El Oficial " .. nombre .. " " .. aviso)
        end
    else
        notificar(jugador, estadoAkGlobal and "success" or "info", estadoAkGlobal and "Exito" or "Informacion", estadoAkGlobal and "Has activado la AK-47." or "Has desactivado la AK-47.")
        local aviso = estadoAkGlobal and "ha activado la AK-47." or "ha desactivado la AK-47."
        local tipo = estadoAkGlobal and "info" or "warning"
        for _, plr in ipairs(getElementsByType("player")) do
            notificar(plr, tipo, "Aviso", "El Oficial " .. nombre .. " " .. aviso)
        end
    end
end

addCommandHandler("actoson", function(jugador) avisarOficial(jugador, "actos", nil, true) end)
addCommandHandler("actosoff", function(jugador) avisarOficial(jugador, "actos", nil, false) end)
addCommandHandler("akon", function(jugador) avisarOficial(jugador, "ak", nil, true) end)
addCommandHandler("akoff", function(jugador) avisarOficial(jugador, "ak", nil, false) end)
