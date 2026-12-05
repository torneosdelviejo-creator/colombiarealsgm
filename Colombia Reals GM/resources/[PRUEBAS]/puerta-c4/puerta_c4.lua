-- ============================================================
-- SERVIDOR OPTIMIZADO
-- ============================================================
local puerta
local markerC4
local tiempoRespawn = 1800000
local sonidoExplosion = "explosion.mp3"
local tiempoExplosion = 10000
local c4Activo = false
local jugadoresNotificados = {}
local tiempoDestruccion = 0
local puertaDestruida = false

-- Coordenadas y configuracion de la puerta
local puertaPos = {412.39999389648, 2552.3999023438, 26.10000038147}
local puertaModel = 2930
local interior = 10
local dimension = 1753

-- Cache de funcion
local mFloor = math.floor

-- Funcion reutilizable para obtener jugadores en interior/dimension
local function getPlayersInInterior(intID, dimID)
    local jugadores = {}
    local n = 0
    for _, j in ipairs(getElementsByType("player")) do
        if getElementInterior(j) == intID and getElementDimension(j) == dimID then
            n = n + 1
            jugadores[n] = j
        end
    end
    return jugadores
end

function crearPuerta()
    if isElement(puerta) then destroyElement(puerta) end
    if isElement(markerC4) then destroyElement(markerC4) end

    c4Activo = false
    jugadoresNotificados = {}
    puertaDestruida = false

    puerta = createObject(puertaModel, puertaPos[1], puertaPos[2], puertaPos[3])
    setElementDimension(puerta, dimension)
    setElementInterior(puerta, interior)
    setObjectBreakable(puerta, false)

    markerC4 = createMarker(puertaPos[1], puertaPos[2], puertaPos[3] - 2.5, "cylinder", 1.5, 255, 0, 0, 150)
    setElementDimension(markerC4, dimension)
    setElementInterior(markerC4, interior)

    outputDebugString("Puerta creada en interior " .. interior .. " dimension " .. dimension)
end
addEventHandler("onResourceStart", resourceRoot, crearPuerta)

-- Notificar jugadores nuevos que entran al area con C4 activo
local function notificarJugadoresNuevos(player)
    if not c4Activo then return end
    if getElementDimension(player) == dimension and getElementInterior(player) == interior and not jugadoresNotificados[player] then
        outputChatBox("Cuidado! Hay un C4 activo en este lugar.", player, 255, 0, 0)
        jugadoresNotificados[player] = true
    end
end

addEventHandler("onElementDimensionChange", root, function(_, newDim)
    if getElementType(source) == "player" and newDim == dimension then
        notificarJugadoresNuevos(source)
    end
end)
addEventHandler("onElementInteriorChange", root, function(_, newInt)
    if getElementType(source) == "player" and newInt == interior then
        notificarJugadoresNuevos(source)
    end
end)

-- Función para contar policías y ejército online (reutilizable)
local function getPoliEjercitoOnline()
    local count = 0
    for _, player in ipairs(getElementsByType("player")) do
        if exports.factions and (exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 4)) then
            count = count + 1
        else
            if getElementData(player, "enc1") or getElementData(player, "enc4") then
                count = count + 1
            end
        end
    end
    return count
end

function colocarC4EnMarker(player)
    if not isElement(puerta) then return end
    if c4Activo then
        outputChatBox("Ya hay un C4 colocado en la puerta.", player, 255, 0, 0)
        return
    end

    -- Validar mínimo 4 policías/ejército online
    local total = getPoliEjercitoOnline()
    if total < 4 then
        outputChatBox("Debe haber mínimo 4 policías o ejército online para explotar la puerta.", player, 255, 0, 0)
        return
    end

    local tieneC4, slotC4 = exports.items:has(player, 90)
    if not tieneC4 then
        outputChatBox("No tienes C4 para colocar en la puerta.", player, 255, 0, 0)
        return
    end

    setPedAnimation(player, "bomb", "bomb_arm", 5000, false, false, false, false)

    -- Mensaje solo para jugadores cercanos
    local cercanos = getElementsWithinRange(puertaPos[1], puertaPos[2], puertaPos[3], 5, "player")
    local nombreJugador = getPlayerName(player)
    for _, j in ipairs(cercanos) do
        outputChatBox("* " .. nombreJugador .. " coloca una carga de C4 en la puerta.", j, 255, 150, 0)
    end

    exports.items:take(player, slotC4)
    c4Activo = true
    jugadoresNotificados[player] = true

    -- Notificar a jugadores en el interior
    local jugadoresInt = getPlayersInInterior(interior, dimension)
    for _, j in ipairs(jugadoresInt) do
        if isElement(j) then
            triggerClientEvent(j, "crearTemporizadorC4", j, puertaPos[1], puertaPos[2], puertaPos[3], tiempoExplosion, dimension, interior)
            jugadoresNotificados[j] = true
        end
    end

    -- Sonido 0.5s antes de la explosion
    setTimer(function()
        local jugInt = getPlayersInInterior(interior, dimension)
        for _, j in ipairs(jugInt) do
            if isElement(j) then
                triggerClientEvent(j, "reproducirSonidoExplosion", j, puertaPos[1], puertaPos[2], puertaPos[3], sonidoExplosion, dimension, interior)
            end
        end
    end, tiempoExplosion - 500, 1)

    -- Destruir la puerta
    setTimer(function()
        if not isElement(puerta) then return end

        tiempoDestruccion = getTickCount()
        puertaDestruida = true

        local jugInt = getPlayersInInterior(interior, dimension)
        for _, j in ipairs(jugInt) do
            outputChatBox("El C4 exploto y destruyo la puerta!", j, 255, 0, 0)
            triggerClientEvent(j, "crearEfectoExplosion", j, puertaPos[1], puertaPos[2], puertaPos[3], dimension, interior)
            triggerClientEvent(j, "crearTemporizadorRespawn", j, puertaPos[1], puertaPos[2], puertaPos[3], tiempoRespawn, dimension, interior)
        end

        destroyElement(puerta)
        if isElement(markerC4) then destroyElement(markerC4) end

        c4Activo = false
        jugadoresNotificados = {}

        setTimer(function()
            crearPuerta()
            tiempoDestruccion = 0
            puertaDestruida = false
        end, tiempoRespawn, 1)
    end, tiempoExplosion, 1)
end

addEventHandler("onMarkerHit", resourceRoot, function(hitElement)
    if hitElement and getElementType(hitElement) == "player" and source == markerC4 then
        colocarC4EnMarker(hitElement)
    end
end)

-- Sincronizar estado con jugadores que se conectan
local function sincronizarEstadoPuerta(player)
    if not puertaDestruida then return end
    local tiempoRestante = tiempoRespawn - (getTickCount() - tiempoDestruccion)
    if tiempoRestante <= 5000 then return end

    setTimer(function()
        if not isElement(player) then return end
        triggerClientEvent(player, "crearTemporizadorRespawn", player, puertaPos[1], puertaPos[2], puertaPos[3], tiempoRestante, dimension, interior)
        local min = mFloor(tiempoRestante / 60000)
        local seg = mFloor((tiempoRestante % 60000) / 1000)
        outputChatBox("SISTEMA: La puerta fue destruida y se regenerara en " .. min .. " minutos y " .. seg .. " segundos.", player, 0, 200, 255)
    end, 2000, 1)
end

addEventHandler("onPlayerJoin", root, function()
    local p = source
    setTimer(function()
        if isElement(p) then sincronizarEstadoPuerta(p) end
    end, 5000, 1)
end)

addEventHandler("onPlayerSpawn", root, function()
    local p = source
    setTimer(function()
        if isElement(p) then sincronizarEstadoPuerta(p) end
    end, 3000, 1)
end)

-- Responder a solicitud del cliente
local function enviarEstadoPuertaAlCliente()
    if not puertaDestruida then return end
    local tiempoRestante = tiempoRespawn - (getTickCount() - tiempoDestruccion)
    if tiempoRestante > 5000 then
        triggerClientEvent(client, "crearTemporizadorRespawn", client, puertaPos[1], puertaPos[2], puertaPos[3], tiempoRestante, dimension, interior)
    end
end
addEvent("solicitarEstadoPuerta", true)
addEventHandler("solicitarEstadoPuerta", root, enviarEstadoPuertaAlCliente)
