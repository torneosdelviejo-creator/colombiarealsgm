--[[ Drone 501: coloca en el piso, entra al vehículo. 2 disparos + cooldown 5 min. ]]

local DRONE_MODEL = 501
local RANGE = 200
local SHOTS_TO_DOWN = 2
local CRASH_HP = 400
local COOLDOWN_MS = 5 * 60 * 1000
local DEPLOY_MS = 2800
local ALLOWED_FACTIONS = { [1] = true, [13] = true }
local CLOTHES_SLOTS = { 0, 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17 }
local sessions = {}
local lastShot = {}
local crashUntil = {}

local function notify(player, msg, kind)
    if not isElement(player) then return end
    local col = kind == "error" and {255, 70, 70} or {80, 220, 120}
    outputChatBox("[Drone] " .. msg, player, col[1], col[2], col[3])
end

local function cooldownKey(player)
    if exports.players and exports.players.getCharacterID then
        local id = exports.players:getCharacterID(player)
        if id then
            return "char:" .. tostring(id)
        end
    end
    return "el:" .. tostring(player)
end

local function remainingCooldown(player)
    local untilTick = crashUntil[cooldownKey(player)]
    if not untilTick then return 0 end
    local left = untilTick - getTickCount()
    if left <= 0 then
        crashUntil[cooldownKey(player)] = nil
        return 0
    end
    return left
end

local function setCrashCooldown(player)
    if not isElement(player) then return end
    crashUntil[cooldownKey(player)] = getTickCount() + COOLDOWN_MS
end

local function isAllowedFaction(player)
    if not exports.factions or not exports.factions.isPlayerInFaction then
        return false
    end
    for fac in pairs(ALLOWED_FACTIONS) do
        if exports.factions:isPlayerInFaction(player, fac) then
            return true
        end
    end
    return false
end

local function isGameMaster(player)
    if not isElement(player) then return false end
    if getElementData(player, "account:gmduty") == true then
        return true
    end
    return hasObjectPermissionTo(player, "command.modchat", false)
end

local function canUseDrone(player, gmTest)
    if gmTest and isGameMaster(player) then
        return true
    end
    return isAllowedFaction(player)
end

local function spawnOffset(player)
    local x, y, z = getElementPosition(player)
    local _, _, rz = getElementRotation(player)
    local rad = math.rad(rz or 0)
    return x - math.sin(rad) * 1.15, y + math.cos(rad) * 1.15, z + 0.08, rz
end

local function copyClothes(fromPed, toPed)
    if not isElement(fromPed) or not isElement(toPed) then return end
    for i = 1, #CLOTHES_SLOTS do
        local texture, model = getPedClothes(fromPed, CLOTHES_SLOTS[i])
        if texture then
            pcall(addPedClothes, toPed, texture, model, CLOTHES_SLOTS[i])
        end
    end
end

local function restorePlayer(player, s)
    if not isElement(player) or type(s) ~= "table" then return end
    if isPedInVehicle(player) then
        removePedFromVehicle(player)
    end
    setElementFrozen(player, false)
    setElementAlpha(player, 255)
    setPedAnimation(player, false)
    toggleControl(player, "enter_exit", true)
    setElementInterior(player, tonumber(s.int) or 0)
    setElementDimension(player, tonumber(s.dim) or 0)
    if s.x then
        setElementPosition(player, s.x, s.y, s.z + 0.05)
        setElementRotation(player, s.rx or 0, s.ry or 0, s.rz or 0)
    end
    setCameraTarget(player)
end

local function destroySessionElements(s)
    if not s then return end
    if isTimer(s.deployTimer) then
        killTimer(s.deployTimer)
    end
    if isElement(s.dummy) then
        destroyElement(s.dummy)
    end
    if isElement(s.veh) then
        destroyElement(s.veh)
    end
end

local function clearSession(player, crashed)
    local s = sessions[player]
    if not s then return end
    sessions[player] = nil

    if isElement(player) then
        restorePlayer(player, s)
        setElementData(player, "drone:active", false)
        setElementData(player, "drone:deploying", false)
        triggerClientEvent(player, "drone:stop", resourceRoot)
    end

    destroySessionElements(s)

    if isElement(player) then
        if crashed then
            if isAllowedFaction(player) then
                setCrashCooldown(player)
                notify(player, "El drone fue derribado. Volviste a tu posición. No puedes usar otro en 5 minutos.", "error")
            else
                notify(player, "El drone fue derribado. Volviste a tu posición.", "error")
            end
            if s.slot then
                pcall(function() exports.items:take(player, s.slot) end)
            end
        elseif not s.deploying then
            notify(player, "Recogiste el drone.", "ok")
        end
    end
end

function isUsingDrone(player)
    return sessions[player] ~= nil
end

function stopDrone(player, crashed)
    clearSession(player, crashed == true)
    return true
end

local function launchDrone(player)
    local s = sessions[player]
    if not s or not isElement(player) then return end
    if not isElement(s.veh) then
        sessions[player] = nil
        restorePlayer(player, s)
        notify(player, "No se pudo iniciar el drone.", "error")
        return
    end
    if getElementData(player, "muerto") then
        clearSession(player, false)
        return
    end

    local dummy = createPed(getElementModel(player), s.x, s.y, s.z, s.rz)
    if dummy then
        setElementInterior(dummy, s.int)
        setElementDimension(dummy, s.dim)
        copyClothes(player, dummy)
        setElementData(dummy, "drone:dummy", true)
        setElementData(dummy, "drone:owner", player)
        setPedAnimation(dummy, "CAMERA", "camstnd_lkabt", -1, true, false, false, true)
        setPedWeaponSlot(dummy, 0)
        s.dummy = dummy
    end

    setPedAnimation(player, false)
    setPedWeaponSlot(player, 0)
    toggleControl(player, "enter_exit", false)
    setElementFrozen(player, false)

    if not warpPedIntoVehicle(player, s.veh, 0) then
        notify(player, "No se pudo entrar al drone.", "error")
        clearSession(player, false)
        return
    end

    setElementAlpha(player, 0)
    setElementFrozen(s.veh, false)
    setVehicleEngineState(s.veh, true)
    s.deploying = false
    setElementData(player, "drone:deploying", false)
    setElementData(player, "drone:active", true)
    triggerClientEvent(player, "drone:start", resourceRoot, s.x, s.y, s.z, RANGE)
    notify(player, "Drone activo. W/S volar · N recoger · X hover. 2 disparos lo derriban.", "ok")
end

function useDrone(player, slot, gmTest)
    if not isElement(player) or getElementType(player) ~= "player" then return false end
    if exports.players and exports.players.isLoggedIn and not exports.players:isLoggedIn(player) then
        return false
    end
    if getElementData(player, "muerto") then
        notify(player, "No puedes usar el drone ahora.", "error")
        return false
    end
    if isPedInVehicle(player) then
        notify(player, "Baja del vehículo para lanzar el drone.", "error")
        return false
    end
    if sessions[player] then
        notify(player, "Ya tienes un drone en el aire. Pulsa N para recogerlo.", "error")
        return false
    end
    if not canUseDrone(player, gmTest == true) then
        notify(player, "Solo Policía y Ejército pueden usar el drone.", "error")
        return false
    end

    if isAllowedFaction(player) then
        local left = remainingCooldown(player)
        if left > 0 then
            local secs = math.ceil(left / 1000)
            local mins = math.floor(secs / 60)
            local rem = secs % 60
            notify(player, ("Debes esperar %d:%02d para usar otro drone (derribo)."):format(mins, rem), "error")
            return false
        end
    end

    local int = getElementInterior(player) or 0
    local dim = getElementDimension(player)
    local ox, oy, oz = getElementPosition(player)
    local rx, ry, rz = getElementRotation(player)
    local x, y, z, spawnRz = spawnOffset(player)

    local veh = createVehicle(DRONE_MODEL, x, y, z, 0, 0, spawnRz)
    if not veh then
        notify(player, "No se pudo crear el drone.", "error")
        return false
    end
    setElementInterior(veh, int)
    setElementDimension(veh, dim)
    setVehicleDamageProof(veh, false)
    setVehicleEngineState(veh, false)
    setElementHealth(veh, 1000)
    setElementFrozen(veh, true)
    setElementData(veh, "drone:owner", player)
    setElementData(veh, "drone", true)
    setElementData(veh, "fuel", 100)
    setElementData(veh, "drone:hits", 0)
    setVehicleLandingGearDown(veh, false)
    if setElementSyncer then
        pcall(setElementSyncer, veh, player)
    end

    setPedWeaponSlot(player, 0)
    setElementFrozen(player, true)
    setPedAnimation(player, "BOMBER", "BOM_Plant", DEPLOY_MS, false, false, false, false)
    setElementData(player, "drone:deploying", true)

    sessions[player] = {
        veh = veh,
        dummy = nil,
        x = ox, y = oy, z = oz,
        rx = rx, ry = ry, rz = rz,
        int = int, dim = dim,
        slot = tonumber(slot),
        hits = 0,
        deploying = true,
        deployTimer = nil,
    }

    sessions[player].deployTimer = setTimer(function()
        if isElement(player) then
            launchDrone(player)
        end
    end, DEPLOY_MS, 1)

    if exports.chat and exports.chat.me then
        exports.chat:me(player, "saca un drone y lo deja en el piso.")
    end
    notify(player, "Colocando el drone...", "ok")
    return true
end

addCommandHandler("drone", function(player)
    if not isElement(player) then return end
    if sessions[player] then
        if sessions[player].deploying then
            notify(player, "Espera a terminar de colocar el drone.", "error")
            return
        end
        clearSession(player, false)
        return
    end
    if not isGameMaster(player) and not isAllowedFaction(player) then
        notify(player, "Solo Policía, Ejército o GM en duty pueden usar /drone.", "error")
        return
    end
    useDrone(player, nil, isGameMaster(player))
end, false, false)

addEvent("drone:requestStop", true)
addEventHandler("drone:requestStop", root, function()
    local player = client
    if not isElement(player) then return end
    local s = sessions[player]
    if not s or s.deploying then return end
    clearSession(player, false)
end)

addEvent("drone:outOfRange", true)
addEventHandler("drone:outOfRange", root, function()
    local player = client
    if not sessions[player] then return end
    notify(player, "Señal perdida. Volviste a tu posición.", "error")
    clearSession(player, false)
end)

local function registerHit(veh)
    if not isElement(veh) or not getElementData(veh, "drone") then return end
    local owner = getElementData(veh, "drone:owner")
    local s = isElement(owner) and sessions[owner]
    if not s or s.deploying then return end
    s.hits = (s.hits or 0) + 1
    setElementData(veh, "drone:hits", s.hits)
    if s.hits >= SHOTS_TO_DOWN then
        clearSession(owner, true)
    end
end

addEvent("drone:shot", true)
addEventHandler("drone:shot", root, function(veh)
    local shooter = client
    if not isElement(shooter) or not isElement(veh) then return end
    if not getElementData(veh, "drone") then return end
    local now = getTickCount()
    if lastShot[shooter] and now - lastShot[shooter] < 180 then return end
    lastShot[shooter] = now
    registerHit(veh)
end)

addEventHandler("onVehicleDamage", root, function()
    if not getElementData(source, "drone") then return end
    local owner = getElementData(source, "drone:owner")
    local s = isElement(owner) and sessions[owner]
    if s and s.deploying then return end
    local hp = getElementHealth(source)
    if hp <= CRASH_HP then
        if isElement(owner) then
            clearSession(owner, true)
        end
    end
end)

addEventHandler("onVehicleExplode", root, function()
    if not getElementData(source, "drone") then return end
    local owner = getElementData(source, "drone:owner")
    if isElement(owner) then
        clearSession(owner, true)
    end
end)

addEventHandler("onPlayerWasted", root, function()
    if sessions[source] then
        clearSession(source, false)
    end
end)

addEventHandler("onPlayerQuit", root, function()
    lastShot[source] = nil
    if sessions[source] then
        clearSession(source, false)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player in pairs(sessions) do
        clearSession(player, false)
    end
end)

addEventHandler("onVehicleStartEnter", root, function(ped)
    if not getElementData(source, "drone") then return end
    local owner = getElementData(source, "drone:owner")
    if ped ~= owner then
        cancelEvent()
    end
end)

addEventHandler("onVehicleStartExit", root, function()
    if getElementData(source, "drone") then
        cancelEvent()
    end
end)
