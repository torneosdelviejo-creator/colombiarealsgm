local hackeoActivo = false
local hackeoTimer = nil
local hackeoTiempoRestante = 0
local hackeoTiempoTotal = 0
local hackeoBarraRender = false
local hackeoTickInicio = 0
local hackeoSound = nil

-- Notificaciones por crp_notify (cliente). Signature: (title, message).
local NOTIFY_TITLE = "Asalto al Barco"

local function notifyError(msg)
    if exports["crp_notify"] and exports["crp_notify"].AddError then
        exports["crp_notify"]:AddError(NOTIFY_TITLE, msg)
    else
        outputChatBox("#FF0000[BARCO] #FFFFFF" .. msg, 255, 0, 0, true)
    end
end

local function notifyInfo(msg)
    if exports["crp_notify"] and exports["crp_notify"].AddInfo then
        exports["crp_notify"]:AddInfo(NOTIFY_TITLE, msg)
    else
        outputChatBox("#FF9900[BARCO] #FFFFFF" .. msg, 255, 153, 0, true)
    end
end

local function notifySuccess(msg)
    if exports["crp_notify"] and exports["crp_notify"].AddSuccess then
        exports["crp_notify"]:AddSuccess(NOTIFY_TITLE, msg)
    else
        outputChatBox("#00FF00[BARCO] #FFFFFF" .. msg, 0, 255, 0, true)
    end
end

-- ============================================================
-- SONIDO DE HACKEO (archivo local del recurso)
-- Se reproduce en 3D para que se escuche segun la distancia
-- El servidor le dice a TODOS los clientes cercanos que reproduzcan
-- ============================================================

function iniciarSonidoHackeo(markerData)
    detenerSonidoHackeo()

    if not fileExists("hackeo.mp3") then
        outputDebugString("[AsaltoBarco] ERROR: hackeo.mp3 no existe en el recurso. Verifica que esta en la raiz y declarado en meta.xml como <file>", 1)
        return
    end

    hackeoSound = playSound3D("hackeo.mp3", markerData.x, markerData.y, markerData.z, true)
    if hackeoSound and isElement(hackeoSound) then
        setSoundMaxDistance(hackeoSound, CONFIG.SONIDO.MAX_DISTANCIA or 30)
        setSoundMinDistance(hackeoSound, CONFIG.SONIDO.MIN_DISTANCIA or 10)
        setSoundVolume(hackeoSound, CONFIG.SONIDO.VOLUMEN or 0.5)
        -- CRITICO: Asignar interior y dimension al elemento de sonido
        -- Sin esto, el sonido se crea en interior 0 / dimension 0
        -- y nadie en interior 10 / dimension 2 lo escucharia
        setElementDimension(hackeoSound, tonumber(markerData.dimension) or 0)
        setElementInterior(hackeoSound, tonumber(markerData.interior) or 0)
    else
        outputDebugString("[AsaltoBarco] ERROR: playSound3D fallo para hackeo.mp3", 1)
    end
end

function detenerSonidoHackeo()
    if hackeoSound and isElement(hackeoSound) then
        stopSound(hackeoSound)
        destroyElement(hackeoSound)
    end
    hackeoSound = nil
end

-- Evento: el servidor pide a este cliente reproducir sonido
addEvent("asaltobarco:playHackSound", true)
addEventHandler("asaltobarco:playHackSound", root, function(markerData)
    iniciarSonidoHackeo(markerData)
end)

-- Evento: el servidor pide a este cliente detener sonido
addEvent("asaltobarco:stopHackSound", true)
addEventHandler("asaltobarco:stopHackSound", root, function()
    detenerSonidoHackeo()
end)

-- ============================================================
-- EVENTO: INICIAR HACKEO (solo barra de progreso y controles)
-- Las animaciones ahora las maneja el SERVIDOR para que
-- se sincronicen a todos los jugadores automaticamente.
-- ============================================================

addEvent("asaltobarco:iniciarHackeo", true)
addEventHandler("asaltobarco:iniciarHackeo", root, function(markerData, tiempoHackeo)
    if hackeoActivo then return end
    hackeoActivo = true
    hackeoTiempoRestante = tiempoHackeo
    hackeoTiempoTotal = tiempoHackeo
    hackeoBarraRender = true
    hackeoTickInicio = getTickCount()

    notifyInfo("¡Hackeo iniciado! No salgas del área.")

    -- Timer de finalizacion (barra y controles)
    hackeoTimer = setTimer(function()
        hackeoActivo = false
        hackeoBarraRender = false
        removeEventHandler("onClientRender", root, renderizarBarraHackeo)
        toggleAllControls(true)

        notifySuccess("¡Hackeo completado! Espera la recompensa.")
    end, tiempoHackeo, 1)

    addEventHandler("onClientRender", root, renderizarBarraHackeo)

    -- Bloquear controles para evitar que se mueva
    toggleAllControls(false, true, false)
end)

-- ============================================================
-- CANCELAR AL SALIR DEL MARKER (lado cliente)
-- ============================================================

addEventHandler("onClientMarkerLeave", root, function(player, md)
    if player ~= localPlayer or not hackeoActivo then return end
    if isTimer(hackeoTimer) then killTimer(hackeoTimer) end
    hackeoActivo = false
    hackeoBarraRender = false
    removeEventHandler("onClientRender", root, renderizarBarraHackeo)
    toggleAllControls(true)

    -- El sonido se detiene via evento del servidor a todos los clientes

    notifyError("Hackeo cancelado por salir del área.")
end)

-- ============================================================
-- BARRA DE PROGRESO HUD
-- ============================================================

function renderizarBarraHackeo()
    if not hackeoBarraRender then
        removeEventHandler("onClientRender", root, renderizarBarraHackeo)
        return
    end
    local sw, sh = guiGetScreenSize()
    local ancho, alto = 400, 40
    local x, y = (sw - ancho) / 2, sh * 0.8
    local elapsed = getTickCount() - hackeoTickInicio
    hackeoTiempoRestante = hackeoTiempoTotal - elapsed
    if hackeoTiempoRestante < 0 then hackeoTiempoRestante = 0 end
    local progreso = 1 - (hackeoTiempoRestante / hackeoTiempoTotal)

    -- Fondo
    dxDrawRectangle(x - 2, y - 2, ancho + 4, alto + 4, tocolor(0, 255, 0, 40))
    dxDrawRectangle(x, y, ancho, alto, tocolor(0, 0, 0, 200))

    -- Barra de progreso (verde que avanza)
    local r = math.floor(255 * (1 - progreso))
    local g = math.floor(200 * progreso)
    dxDrawRectangle(x + 3, y + 3, (ancho - 6) * progreso, alto - 6, tocolor(r, g, 0, 230))

    -- Texto
    local segundos = math.ceil(hackeoTiempoRestante / 1000)
    local minutos = math.floor(segundos / 60)
    local segs = segundos % 60
    local textoTiempo = string.format("%d:%02d", minutos, segs)
    local textoPorcentaje = string.format("%.0f%%", progreso * 100)

    dxDrawText("HACKEANDO SISTEMA... " .. textoPorcentaje .. " [" .. textoTiempo .. "]",
        x, y, x + ancho, y + alto,
        tocolor(255, 255, 255, 255), 1.1, "default-bold", "center", "center")
end
