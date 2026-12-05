local CFG = NARCO

local markerInicio = createMarker(
    CFG.INICIO.x, CFG.INICIO.y, CFG.INICIO.z - 1,
    CFG.INICIO.tipo or "cylinder",
    CFG.INICIO.radio or 1.6,
    CFG.INICIO.color[1], CFG.INICIO.color[2], CFG.INICIO.color[3], CFG.INICIO.color[4]
)

local missions = {} -- [player] = data
local cooldownUntil = {} -- [player] = timestamp
local activePlayers = {} -- set of players in any mission
local sendEntornoAndAlert
local tickMission
local missionTick

local function syncMissionTick()
    if next(missions) then
        if not isTimer(missionTick) then
            missionTick = setTimer(tickMission, 400, 0)
        end
    elseif isTimer(missionTick) then
        killTimer(missionTick)
        missionTick = nil
    end
end

local function notify(player, kind, title, msg)
    local res = getResourceFromName("crp_notify")
    if res and getResourceState(res) == "running" then
        if kind == "error" then
            exports.crp_notify:AddError(player, title, msg)
        elseif kind == "ok" then
            exports.crp_notify:AddSuccess(player, title, msg)
        else
            exports.crp_notify:AddInfo(player, title, msg)
        end
        return
    end
    outputChatBox("#7cc576[" .. title .. "]: #ffffff" .. msg, player, 255, 255, 255, true)
end

local function isExcludedFaction(player)
    for _, fid in ipairs(CFG.MIEMBROS.excluir_facciones or {}) do
        if exports.factions:isPlayerInFaction(player, fid) then
            return true
        end
    end
    return false
end

local function countNearbyMembers(player)
    local x, y, z = getElementPosition(player)
    local n = 0
    local radio = CFG.MIEMBROS.radio or 12
    for _, p in ipairs(getElementsByType("player")) do
        if p ~= player and getElementData(p, "muerto") ~= true and not isExcludedFaction(p) then
            local px, py, pz = getElementPosition(p)
            if getDistanceBetweenPoints3D(x, y, z, px, py, pz) <= radio then
                n = n + 1
            end
        end
    end
    return n
end

local function nearStart(player)
    if not isElement(player) then
        return false
    end
    local x, y, z = getElementPosition(player)
    return getDistanceBetweenPoints3D(x, y, z, CFG.INICIO.x, CFG.INICIO.y, CFG.INICIO.z) <= (CFG.INICIO.radio or 1.6) + 1.4
end

local function destroyIf(el)
    if isElement(el) then
        destroyElement(el)
    end
end

local function detachBox(data)
    if data.caja and isElement(data.caja) then
        pcall(function()
            exports.pAttach:detach(data.caja)
        end)
        destroyIf(data.caja)
    end
    data.caja = nil
    if isElement(data.owner) then
        setPedAnimation(data.owner, false)
        setElementData(data.owner, "narco:caja", false)
        toggleControl(data.owner, "sprint", true)
        toggleControl(data.owner, "jump", true)
        toggleControl(data.owner, "fire", true)
    end
end

local function stopProgress(player)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.crp_progress:stopProgressForPlayer(player, true)
        end)
    end
end

local function startProgress(player, ms, label, subtitle)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.crp_progress:startProgressForPlayer(player, ms, label, {
                subtitle = subtitle or "",
                showPercent = true,
            })
        end)
    end
end

local function syncClient(player, payload)
    if isElement(player) then
        triggerClientEvent(player, "narco:sync", player, payload)
    end
end

local function failMission(player, reason)
    local data = missions[player]
    if not data then
        return
    end
    stopProgress(player)
    if isTimer(data.unfreezeTimer) then
        killTimer(data.unfreezeTimer)
    end
    detachBox(data)
    destroyIf(data.blipDestino)
    destroyIf(data.blipAviso)
    destroyIf(data.markerEntrega)
    destroyIf(data.markerDescarga)
    destroyIf(data.trailer)
    destroyIf(data.camion)
    if data.timer and isTimer(data.timer) then
        killTimer(data.timer)
    end
    missions[player] = nil
    activePlayers[player] = nil
    syncMissionTick()
    syncClient(player, { phase = "idle" })
    if reason and isElement(player) then
        notify(player, "error", "Narcotráfico", reason)
    end
end

local function completeMission(player)
    local data = missions[player]
    if not data then
        return
    end

    local rec = CFG.RECOMPENSA
    local qty = rec.cantidad or 1
    for _ = 1, qty do
        exports.items:give(player, rec.item, rec.value, rec.nombre or "Paquete de Coca", rec.value2)
    end

    cooldownUntil[player] = getTickCount() + (CFG.TIEMPOS.cooldown or 0)
    notify(player, "ok", "Narcotráfico", "Entrega completada. Recibiste " .. rec.nombre .. ".")
    failMission(player, nil)
    syncClient(player, { phase = "idle" })
end

local function giveBox(player)
    local data = missions[player]
    if not data then
        return
    end
    detachBox(data)

    local x, y, z = getElementPosition(player)
    local caja = createObject(CFG.CAJA.modelo, x, y, z)
    setObjectScale(caja, CFG.CAJA.escala or 0.8)
    setElementCollisionsEnabled(caja, false)
    local off = CFG.CAJA.offset or { 0, 0.48, 0.32, 0, 0, 0 }
    exports.pAttach:attach(caja, player, CFG.CAJA.hueso or "spine", off[1], off[2], off[3], off[4], off[5], off[6])
    setPedAnimation(player, CFG.CAJA.anim_lib, CFG.CAJA.anim, 0, true, false, true, true)
    toggleControl(player, "sprint", false)
    toggleControl(player, "jump", false)
    toggleControl(player, "fire", false)
    setElementData(player, "narco:caja", true)
    data.caja = caja
end

local function clearSeatbelt(player)
    if getElementData(player, "Cinto") == true or getElementData(player, "player.cinturon") == true then
        setElementData(player, "Cinto", false)
        setElementData(player, "player.cinturon", false)
    end
end

local function getExitPos(veh)
    local x, y, z = getElementPosition(veh)
    local m = getElementMatrix(veh)
    if m then
        x = m[4][1] + m[1][1] * 4.2 - m[2][1] * 1.4
        y = m[4][2] + m[1][2] * 4.2 - m[2][2] * 1.4
        z = m[4][3]
    end
    return x, y, math.max(z, CFG.ENTREGA.z)
end

local function forceOutOfVehicle(player, x, y, z)
    clearSeatbelt(player)
    local veh = getPedOccupiedVehicle(player)
    if isElement(veh) then
        setVehicleLocked(veh, false)
        removePedFromVehicle(player)
    end
    setElementPosition(player, x, y, z)
    setElementVelocity(player, 0, 0, 0)
end

local function stopMissionVehicles(data)
    for _, veh in ipairs({ data.camion, data.trailer }) do
        if isElement(veh) then
            setElementVelocity(veh, 0, 0, 0)
            setElementAngularVelocity(veh, 0, 0, 0)
            setVehicleEngineState(veh, false)
            setVehicleLocked(veh, false)
            setElementFrozen(veh, true)
        end
    end
    if isTimer(data.unfreezeTimer) then
        killTimer(data.unfreezeTimer)
    end
    data.unfreezeTimer = setTimer(function()
        for _, veh in ipairs({ data.camion, data.trailer }) do
            if isElement(veh) then
                setElementFrozen(veh, false)
            end
        end
    end, 1800, 1)
end

local function nearEntrega(data)
    local r = (CFG.ENTREGA.radio or 8) + 5
    local ex, ey, ez = CFG.ENTREGA.x, CFG.ENTREGA.y, CFG.ENTREGA.z
    if isElement(data.camion) then
        local x, y, z = getElementPosition(data.camion)
        if getDistanceBetweenPoints3D(x, y, z, ex, ey, ez) <= r then
            return true
        end
    end
    if isElement(data.trailer) then
        local x, y, z = getElementPosition(data.trailer)
        if getDistanceBetweenPoints3D(x, y, z, ex, ey, ez) <= r + 4 then
            return true
        end
    end
    return false
end

local function entregarEnMarker(player)
    local data = missions[player]
    if not data or data.entregando then
        return false
    end
    if data.phase ~= "drive" and data.phase ~= "hitch" then
        return false
    end
    data.entregando = true
    data.phase = "carry"
    destroyIf(data.markerEntrega)
    data.markerEntrega = nil
    stopMissionVehicles(data)

    local x, y, z
    if isElement(data.camion) then
        x, y, z = getExitPos(data.camion)
    else
        x, y, z = CFG.ENTREGA.x, CFG.ENTREGA.y, CFG.ENTREGA.z
    end
    forceOutOfVehicle(player, x, y, z)

    setTimer(function()
        if not isElement(player) or missions[player] ~= data then
            return
        end
        forceOutOfVehicle(player, x, y, z)
        giveBox(player)
        sendEntornoAndAlert(player)
        data.waitStart = nil
        notify(player, "info", "Narcotráfico", "Lleva la caja al marker de rol en la azotea.")
        syncClient(player, {
            phase = "carry",
            dest = { CFG.DESCARGA.x, CFG.DESCARGA.y, CFG.DESCARGA.z },
            deadline = data.deadline,
        })
    end, 180, 1)
    return true
end

sendEntornoAndAlert = function(player)
    local data = missions[player]
    if not data or data.avisoEnviado then
        return
    end
    data.avisoEnviado = true

    local entorno = CFG.AVISO.entorno or "Entregando el pedido de construccion"
    local nombre = getPlayerName(player):gsub("_", " ")

    for p in pairs(activePlayers) do
        if isElement(p) then
            outputChatBox("((/entorno " .. nombre .. ")) " .. entorno, p, 255, 200, 80)
        end
    end

    local dx, dy, dz = CFG.DESCARGA.x, CFG.DESCARGA.y, CFG.DESCARGA.z
    destroyIf(data.blipAviso)
    data.blipAviso = createBlip(dx, dy, dz, CFG.AVISO.blip or 51, 2, 255, 80, 40, 255, 0, 99999)

    setElementVisibleTo(data.blipAviso, root, false)
    for _, p in ipairs(getElementsByType("player")) do
        local alertar = false
        for _, fid in ipairs(CFG.AVISO.facciones or {}) do
            if exports.factions:isPlayerInFaction(p, fid) then
                alertar = true
                break
            end
        end
        if alertar then
            outputChatBox("[CENTRAL] " .. (CFG.AVISO.chat or "Descarga sospechosa."), p, 255, 60, 60)
            notify(p, "info", "Central", CFG.AVISO.notify or CFG.AVISO.chat)
            setElementVisibleTo(data.blipAviso, p, true)
        end
    end
end

local function isTrailerHooked(data)
    if not isElement(data.camion) or not isElement(data.trailer) then
        return false
    end
    local towed = getVehicleTowedByVehicle(data.camion)
    return towed == data.trailer
end

tickMission = function()
    local now = getTickCount()
    for player, data in pairs(missions) do
        if not isElement(player) then
            failMission(player, nil)
        elseif getElementData(player, "muerto") == true then
            failMission(player, "Moriste, la misión se canceló.")
        elseif now >= data.deadline then
            failMission(player, "Se acabó el tiempo de la misión (30 min).")
        elseif data.phase == "hitch" or data.phase == "drive" then
            if not isElement(data.camion) or not isElement(data.trailer) then
                failMission(player, "Perdiste el camión o el remolque.")
            elseif data.phase == "hitch" and isTrailerHooked(data) then
                data.phase = "drive"
                notify(player, "ok", "Narcotráfico", "Remolque enganchado. Sigue la línea hasta el punto.")
                syncClient(player, {
                    phase = "drive",
                    dest = { CFG.ENTREGA.x, CFG.ENTREGA.y, CFG.ENTREGA.z },
                    deadline = data.deadline,
                })
            elseif (data.phase == "drive" or data.phase == "hitch") and not data.entregando then
                local veh = getPedOccupiedVehicle(player)
                if veh == data.camion and nearEntrega(data) then
                    entregarEnMarker(player)
                end
            end
        elseif data.phase == "carry" or data.phase == "wait" then
            if isPedInVehicle(player) then
                local x, y, z
                if isElement(data.camion) then
                    x, y, z = getExitPos(data.camion)
                else
                    x, y, z = getElementPosition(player)
                end
                forceOutOfVehicle(player, x, y, z)
            end
            local x, y, z = getElementPosition(player)
            local dist = getDistanceBetweenPoints3D(x, y, z, CFG.DESCARGA.x, CFG.DESCARGA.y, CFG.DESCARGA.z)
            local inside = dist <= (CFG.DESCARGA.radio or 3.2)
            if inside then
                if data.phase ~= "wait" then
                    data.phase = "wait"
                    data.waitStart = now
                    startProgress(player, CFG.DESCARGA.espera, "Entrega de rol", CFG.AVISO.entorno)
                    notify(player, "info", "Narcotráfico", "No te alejes del marker durante 5 minutos.")
                    syncClient(player, {
                        phase = "wait",
                        dest = { CFG.DESCARGA.x, CFG.DESCARGA.y, CFG.DESCARGA.z },
                        deadline = data.deadline,
                        waitStart = data.waitStart,
                        waitMs = CFG.DESCARGA.espera,
                    })
                elseif now - (data.waitStart or now) >= CFG.DESCARGA.espera then
                    completeMission(player)
                end
            else
                if data.phase == "wait" and CFG.DESCARGA.reset_si_sale then
                    data.phase = "carry"
                    data.waitStart = nil
                    stopProgress(player)
                    notify(player, "error", "Narcotráfico", "Te alejaste del marker, el rol se reinició.")
                    syncClient(player, {
                        phase = "carry",
                        dest = { CFG.DESCARGA.x, CFG.DESCARGA.y, CFG.DESCARGA.z },
                        deadline = data.deadline,
                    })
                end
            end
        end
    end
end

local function startMission(player)
    if missions[player] then
        notify(player, "error", "Narcotráfico", "Ya tienes una misión activa.")
        return
    end
    if not nearStart(player) then
        notify(player, "error", "Narcotráfico", "Debes estar en el punto de inicio.")
        return
    end
    if isPedInVehicle(player) then
        notify(player, "error", "Narcotráfico", "Baja del vehículo para aceptar.")
        return
    end
    local cd = cooldownUntil[player]
    if cd and getTickCount() < cd then
        local left = math.ceil((cd - getTickCount()) / 60000)
        notify(player, "error", "Narcotráfico", "Debes esperar " .. left .. " min para otra misión.")
        return
    end

    local need = CFG.MIEMBROS.minimo or 0
    local have = countNearbyMembers(player)
    if have < need then
        notify(player, "error", "Narcotráfico", "Necesitas " .. need .. " miembros al lado. Ahora hay " .. have .. ".")
        return
    end

    local c = CFG.CAMION
    local t = CFG.TRAILER
    local camion = createVehicle(c.modelo, c.x, c.y, c.z, 0, 0, c.rot or 0)
    local trailer = createVehicle(t.modelo, t.x, t.y, t.z, 0, 0, t.rot or 0)
    if not camion or not trailer then
        destroyIf(camion)
        destroyIf(trailer)
        notify(player, "error", "Narcotráfico", "No se pudo crear el camión.")
        return
    end

    setVehicleColor(camion, c.color[1], c.color[2], c.color[3], c.color[1], c.color[2], c.color[3])
    setVehicleColor(trailer, t.color[1], t.color[2], t.color[3], t.color[1], t.color[2], t.color[3])
    setVehicleEngineState(camion, true)
    setVehicleLocked(camion, false)
    setElementData(camion, "narco:owner", player)
    setElementData(trailer, "narco:owner", player)
    setElementData(camion, "fuel", 100)

    local blip = createBlip(CFG.ENTREGA.x, CFG.ENTREGA.y, CFG.ENTREGA.z, 41, 2, 255, 180, 40, 255, 0, 99999, player)
    local mEnt = createMarker(CFG.ENTREGA.x, CFG.ENTREGA.y, CFG.ENTREGA.z - 1, "cylinder", CFG.ENTREGA.radio or 8, CFG.ENTREGA.color[1], CFG.ENTREGA.color[2], CFG.ENTREGA.color[3], CFG.ENTREGA.color[4], player)
    local mDes = createMarker(CFG.DESCARGA.x, CFG.DESCARGA.y, CFG.DESCARGA.z - 1, "cylinder", CFG.DESCARGA.radio or 3.2, CFG.DESCARGA.color[1], CFG.DESCARGA.color[2], CFG.DESCARGA.color[3], CFG.DESCARGA.color[4], player)

    addEventHandler("onMarkerHit", mEnt, function(el, matching)
        if not matching then
            return
        end
        local hitPlayer
        if getElementType(el) == "player" then
            hitPlayer = el
        elseif getElementType(el) == "vehicle" then
            hitPlayer = getVehicleOccupant(el, 0)
            if not hitPlayer then
                for p, d in pairs(missions) do
                    if d.camion == el or d.trailer == el then
                        hitPlayer = p
                        break
                    end
                end
            end
        end
        if hitPlayer ~= player then
            return
        end
        local data = missions[player]
        if not data or data.entregando then
            return
        end
        if getPedOccupiedVehicle(player) ~= data.camion then
            return
        end
        entregarEnMarker(player)
    end)

    missions[player] = {
        owner = player,
        camion = camion,
        trailer = trailer,
        blipDestino = blip,
        markerEntrega = mEnt,
        markerDescarga = mDes,
        phase = "hitch",
        deadline = getTickCount() + (CFG.TIEMPOS.mision or 1800000),
        avisoEnviado = false,
    }
    activePlayers[player] = true
    syncMissionTick()

    notify(player, "ok", "Narcotráfico", "Engancha el remolque al camión y sigue la guía.")
    syncClient(player, {
        phase = "hitch",
        trailer = trailer,
        dest = { t.x, t.y, t.z },
        deadline = missions[player].deadline,
    })
end

addEvent("narco:pedirPanel", true)
addEventHandler("narco:pedirPanel", root, function()
    local player = client
    if not nearStart(player) then
        return
    end
    triggerClientEvent(player, "narco:panel", player, true, {
        nearby = countNearbyMembers(player),
        need = CFG.MIEMBROS.minimo or 0,
    })
end)

addEvent("narco:cerrar", true)
addEventHandler("narco:cerrar", root, function()
    triggerClientEvent(client, "narco:panel", client, false)
end)

addEvent("narco:aceptar", true)
addEventHandler("narco:aceptar", root, function()
    local player = client
    triggerClientEvent(player, "narco:panel", player, false)
    startMission(player)
end)

addEventHandler("onMarkerHit", markerInicio, function(el, matching)
    if not matching or getElementType(el) ~= "player" or isPedInVehicle(el) or missions[el] then
        return
    end
    triggerClientEvent(el, "narco:panel", el, true, {
        nearby = countNearbyMembers(el),
        need = CFG.MIEMBROS.minimo or 0,
    })
end)

addCommandHandler(CFG.COMANDO, function(player)
    if not nearStart(player) then
        notify(player, "error", "Narcotráfico", "Ve al punto de inicio para abrir el panel.")
        return
    end
    triggerClientEvent(player, "narco:panel", player, true, {
        nearby = countNearbyMembers(player),
        need = CFG.MIEMBROS.minimo or 0,
    })
end)

addEventHandler("onVehicleStartEnter", root, function(player, seat)
    if getElementData(player, "narco:caja") == true then
        cancelEvent()
        notify(player, "error", "Narcotráfico", "Primero entrega la caja.")
        return
    end
    local owner = getElementData(source, "narco:owner")
    if owner and owner ~= player then
        cancelEvent()
        notify(player, "error", "Narcotráfico", "Ese camión es de otra misión.")
    end
end)

addEventHandler("onTrailerAttach", root, function(truck)
    local trailer = source
    if getVehicleType(source) ~= "Trailer" then
        trailer, truck = truck, source
    end
    for player, data in pairs(missions) do
        if data.trailer == trailer and data.camion == truck and data.phase == "hitch" then
            data.phase = "drive"
            notify(player, "ok", "Narcotráfico", "Remolque enganchado. Sigue la línea hasta el punto.")
            syncClient(player, {
                phase = "drive",
                dest = { CFG.ENTREGA.x, CFG.ENTREGA.y, CFG.ENTREGA.z },
                deadline = data.deadline,
            })
        end
    end
end)

addEventHandler("onTrailerDetach", root, function(truck)
    local trailer = source
    if getVehicleType(source) ~= "Trailer" then
        trailer, truck = truck, source
    end
    for player, data in pairs(missions) do
        if data.trailer == trailer and data.phase == "drive" then
            data.phase = "hitch"
            notify(player, "error", "Narcotráfico", "Se soltó el remolque. Vuelve a engancharlo.")
            syncClient(player, {
                phase = "hitch",
                trailer = trailer,
                dest = { CFG.TRAILER.x, CFG.TRAILER.y, CFG.TRAILER.z },
                deadline = data.deadline,
            })
        end
    end
end)

addEventHandler("onPlayerQuit", root, function()
    if missions[source] then
        failMission(source, nil)
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if missions[source] then
        failMission(source, "Moriste, la misión se canceló.")
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player in pairs(missions) do
        failMission(player, nil)
    end
end)
