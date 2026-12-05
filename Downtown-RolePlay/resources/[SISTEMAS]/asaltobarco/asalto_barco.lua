
local marker = nil
local hackeoEnProgreso = false
local cooldown = false
local hackeoJugador = nil -- jugador actualmente hackeando
local animTimerServer = nil -- timer de animaciones del servidor

-- ============================================================
-- HELPERS DE NOTIFICACIONES (crp_notify) — con fallback a outputChatBox.
-- ============================================================
local NOTIFY_TITLE = "Asalto al Barco"

local function notifyError(player, msg)
    if exports["crp_notify"] and exports["crp_notify"].AddError then
        exports["crp_notify"]:AddError(player, NOTIFY_TITLE, msg)
    else
        outputChatBox("#FF0000[BARCO] #FFFFFF" .. msg, player, 255, 255, 255, true)
    end
end

local function notifyInfo(player, msg)
    if exports["crp_notify"] and exports["crp_notify"].AddInfo then
        exports["crp_notify"]:AddInfo(player, NOTIFY_TITLE, msg)
    else
        outputChatBox("#FF9900[BARCO] #FFFFFF" .. msg, player, 255, 255, 255, true)
    end
end

local function notifySuccess(player, msg)
    if exports["crp_notify"] and exports["crp_notify"].AddSuccess then
        exports["crp_notify"]:AddSuccess(player, NOTIFY_TITLE, msg)
    else
        outputChatBox("#00FF00[BARCO] #FFFFFF" .. msg, player, 255, 255, 255, true)
    end
end

-- ============================================================
-- LIBRERIA DE ANIMACIONES (INT_OFFICE) - LADO SERVIDOR
-- setPedAnimation desde el servidor se sincroniza a todos los clientes
-- ============================================================

local LIB = "INT_OFFICE"

local HACK_ANIMS = {
    INICIO   = { anim = "OFF_Sit_In",         duracion = 2500 },
    TECLEAR  = { anim = "OFF_Sit_Type_Loop",  duracion = 6000 },
    LEER     = { anim = "OFF_Sit_Read",       duracion = 3500 },
    OBSERVAR = { anim = "OFF_Sit_Watch",      duracion = 3000 },
    CRASH    = { anim = "OFF_Sit_Crash",      duracion = 2000 },
    IDLE     = { anim = "OFF_Sit_Idle_Loop",  duracion = 3000 },
    ESPERA   = { anim = "OFF_Sit_Bored_Loop", duracion = 3500 },
    FINAL    = { anim = "OFF_Sit_2Idle_180",  duracion = 2500 },
}

local SECUENCIAS_HACKEO = {
    { "TECLEAR", "LEER", "TECLEAR", "OBSERVAR" },
    { "TECLEAR", "OBSERVAR", "CRASH", "TECLEAR" },
    { "TECLEAR", "IDLE", "TECLEAR", "LEER" },
    { "TECLEAR", "LEER", "CRASH", "TECLEAR", "ESPERA" },
    { "TECLEAR", "ESPERA", "TECLEAR", "OBSERVAR", "TECLEAR" },
}

local animTimersServer = {}

function limpiarAnimTimersServer()
    for _, tmr in ipairs(animTimersServer) do
        if isTimer(tmr) then killTimer(tmr) end
    end
    animTimersServer = {}
end

function registrarAnimTimerServer(tmr)
    if tmr then table.insert(animTimersServer, tmr) end
    return tmr
end

function aplicarAnimServer(player, animKey)
    local data = HACK_ANIMS[animKey]
    if not data or not isElement(player) then return end
    local esLoop = (animKey == "TECLEAR" or animKey == "IDLE" or animKey == "ESPERA" or animKey == "LEER")
    setPedAnimation(player, LIB, data.anim, -1, esLoop, false, false, not esLoop)
end

function iniciarAnimacionesServer(player)
    if not isElement(player) then return end
    -- Cargar libreria
    setPedAnimation(player, LIB)
    registrarAnimTimerServer(setTimer(function()
        if not isElement(player) or not hackeoEnProgreso then return end
        aplicarAnimServer(player, "INICIO")
        registrarAnimTimerServer(setTimer(function()
            if not isElement(player) or not hackeoEnProgreso then return end
            loopAnimacionServer(player)
        end, HACK_ANIMS.INICIO.duracion, 1))
    end, 200, 1))
end

function loopAnimacionServer(player)
    if not isElement(player) or not hackeoEnProgreso then return end
    local secuencia = SECUENCIAS_HACKEO[math.random(#SECUENCIAS_HACKEO)]

    local function ejecutarPaso(indice)
        if not isElement(player) or not hackeoEnProgreso then return end
        if indice > #secuencia then
            loopAnimacionServer(player)
            return
        end
        local animKey = secuencia[indice]
        local data = HACK_ANIMS[animKey]
        aplicarAnimServer(player, animKey)
        local variacion = math.random(-500, 500)
        local espera = data.duracion + variacion
        if espera < 1000 then espera = 1000 end
        registrarAnimTimerServer(setTimer(function()
            ejecutarPaso(indice + 1)
        end, espera, 1))
    end
    ejecutarPaso(1)
end

function finalizarAnimacionServer(player)
    limpiarAnimTimersServer()
    if not isElement(player) then return end
    aplicarAnimServer(player, "FINAL")
    setTimer(function()
        if isElement(player) then setPedAnimation(player, false) end
    end, HACK_ANIMS.FINAL.duracion, 1)
end

function cancelarAnimacionServer(player)
    limpiarAnimTimersServer()
    if isElement(player) then setPedAnimation(player, false) end
end

-- ============================================================
-- CREAR MARKER DE ASALTO
-- ============================================================

function crearMarkerAsalto()
    if isElement(marker) then destroyElement(marker) end
    marker = createMarker(CONFIG.MARKER.x, CONFIG.MARKER.y, CONFIG.MARKER.z - 1, "cylinder", 1.5, CONFIG.MARKER.color.r, CONFIG.MARKER.color.g, CONFIG.MARKER.color.b, CONFIG.MARKER.color.a)
    setElementInterior(marker, CONFIG.MARKER.interior)
    setElementDimension(marker, CONFIG.MARKER.dimension)
end
addEventHandler("onResourceStart", resourceRoot, crearMarkerAsalto)

-- ============================================================
-- VERIFICACIONES
-- ============================================================

-- Verifica si el jugador tiene un item por ID.
-- El recurso "items" NO expone contarItems; sí expone has(element, itemID) → (true, slot, item).
function tieneItem(player, itemId)
    if not exports.items or not exports.items.has then return false end
    local ok = exports.items:has(player, itemId)
    return ok and true or false
end

-- Función para contar policías y ejército online (reutilizable)
local function getPoliEjercitoOnline()
    local count = 0
    for _, player in ipairs(getElementsByType("player")) do
        if exports.factions and (exports.factions:isPlayerInFaction(player, 1) or exports.factions:isPlayerInFaction(player, 4)) then
            count = count + 1
        else
            -- Alternativa por getElementData
            if getElementData(player, "enc1") or getElementData(player, "enc4") then
                count = count + 1
            end
        end
    end
    return count
end

-- Solo facciones ilegales (factionType 3 y 4) pueden hacer el asalto.
local ALLOWED_FACTION_TYPES = { 3, 4 }

local function esFaccionIlegal(player)
    if not isElement(player) then return false end
    if not exports.factions or not exports.factions.isPlayerInFactionType then return false end
    for _, t in ipairs(ALLOWED_FACTION_TYPES) do
        local ok, inFac = pcall(function()
            return exports.factions:isPlayerInFactionType(player, t)
        end)
        if ok and inFac then return true end
    end
    return false
end

function puedeIniciarAsalto(player)
    if not esFaccionIlegal(player) then
        return false, "Solo miembros de facciones ilegales pueden iniciar el asalto."
    end
    -- Deben haber mínimo 4 policías o ejército entre ambas facciones
    local total = getPoliEjercitoOnline()
    if total < 4 then
        return false, "Se requieren al menos 4 policías/ejército en línea para iniciar el asalto."
    end
    return true
end

-- ============================================================
-- EVENTO AL PISAR EL MARKER
-- ============================================================

addEventHandler("onMarkerHit", resourceRoot, function(player, md)
    if source ~= marker or not isElement(player) or getElementType(player) ~= "player" or not md then return end
    if getElementInterior(player) ~= CONFIG.MARKER.interior or getElementDimension(player) ~= CONFIG.MARKER.dimension then return end

    if hackeoEnProgreso or cooldown then
        notifyError(player, "Ya hay un asalto en curso o en cooldown.")
        return
    end

    if not tieneItem(player, CONFIG.ITEMS.PORTATIL.id) or not tieneItem(player, CONFIG.ITEMS.USB.id) then
        notifyError(player, "Necesitas un portátil y un USB de hackeo.")
        return
    end

    local ok, motivo = puedeIniciarAsalto(player)
    if not ok then
        notifyError(player, motivo or "No cumples los requisitos para iniciar el asalto.")
        return
    end

    -- Bloquear /changechar durante el hackeo
    setElementData(player, "asaltobarco_hackeo", true)

    -- Posicionar al jugador en el punto del marker
    setElementPosition(player, CONFIG.MARKER.x, CONFIG.MARKER.y, CONFIG.MARKER.z)
    setPedRotation(player, 180)

    -- Congelar al jugador tras un breve delay para que la animacion de inicio se aplique
    setTimer(function()
        if isElement(player) then
            setElementFrozen(player, true)
        end
    end, 3000, 1)

    -- Quitar items de hackeo al iniciar (consumir 1 portátil + 1 USB).
    -- exports.items:has(player, id) → (true, slot, item) ; exports.items:take(player, slot).
    if exports.items and exports.items.has and exports.items.take then
        local hasPortatil, slotPortatil = exports.items:has(player, CONFIG.ITEMS.PORTATIL.id)
        if hasPortatil and slotPortatil then
            exports.items:take(player, slotPortatil)
        end
        local hasUSB, slotUSB = exports.items:has(player, CONFIG.ITEMS.USB.id)
        if hasUSB and slotUSB then
            exports.items:take(player, slotUSB)
        end
    end

    hackeoEnProgreso = true
    hackeoJugador = player

    -- Iniciar animaciones DESDE EL SERVIDOR (se sincronizan a todos los jugadores)
    iniciarAnimacionesServer(player)

    -- Enviar sonido a TODOS los clientes cercanos (no solo al que hackea)
    local px, py, pz = CONFIG.MARKER.x, CONFIG.MARKER.y, CONFIG.MARKER.z
    local jugadoresCercanos = getElementsWithinRange(px, py, pz, CONFIG.SONIDO.MAX_DISTANCIA or 30, "player")
    for _, p in ipairs(jugadoresCercanos) do
        if getElementInterior(p) == CONFIG.MARKER.interior and getElementDimension(p) == CONFIG.MARKER.dimension then
            triggerClientEvent(p, "asaltobarco:playHackSound", resourceRoot, CONFIG.MARKER)
        end
    end

    -- Enviar al cliente del hacker la barra de progreso
    triggerClientEvent(player, "asaltobarco:iniciarHackeo", resourceRoot, CONFIG.MARKER, CONFIG.TIEMPOS.HACKEO)

    notifyInfo(player, "Hackeo iniciado. Mantente en el área.")

    -- Timer del servidor para completar el hackeo
    setTimer(function()
        if not isElement(player) then
            hackeoEnProgreso = false
            return
        end

        hackeoEnProgreso = false
        cooldown = true

        -- Finalizar animaciones del servidor (levantarse)
        finalizarAnimacionServer(player)

        -- Detener sonido en todos los clientes cercanos
        local px, py, pz = CONFIG.MARKER.x, CONFIG.MARKER.y, CONFIG.MARKER.z
        local jugadoresCerca = getElementsWithinRange(px, py, pz, CONFIG.SONIDO.MAX_DISTANCIA or 30, "player")
        for _, p in ipairs(jugadoresCerca) do
            triggerClientEvent(p, "asaltobarco:stopHackSound", resourceRoot)
        end

        -- Liberar al jugador
        setElementData(player, "asaltobarco_hackeo", false)
        setElementFrozen(player, false)
        hackeoJugador = nil

        -- Recompensa
        triggerEvent("asaltobarco:darRecompensa", resourceRoot, player)
        notifySuccess(player, "¡Hackeo exitoso! Recibes la recompensa.")

        -- Crear marcador de cooldown
        local cooldownMarker = createMarker(CONFIG.MARKER.x, CONFIG.MARKER.y, CONFIG.MARKER.z - 1, "cylinder", 1.5, 100, 100, 255, 120)
        setElementInterior(cooldownMarker, CONFIG.MARKER.interior)
        setElementDimension(cooldownMarker, CONFIG.MARKER.dimension)
        setElementData(cooldownMarker, "asaltobarco_cooldown", true)

        local tiempoRestante = CONFIG.TIEMPOS.COOLDOWN
        local timerCooldown = setTimer(function()
            tiempoRestante = tiempoRestante - 1000
            if tiempoRestante <= 0 then
                if isElement(cooldownMarker) then destroyElement(cooldownMarker) end
                cooldown = false
                killTimer(timerCooldown)
            end
        end, 1000, 0)

        addEventHandler("onMarkerHit", cooldownMarker, function(hitElement, matchDim)
            if isElement(hitElement) and getElementType(hitElement) == "player" and matchDim then
                notifyInfo(hitElement, "Tiempo restante para el próximo asalto: " .. math.ceil(tiempoRestante / 60000) .. " minutos.")
            end
        end)

    end, CONFIG.TIEMPOS.HACKEO, 1)
end)

-- ============================================================
-- CANCELAR AL SALIR DEL MARKER
-- ============================================================

addEventHandler("onMarkerLeave", resourceRoot, function(player, md)
    if source == marker and isElement(player) and getElementType(player) == "player" and hackeoEnProgreso and md then
        hackeoEnProgreso = false

        -- Cancelar animaciones del servidor
        cancelarAnimacionServer(player)

        -- Detener sonido en todos los clientes cercanos
        local px, py, pz = CONFIG.MARKER.x, CONFIG.MARKER.y, CONFIG.MARKER.z
        local jugadoresCerca = getElementsWithinRange(px, py, pz, CONFIG.SONIDO.MAX_DISTANCIA or 30, "player")
        for _, p in ipairs(jugadoresCerca) do
            triggerClientEvent(p, "asaltobarco:stopHackSound", resourceRoot)
        end

        setElementData(player, "asaltobarco_hackeo", false)
        setElementFrozen(player, false)
        hackeoJugador = nil
        notifyError(player, "Hackeo cancelado por salir del área.")
    end
end)

-- ============================================================
-- RECOMPENSAS
-- ============================================================

addEvent("asaltobarco:darRecompensa", true)
addEventHandler("asaltobarco:darRecompensa", resourceRoot, function(player)
    -- Dar armas
    for _, arma in ipairs(CONFIG.RECOMPENSAS.ARMAS) do
        for i = 1, arma.cantidad do
            exports.items:give(player, arma.id, arma.data, arma.nombre)
        end
    end
    -- Dar cargadores
    for _, cargador in ipairs(CONFIG.RECOMPENSAS.CARGADORES) do
        for i = 1, cargador.cantidad do
            exports.items:give(player, cargador.id, cargador.data, cargador.nombre)
        end
    end
end)
