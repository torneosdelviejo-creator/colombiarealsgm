--[[ Invitaciones y rol del target. No depende de panel-interactivo. ]]

local function isDutyTrue(value)
    return value == true or value == 1 or value == "1" or value == "true"
end

local function isPlayerInFactionServer(player, factionID)
    if not isElement(player) then
        return false
    end
    local ok, result = pcall(function()
        return exports.factions:isPlayerInFaction(player, factionID)
    end)
    return ok and result == true
end

local function distanceBetween(a, b)
    if not (isElement(a) and isElement(b)) then
        return 9999
    end
    local ax, ay, az = getElementPosition(a)
    local bx, by, bz = getElementPosition(b)
    return getDistanceBetweenPoints3D(ax, ay, az, bx, by, bz)
end

local function sendRoleState(player)
    if not isElement(player) then
        return
    end
    local medicDuty = isPlayerInFactionServer(player, 2) and isDutyTrue(getElementData(player, "dutyS"))
    local mechanicDuty = isPlayerInFactionServer(player, 3) and isDutyTrue(getElementData(player, "dutym"))
    local canInvite = false
    local ok, playerFactions = pcall(function()
        return exports.factions:getPlayerFactions(player)
    end)
    playerFactions = (ok and playerFactions) or {}
    for _, factionID in ipairs(playerFactions) do
        factionID = tonumber(factionID)
        if factionID and exports.factions:isPlayerInFaction(player, factionID, 1) then
            canInvite = true
            break
        end
    end
    if getElementData(player, "account:gmduty") or exports.players:getOption(player, "staffduty") then
        canInvite = true
    end
    triggerClientEvent(player, "crp_target:roleState", player, medicDuty, mechanicDuty, canInvite)
end

local function invitableFactions(player)
    local results = {}
    local isAdmin = getElementData(player, "account:gmduty") or exports.players:getOption(player, "staffduty")
    local ok, playerFactions = pcall(function()
        return exports.factions:getPlayerFactions(player)
    end)
    playerFactions = (ok and playerFactions) or {}
    for _, factionID in ipairs(playerFactions) do
        factionID = tonumber(factionID)
        if factionID then
            local canHere = exports.factions:isPlayerInFaction(player, factionID, 1) or isAdmin
            if canHere then
                results[#results + 1] = {
                    id = factionID,
                    name = exports.factions:getFactionName(factionID) or ("Faccion " .. tostring(factionID)),
                }
            end
        end
    end
    return results
end

addEvent("crp_target:requestRoleState", true)
addEventHandler("crp_target:requestRoleState", root, function()
    if client ~= source then
        return
    end
    sendRoleState(client)
end)

addEvent("crp_target:requestInviteOptions", true)
addEventHandler("crp_target:requestInviteOptions", root, function(target)
    local player = client
    if client ~= source or not isElement(player) then
        return
    end
    if not isElement(target) or getElementType(target) ~= "player" then
        outputChatBox("Objetivo inválido para invitación.", player, 255, 0, 0)
        return
    end
    if player == target then
        outputChatBox("No puedes invitarte a ti mismo.", player, 255, 0, 0)
        return
    end
    if distanceBetween(player, target) > 8 then
        outputChatBox("El jugador está demasiado lejos para invitar.", player, 255, 0, 0)
        return
    end
    local factions = invitableFactions(player)
    if #factions == 0 then
        outputChatBox("No tienes permisos de líder para invitar.", player, 255, 0, 0)
        return
    end
    triggerClientEvent(player, "crp_target:inviteOptions", player, target, factions)
end)

local carriedTargets = {}
local PRECIO_SUERO = 10000000

local function validPair(player, target)
    return isElement(player) and getElementType(player) == "player"
        and isElement(target) and getElementType(target) == "player"
end

local function runCommandOn(player, commandName, target)
    local pid = getElementData(target, "playerid")
    if not pid then
        return false
    end
    return executeCommandHandler(commandName, player, tostring(pid)) == true
end

local function actionFacturar(player, target)
    if player == target then
        outputChatBox("No puedes facturarte a ti mismo.", player, 255, 100, 100)
        return
    end
    if not isPlayerInFactionServer(player, 3) then
        outputChatBox("No eres mecánico.", player, 255, 0, 0)
        return
    end
    if not isDutyTrue(getElementData(player, "dutym")) then
        outputChatBox("Debes estar en servicio de mecánico.", player, 255, 0, 0)
        return
    end
    if distanceBetween(player, target) > 5 then
        outputChatBox("No hay jugadores cerca (5m).", player, 255, 0, 0)
        return
    end
    local targetID = getElementData(target, "playerid")
    if not targetID then
        outputChatBox("No se pudo obtener la ID del jugador objetivo.", player, 255, 0, 0)
        return
    end
    triggerClientEvent(player, "abrirPanelFacturaMecanico", player, tostring(targetID))
end

local function placeBehindTarget(player, target)
    local x, y, z = getElementPosition(target)
    local rot = getPedRotation(target)
    local dist = 0.75
    local bx = x - dist * math.sin(math.rad(-rot))
    local by = y - dist * math.cos(math.rad(-rot))
    setElementInterior(player, getElementInterior(target))
    setElementDimension(player, getElementDimension(target))
    setElementPosition(player, bx, by, z)
    setElementRotation(player, 0, 0, rot)
    setPedRotation(player, rot)
end

local function isPlayerDown(ped)
    return isElement(ped) and (getElementData(ped, "muerto") == true or isPedDead(ped))
end

local function placeBesideBody(player, target)
    local tx, ty, tz = getElementPosition(target)
    local px, py = getElementPosition(player)
    local dx, dy = px - tx, py - ty
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.05 then
        local rot = getPedRotation(target)
        dx = -math.sin(math.rad(-rot))
        dy = -math.cos(math.rad(-rot))
        len = 1
    end
    dx, dy = dx / len, dy / len
    local dist = 0.7
    local bx, by = tx + dx * dist, ty + dy * dist
    setElementInterior(player, getElementInterior(target))
    setElementDimension(player, getElementDimension(target))
    setElementVelocity(player, 0, 0, 0)
    setElementPosition(player, bx, by, tz)
    local face = -math.deg(math.atan2(tx - bx, ty - by))
    setElementRotation(player, 0, 0, face)
    setPedRotation(player, face)
end

local cacheoLoop = {}

local function stopCacheoLoop(player)
    local state = cacheoLoop[player]
    if not state then
        return
    end
    if isTimer(state.timer) then
        killTimer(state.timer)
    end
    cacheoLoop[player] = nil
    if isElement(player) then
        removeElementData(player, "crp_cacheo:plant")
    end
    if isElement(player) and not isPlayerDown(player) then
        setElementFrozen(player, false)
        setPedAnimation(player)
    end
end

local function playCacheoLoop(player)
    if not isElement(player) or isPlayerDown(player) then
        return
    end
    setPedAnimation(player, "BOMBER", "BOM_Plant", -1, true, false, false, false)
end

local function startCacheoLoop(player)
    local prev = cacheoLoop[player]
    if prev and isTimer(prev.timer) then
        killTimer(prev.timer)
    end
    setElementFrozen(player, false)
    setElementData(player, "crp_cacheo:plant", true, true)
    playCacheoLoop(player)
    cacheoLoop[player] = {}
end

local function cacheoKeyRows(target)
    local list = {}
    if not exports.items or not exports.items.get then
        return list
    end
    for _, row in pairs(exports.items:get(target) or {}) do
        if type(row) == "table" then
            local id = tonumber(row.item)
            if id == 1 or id == 2 then
                list[#list + 1] = {
                    item = id,
                    value = row.value,
                    name = row.name,
                    value2 = row.value2,
                    index = tonumber(row.index),
                }
            end
        end
    end
    return list
end

local function pushCacheoKeys(player, target)
    local inv = getResourceFromName("crp_inventory")
    if not inv or getResourceState(inv) ~= "running" then
        return
    end
    triggerClientEvent(player, "crp_inventory:cacheoKeyBank", getResourceRootElement(inv), cacheoKeyRows(target))
end

local function openCacheo(player, target)
    if not isElement(player) or not isElement(target) then
        return
    end
    triggerEvent("crp_inventory:cacheoRoleOpen", player, target)
    local inv = getResourceFromName("crp_inventory")
    if inv and getResourceState(inv) == "running" and exports.items and exports.items.get then
        triggerClientEvent(player, "inventory->show_target_items", getResourceRootElement(inv), target, exports.items:get(target), getPlayerMoney(target))
        pushCacheoKeys(player, target)
    end
end

local function actionCachear(player, target)
    if player == target then
        outputChatBox("No puedes cachearte a ti mismo.", player, 255, 100, 100)
        return
    end
    local dead = isPlayerDown(target)
    if not dead and getElementData(target, "apontar") ~= true and getElementData(player, "account:gmduty") ~= true then
        outputChatBox("Debe tener las manos en la nuca para cachearlo.", player, 255, 180, 80)
        return
    end
    local vehicle = getPedOccupiedVehicle(player)
    local vehicle2 = getPedOccupiedVehicle(target)
    local sameVehicle = vehicle and vehicle2 and vehicle == vehicle2
    if not (distanceBetween(player, target) < 2.5 or sameVehicle) then
        outputChatBox("Estás demasiado lejos del jugador.", player, 255, 255, 255)
        return
    end
    if dead and not vehicle and not vehicle2 then
        placeBesideBody(player, target)
        startCacheoLoop(player)
        openCacheo(player, target)
        return
    end
    if not vehicle and not vehicle2 then
        placeBehindTarget(player, target)
        local animRes = getResourceFromName("crp_animations")
        if animRes and getResourceState(animRes) == "running" then
            exports.crp_animations:playPanelAnim(player, "revistando")
        end
    end
    openCacheo(player, target)
end

local function actionCargar(player, target)
    if player == target then
        return
    end
    if distanceBetween(player, target) > 6 then
        outputChatBox("Estás muy lejos del jugador.", player, 255, 0, 0)
        return
    end
    if not getElementData(target, "muerto") then
        outputChatBox("El jugador no está en estado para cargar.", player, 255, 0, 0)
        return
    end
    if not runCommandOn(player, "cargar", target) then
        outputChatBox("No se encontró el comando /cargar en el servidor.", player, 255, 0, 0)
        return
    end
    carriedTargets[player] = target
    setElementData(player, "panelInteractivo:isCarrying", true)
end

local function actionSoltar(player)
    local target = carriedTargets[player]
    if not isElement(target) then
        setElementData(player, "panelInteractivo:isCarrying", false)
        carriedTargets[player] = nil
        outputChatBox("No estás cargando a ningún jugador.", player, 255, 100, 100)
        return
    end
    if not runCommandOn(player, "soltar", target) then
        outputChatBox("No se encontró el comando /soltar en el servidor.", player, 255, 0, 0)
        return
    end
    carriedTargets[player] = nil
    setElementData(player, "panelInteractivo:isCarrying", false)
end

local function actionSuero(player, target)
    if player == target then
        outputChatBox("No puedes aplicarte suero a ti mismo.", player, 255, 0, 0)
        return
    end
    if not isPlayerInFactionServer(player, 2) then
        outputChatBox("No eres médico SURA.", player, 255, 0, 0)
        return
    end
    if not isDutyTrue(getElementData(player, "dutyS")) then
        outputChatBox("Debes estar en duty médico para aplicar suero.", player, 255, 0, 0)
        return
    end
    if distanceBetween(player, target) > 5 then
        outputChatBox("Estás demasiado lejos del paciente.", player, 255, 0, 0)
        return
    end
    if getElementData(target, "desmayoPorHambre") ~= true then
        outputChatBox("El jugador no está desmayado por hambre/sed.", player, 255, 0, 0)
        return
    end
    if not exports.players:takeMoney(target, PRECIO_SUERO) then
        outputChatBox("El paciente no tiene $" .. PRECIO_SUERO .. " para pagar el suero.", player, 255, 0, 0)
        outputChatBox("No tienes suficiente dinero para el suero.", target, 255, 0, 0)
        return
    end
    exports.players:giveMoney(player, PRECIO_SUERO)
    removeElementData(target, "desmayoPorHambre")
    removeElementData(target, "muerto")
    local x, y, z = getElementPosition(target)
    spawnPlayer(target, x, y, z, 0, getElementModel(target), getElementInterior(target), getElementDimension(target))
    setElementFrozen(target, false)
    toggleAllControls(target, true)
    setElementHealth(target, 50)
    setElementData(target, "hambre", 50)
    setElementData(target, "hunger", 50)
    setElementData(target, "sed", 50)
    setElementData(target, "sede", 50)
    triggerClientEvent(target, "onClientNoMuerto", target)
    outputChatBox("Has aplicado suero al paciente. Cobro: $" .. PRECIO_SUERO, player, 0, 255, 0)
    outputChatBox("Un médico te ha aplicado suero. Te has recuperado con la mitad de vida, comida y sed.", target, 0, 255, 0)
end

addEvent("crp_target:playerAction", true)
addEventHandler("crp_target:playerAction", root, function(optionId, target)
    local player = client
    if client ~= source or not isElement(player) then
        return
    end
    optionId = tostring(optionId or "")
    if optionId == "soltar" then
        actionSoltar(player)
        return
    end
    if not validPair(player, target) then
        return
    end
    if optionId == "dni" then
        if exports.items and exports.items.showDNI then
            exports.items:showDNI(player, target)
        end
    elseif optionId == "licencias" then
        if exports.GMCore and exports.GMCore.showLicenses then
            exports.GMCore:showLicenses(player, target)
        end
    elseif optionId == "esposar" then
        if exports.policia and exports.policia.toggleCuff then
            exports.policia:toggleCuff(player, target)
        end
    elseif optionId == "curar" then
        if exports.medico and exports.medico.healPlayer then
            exports.medico:healPlayer(player, target)
        end
    elseif optionId == "facturar" then
        actionFacturar(player, target)
    elseif optionId == "cachear" then
        actionCachear(player, target)
    elseif optionId == "cargar" then
        actionCargar(player, target)
    elseif optionId == "suero" then
        actionSuero(player, target)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    carriedTargets[source] = nil
    local prev = cacheoLoop[source]
    if prev and isTimer(prev.timer) then
        killTimer(prev.timer)
    end
    cacheoLoop[source] = nil
    if isElement(source) then
        removeElementData(source, "crp_cacheo:plant")
    end
end)

addEvent("crp_target:stopCacheoAnim", true)
addEventHandler("crp_target:stopCacheoAnim", root, function()
    local player = client or source
    if client and client ~= player then
        return
    end
    stopCacheoLoop(player)
end)

addEventHandler("onPlayerSpawn", root, function()
    setElementData(source, "panelInteractivo:isCarrying", false)
    carriedTargets[source] = nil
end)
