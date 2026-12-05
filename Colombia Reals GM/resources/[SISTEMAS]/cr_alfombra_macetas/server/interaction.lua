AlfombraInteraction = AlfombraInteraction or {}

local pendingActions = {}

local MACETA_WEED_ACTIONS = {
    plantar = true,
    regar = true,
    cultivar = true,
}

local function ensureWeedWorkHours(player)
    if WeedWorkHours and WeedWorkHours.isActive and WeedWorkHours.isActive() then
        return true
    end
    AlfombraMacetas.notifyPlayer(
        player,
        "Maceta",
        (WeedWorkHours and WeedWorkHours.getDenyMessage()) or "Fuera del horario permitido.",
        "warning"
    )
    return false
end

local function actionDurationMs(optionId)
    optionId = tostring(optionId or ""):lower()
    if optionId == "plantar" then
        return math.max(1000, tonumber(Config.PlantActionDurationMs) or 15000)
    end
    if optionId == "regar" then
        return math.max(1000, tonumber(Config.WaterActionDurationMs) or 8000)
    end
    if optionId == "cultivar" then
        return math.max(1000, tonumber(Config.HarvestActionDurationMs) or 12000)
    end
    return math.max(1000, tonumber(Config.ActionDurationMs) or 10000)
end

local function walkTimeoutMs()
    return math.max(3000, tonumber(Config.ActionWalkTimeoutMs) or 12000)
end

local function actionSoundFile(optionId)
    optionId = tostring(optionId or ""):lower()
    if optionId == "plantar" then
        return Config.PlantSoundFile
    end
    if optionId == "cultivar" then
        return Config.HarvestSoundFile
    end
    if optionId == "regar" then
        return Config.WaterSoundFile
    end
    return nil
end

local function broadcastMacetaSound(maceta, soundFile)
    soundFile = tostring(soundFile or "")
    if soundFile == "" or not isElement(maceta) then
        return
    end
    local x, y, z = getElementPosition(maceta)
    local interior = getElementInterior(maceta)
    local dimension = getElementDimension(maceta)
    local radius = tonumber(Config.WaterSoundBroadcastRadius) or 30
    for _, p in ipairs(getElementsByType("player")) do
        if getElementInterior(p) == interior and getElementDimension(p) == dimension then
            local px, py, pz = getElementPosition(p)
            if getDistanceBetweenPoints3D(px, py, pz, x, y, z) <= radius then
                triggerClientEvent(p, "cr_alfombra_macetas:playMacetaSound", resourceRoot, soundFile, x, y, z, interior, dimension)
            end
        end
    end
end

local function makeToken(player)
    return tostring(getPlayerSerial(player)) .. ":" .. tostring(getTickCount()) .. ":" .. tostring(math.random(100000, 999999))
end

function AlfombraInteraction.isPlayerBusy(player)
    return isElement(player) and pendingActions[player] ~= nil
end

local function stopPlayerAction(player, notifyClient)
    local pending = pendingActions[player]
    if not pending then
        return
    end
    if isTimer(pending.timer) then
        killTimer(pending.timer)
    end
    if isTimer(pending.walkTimer) then
        killTimer(pending.walkTimer)
    end
    if isElement(pending.element) and pending.slotIndex then
        AlfombraMacetas.releaseSlot(pending.element, pending.slotIndex, player)
    end
    if isElement(pending.maceta) then
        MacetaPlant.releaseMaceta(pending.maceta, player)
    end
    pendingActions[player] = nil
    if isElement(player) then
        setElementFrozen(player, false)
        setPedAnimation(player)
        removeElementData(player, "cr_alfombra:busy")
        if notifyClient then
            triggerClientEvent(player, "cr_alfombra_macetas:cancelAction", player)
        end
    end
end

local function beginPlayerActionPhase(player, token)
    local pending = pendingActions[player]
    if not pending or pending.token ~= tostring(token or "") then
        return false, "invalid_token"
    end
    if pending.phase ~= "walking" then
        return false, "wrong_phase"
    end

    if isTimer(pending.walkTimer) then
        killTimer(pending.walkTimer)
        pending.walkTimer = nil
    end

    pending.phase = "working"
    local duration = actionDurationMs(pending.optionId)
    local label = pending.label

    local sx, sy, sz, rot
    local stand = pending.stand
    if stand then
        sx, sy, sz, rot = stand.sx, stand.sy, stand.sz, stand.rot
    elseif pending.maceta and MacetaPlant.getMacetaStandPosition then
        sx, sy, sz, rot = MacetaPlant.getMacetaStandPosition(pending.maceta, player)
    else
        sx, sy, sz, rot = getMacetaSlotStandPosition(pending.element, pending.slotIndex, player)
    end
    if sx then
        local px, py, pz = getElementPosition(player)
        if getDistanceBetweenPoints2D(px, py, sx, sy) > 0.12 then
            setElementPosition(player, sx, sy, pz, true)
        end
        setPedRotation(player, rot)
    end

    setElementFrozen(player, true)
    setPedAnimation(
        player,
        Config.ActionAnimBlock or "BOMBER",
        Config.ActionAnimName or "BOM_Plant_Loop",
        -1,
        true,
        false,
        false,
        false
    )

    triggerClientEvent(player, "cr_alfombra_macetas:beginAction", player, duration, label, pending.token)

    if isElement(pending.maceta) then
        local soundFile = actionSoundFile(pending.optionId)
        if soundFile then
            broadcastMacetaSound(pending.maceta, soundFile)
        end
    end

    pending.timer = setTimer(function()
        if not isElement(player) then
            return
        end
        AlfombraInteraction.finishAction(player, pending.token)
    end, duration + 250, 1)

    return true
end

local function preparePlayerAction(player, optionId, element, slotIndex, label, maceta)
    local token = makeToken(player)
    local sx, sy, sz, rot
    if isElement(maceta) and MacetaPlant.getMacetaStandPosition then
        sx, sy, sz, rot = MacetaPlant.getMacetaStandPosition(maceta, player)
    else
        sx, sy, sz, rot = getMacetaSlotStandPosition(element, slotIndex, player)
    end
    if not sx then
        return false, "bad_slot"
    end

    if getPedOccupiedVehicle(player) then
        AlfombraMacetas.notifyPlayer(player, "Alfombra", "Debes bajar del vehículo.", "warning")
        return false, "in_vehicle"
    end

    setElementData(player, "cr_alfombra:busy", true, false)

    pendingActions[player] = {
        token = token,
        optionId = optionId,
        element = element,
        maceta = maceta,
        slotIndex = slotIndex,
        label = label,
        phase = "walking",
        startedAt = getTickCount(),
        stand = { sx = sx, sy = sy, sz = sz, rot = rot },
    }

    triggerClientEvent(
        player,
        "cr_alfombra_macetas:walkToAction",
        player,
        sx, sy, sz, rot,
        token,
        actionDurationMs(optionId),
        label
    )

    pendingActions[player].walkTimer = setTimer(function()
        if not isElement(player) then
            return
        end
        local pending = pendingActions[player]
        if pending and pending.phase == "walking" and pending.token == token then
            local title = pending.maceta and "Maceta" or "Alfombra"
            AlfombraMacetas.notifyPlayer(player, title, "No llegaste a tiempo.", "warning")
            stopPlayerAction(player, true)
        end
    end, walkTimeoutMs() + 500, 1)

    return true, token
end

function AlfombraInteraction.finishAction(player, token)
    local pending = pendingActions[player]
    if not pending or pending.token ~= tostring(token or "") then
        return false, "invalid_token"
    end

    local optionId = pending.optionId
    local element = pending.element
    local slotIndex = pending.slotIndex
    local maceta = pending.maceta

    pendingActions[player] = nil
    if isTimer(pending.timer) then
        killTimer(pending.timer)
    end
    if isTimer(pending.walkTimer) then
        killTimer(pending.walkTimer)
    end

    if isElement(player) then
        setElementFrozen(player, false)
        setPedAnimation(player)
        removeElementData(player, "cr_alfombra:busy")
    end

    if not isElement(player) or not isElement(element or maceta) then
        if isElement(element) and slotIndex then
            AlfombraMacetas.releaseSlot(element, slotIndex, player)
        end
        if isElement(maceta) then
            MacetaPlant.releaseMaceta(maceta, player)
        end
        return false, "invalid"
    end

    local target = maceta or element
    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(target)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > (Config.MaxInteractDistance or 5) + 1.5 then
        if isElement(element) and slotIndex then
            AlfombraMacetas.releaseSlot(element, slotIndex, player)
        end
        if isElement(maceta) then
            MacetaPlant.releaseMaceta(maceta, player)
        end
        local title = maceta and "Maceta" or "Alfombra"
        AlfombraMacetas.notifyPlayer(player, title, "Te alejaste demasiado.", "warning")
        return false, "too_far"
    end

    if optionId == "plantar" and isElement(maceta) then
        MacetaPlant.releaseMaceta(maceta, player)
        return MacetaPlant.executePlantAction(player, maceta)
    end

    if optionId == "regar" and isElement(maceta) then
        MacetaPlant.releaseMaceta(maceta, player)
        return MacetaPlant.executeWaterAction(player, maceta)
    end

    if optionId == "cultivar" and isElement(maceta) then
        MacetaPlant.releaseMaceta(maceta, player)
        return MacetaPlant.executeHarvestAction(player, maceta)
    end

    return AlfombraMacetas.executeMacetaAction(player, optionId, element, slotIndex)
end

function AlfombraInteraction.requestAction(player, optionId, element)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "invalid_player"
    end
    if AlfombraInteraction.isPlayerBusy(player) then
        AlfombraMacetas.notifyPlayer(player, "Alfombra", "Ya estás realizando una acción.", "warning")
        return false, "busy"
    end

    optionId = tostring(optionId or ""):lower()
    if not isElement(element) then
        return false, "invalid_element"
    end

    registerAlfombraElement(element)

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(element)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > (Config.MaxInteractDistance or 5) then
        AlfombraMacetas.notifyPlayer(player, "Alfombra", "Estás demasiado lejos.", "warning")
        return false, "too_far"
    end

    if getPedOccupiedVehicle(player) then
        AlfombraMacetas.notifyPlayer(player, "Alfombra", "Debes bajar del vehículo.", "warning")
        return false, "in_vehicle"
    end

    local ok, reason, slotIndex, label = AlfombraMacetas.validateMacetaAction(player, optionId, element)
    if not ok then
        return false, reason
    end

    if not AlfombraMacetas.reserveSlot(element, slotIndex, player, optionId) then
        AlfombraMacetas.notifyPlayer(
            player,
            "Alfombra",
            "Otro jugador ya está usando ese punto de la alfombra.",
            "warning"
        )
        return false, "slot_busy"
    end

    local prepared, token = preparePlayerAction(player, optionId, element, slotIndex, label)
    if not prepared then
        AlfombraMacetas.releaseSlot(element, slotIndex, player)
        return false, token or "prepare_failed"
    end

    return true, token
end

function AlfombraInteraction.requestMacetaPlant(player, maceta)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "invalid_player"
    end
    if not ensureWeedWorkHours(player) then
        return false, "outside_hours"
    end
    if AlfombraInteraction.isPlayerBusy(player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Ya estás realizando una acción.", "warning")
        return false, "busy"
    end
    if not isElement(maceta) then
        return false, "invalid_element"
    end

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(maceta)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > (Config.MaxInteractDistance or 5) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Estás demasiado lejos.", "warning")
        return false, "too_far"
    end

    if getPedOccupiedVehicle(player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Debes bajar del vehículo.", "warning")
        return false, "in_vehicle"
    end

    local ok, reason, label = MacetaPlant.validatePlantAction(player, maceta)
    if not ok then
        return false, reason
    end

    if not MacetaPlant.reserveMaceta(maceta, player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Alguien ya está usando esta maceta.", "warning")
        return false, "maceta_busy"
    end

    local prepared, token = preparePlayerAction(player, "plantar", maceta, nil, label, maceta)
    if not prepared then
        MacetaPlant.releaseMaceta(maceta, player)
        return false, token or "prepare_failed"
    end

    return true, token
end

function AlfombraInteraction.requestMacetaWater(player, maceta)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "invalid_player"
    end
    if not ensureWeedWorkHours(player) then
        return false, "outside_hours"
    end
    if AlfombraInteraction.isPlayerBusy(player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Ya estás realizando una acción.", "warning")
        return false, "busy"
    end
    if not isElement(maceta) then
        return false, "invalid_element"
    end

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(maceta)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > (Config.MaxInteractDistance or 5) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Estás demasiado lejos.", "warning")
        return false, "too_far"
    end

    if getPedOccupiedVehicle(player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Debes bajar del vehículo.", "warning")
        return false, "in_vehicle"
    end

    local ok, reason, label = MacetaPlant.validateWaterAction(player, maceta)
    if not ok then
        return false, reason
    end

    if not MacetaPlant.reserveMaceta(maceta, player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Alguien ya está usando esta maceta.", "warning")
        return false, "maceta_busy"
    end

    local prepared, token = preparePlayerAction(player, "regar", maceta, nil, label, maceta)
    if not prepared then
        MacetaPlant.releaseMaceta(maceta, player)
        return false, token or "prepare_failed"
    end

    return true, token
end

function AlfombraInteraction.requestMacetaHarvest(player, maceta)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false, "invalid_player"
    end
    if not ensureWeedWorkHours(player) then
        return false, "outside_hours"
    end
    if AlfombraInteraction.isPlayerBusy(player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Ya estás realizando una acción.", "warning")
        return false, "busy"
    end
    if not isElement(maceta) then
        return false, "invalid_element"
    end

    local px, py, pz = getElementPosition(player)
    local ox, oy, oz = getElementPosition(maceta)
    if getDistanceBetweenPoints3D(px, py, pz, ox, oy, oz) > (Config.MaxInteractDistance or 5) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Estás demasiado lejos.", "warning")
        return false, "too_far"
    end

    if getPedOccupiedVehicle(player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Debes bajar del vehículo.", "warning")
        return false, "in_vehicle"
    end

    local ok, reason, label = MacetaPlant.validateHarvestAction(player, maceta)
    if not ok then
        return false, reason
    end

    if not MacetaPlant.reserveMaceta(maceta, player) then
        AlfombraMacetas.notifyPlayer(player, "Maceta", "Alguien ya está usando esta maceta.", "warning")
        return false, "maceta_busy"
    end

    local prepared, token = preparePlayerAction(player, "cultivar", maceta, nil, label, maceta)
    if not prepared then
        MacetaPlant.releaseMaceta(maceta, player)
        return false, token or "prepare_failed"
    end

    return true, token
end

addEvent("cr_alfombra_macetas:requestMacetaHarvest", true)
addEventHandler("cr_alfombra_macetas:requestMacetaHarvest", root, function(maceta)
    AlfombraInteraction.requestMacetaHarvest(client, maceta)
end)

addEvent("cr_alfombra_macetas:requestMacetaWater", true)
addEventHandler("cr_alfombra_macetas:requestMacetaWater", root, function(maceta)
    AlfombraInteraction.requestMacetaWater(client, maceta)
end)

addEvent("cr_alfombra_macetas:requestMacetaPlant", true)
addEventHandler("cr_alfombra_macetas:requestMacetaPlant", root, function(maceta)
    AlfombraInteraction.requestMacetaPlant(client, maceta)
end)

addEvent("cr_alfombra_macetas:requestAction", true)
addEventHandler("cr_alfombra_macetas:requestAction", root, function(optionId, element)
    AlfombraInteraction.requestAction(client, optionId, element)
end)

addEvent("cr_alfombra_macetas:arrivedAtAction", true)
addEventHandler("cr_alfombra_macetas:arrivedAtAction", root, function(token)
    local player = client
    if not beginPlayerActionPhase(player, token) then
        stopPlayerAction(player, true)
        AlfombraMacetas.notifyPlayer(player, "Alfombra", "No se pudo iniciar la acción. Intenta de nuevo.", "warning")
    end
end)

addEvent("cr_alfombra_macetas:completeAction", true)
addEventHandler("cr_alfombra_macetas:completeAction", root, function(token)
    AlfombraInteraction.finishAction(client, token)
end)

addEvent("cr_alfombra_macetas:abortAction", true)
addEventHandler("cr_alfombra_macetas:abortAction", root, function(token)
    local player = client
    local pending = pendingActions[player]
    if pending and pending.token == tostring(token or "") then
        stopPlayerAction(player, false)
        AlfombraMacetas.notifyPlayer(player, "Alfombra", "Acción cancelada.", "warning")
    end
end)

addEventHandler("onPlayerQuit", root, function()
    AlfombraMacetas.releaseAllSlotsForPlayer(source)
    MacetaPlant.releaseAllForPlayer(source)
    stopPlayerAction(source, false)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player in pairs(pendingActions) do
        stopPlayerAction(player, false)
    end
end)
