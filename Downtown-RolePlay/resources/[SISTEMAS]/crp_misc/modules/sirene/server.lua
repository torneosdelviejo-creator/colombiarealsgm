local FACTION_POLICE = 1
local FACTION_ARMY = 13
local FACTION_MEDIC = 2

local allowedModels = {
    [427] = true,

    [490] = true,

    [523] = true,
    [528] = true,
    [596] = true,
    [597] = true,
    [598] = true,
    [601] = true,
    [416] = true,

    [407] = true,
    [544] = true,

}

local STROBE_RADIUS = 120

local function triggerNearby(element, eventName, ...)
    if not isElement(element) then
        return
    end
    local x, y, z = getElementPosition(element)
    local players = getElementsWithinRange(x, y, z, STROBE_RADIUS, "player")
    if players and #players > 0 then
        triggerClientEvent(players, eventName, element, ...)
    end
end

local function isInSirenFaction(player)
    return exports.factions:isPlayerInFaction(player, FACTION_POLICE)
        or exports.factions:isPlayerInFaction(player, FACTION_ARMY)
        or exports.factions:isPlayerInFaction(player, FACTION_MEDIC)
end

local function getSirenFactionLabel(player)
    if exports.factions:isPlayerInFaction(player, FACTION_POLICE) then
        return "POLICÍA"
    end
    if exports.factions:isPlayerInFaction(player, FACTION_ARMY) then
        return "EJÉRCITO"
    end
    if exports.factions:isPlayerInFaction(player, FACTION_MEDIC) then
        return "MEDICO"
    end
    return false
end

local function canUseSiren(player, silent)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end

    if not isInSirenFaction(player) then
        if not silent then
            outputChatBox("#ca5454[Sirenas]: #ffffffSolo Policía (facción 1) o Ejército (facción 13).", player, 255, 255, 255, true)
        end
        return false
    end

    local vehicle = getPedOccupiedVehicle(player)
    if not vehicle then
        if not silent then
            outputChatBox("#ca5454[Sirenas]: #ffffffDebes estar en un vehículo.", player, 255, 255, 255, true)
        end
        return false
    end

    if not allowedModels[getElementModel(vehicle)] then
        if not silent then
            outputChatBox("#ca5454[Sirenas]: #ffffffEste vehículo no tiene panel de sirenas.", player, 255, 255, 255, true)
        end
        return false
    end

    return vehicle
end

local function getPlayerVehicle(player)
    return canUseSiren(player, false)
end

local function getSoundPath(model, soundType)
    if soundType == 1 then
        if model == 416 or model == 419 then
            return "sound/ambulance.mp3"
        end
        if model == 407 or model == 544 then
            return "sound/siren2_fire.mp3"
        end
        return "sound/siren2.mp3"
    end

    if soundType == 2 then
        if model == 416 or model == 419 then
            return "sound/siren3_fire.mp3"
        end
        if model == 407 or model == 544 then
            return "sound/siren3_fire.mp3"
        end
        return "sound/siren3.mp3"
    end

    if soundType == 3 then
        return "sound/siren4.mp3"
    end

    if soundType == 4 then
        return "sound/sirenhorn.mp3"
    end

    return false
end

local function applyVehicleSirens(vehicle, mode)
    local modelID = getElementModel(vehicle)

    if modelID == 598 then
        addVehicleSirens(vehicle, 2, 2, false, true, true, true)
        setVehicleSirens(vehicle, 1, 0.4, -0.3, 1.05, 255, 0, 0, 198.9, 198.9)
        setVehicleSirens(vehicle, 2, -0.4, -0.3, 1.05, 0, 0, 255, 198.9, 198.9)
    elseif modelID == 596 then
        addVehicleSirens(vehicle, 2, 2, false, true, true, true)
        setVehicleSirens(vehicle, 1, 0.4, -0.25, 0.8, 255, 0, 0, 198.9, 198.9)
        setVehicleSirens(vehicle, 2, -0.4, -0.25, 0.8, 0, 0, 255, 198.9, 198.9)
    elseif modelID == 491 then
        addVehicleSirens(vehicle, 2, 2, false, true, true, true)
        setVehicleSirens(vehicle, 1, 0.4, -0.6, 0.8, 255, 0, 0, 198.9, 198.9)
        setVehicleSirens(vehicle, 2, -0.4, -0.6, 0.8, 0, 0, 255, 198.9, 198.9)
    elseif modelID == 599 then
        addVehicleSirens(vehicle, 2, 2, false, true, true, true)
        setVehicleSirens(vehicle, 1, 0.4, -0.1, 1.61, 255, 0, 0, 198.9, 198.9)
        setVehicleSirens(vehicle, 2, -0.4, -0.1, 1.61, 0, 0, 255, 198.9, 198.9)
    elseif modelID == 490 then
        addVehicleSirens(vehicle, 2, 2, false, true, true, true)
        setVehicleSirens(vehicle, 1, 0.4, -0.1, 1.1, 0, 0, 255, 198.9, 198.9)
        setVehicleSirens(vehicle, 2, -0.4, -0.1, 1.1, 255, 0, 0, 198.9, 198.9)
    end

    setVehicleSirensOn(vehicle, mode)
end

local strobeTimers = {}
local strobePhase = {}

local function resetVehicleLights(vehicle)
    if not isElement(vehicle) then
        return
    end

    setVehicleOverrideLights(vehicle, 1)
    setVehicleLightState(vehicle, 0, 0)
    setVehicleLightState(vehicle, 1, 0)
    setVehicleLightState(vehicle, 2, 0)
    setVehicleLightState(vehicle, 3, 0)
    setVehicleHeadLightColor(vehicle, 255, 255, 255)
end

local function stopServerStrobe(vehicle)
    if strobeTimers[vehicle] and isTimer(strobeTimers[vehicle]) then
        killTimer(strobeTimers[vehicle])
    end
    strobeTimers[vehicle] = nil
    strobePhase[vehicle] = nil
    resetVehicleLights(vehicle)
end

local function startServerStrobe(vehicle)
    if not isElement(vehicle) then
        return
    end

    stopServerStrobe(vehicle)
    setVehicleOverrideLights(vehicle, 2)
    strobePhase[vehicle] = 1

    setVehicleHeadLightColor(vehicle, 255, 35, 35)
    setVehicleLightState(vehicle, 0, 1)
    setVehicleLightState(vehicle, 1, 0)
    setVehicleLightState(vehicle, 2, 1)
    setVehicleLightState(vehicle, 3, 0)
    triggerNearby(vehicle, "anna_sirene:strobePhase", 1)

    strobeTimers[vehicle] = setTimer(function()
        if not isElement(vehicle) or getElementData(vehicle, "sirenActive") ~= true then
            stopServerStrobe(vehicle)
            return
        end

        strobePhase[vehicle] = strobePhase[vehicle] == 1 and 0 or 1

        if strobePhase[vehicle] == 1 then
            setVehicleHeadLightColor(vehicle, 255, 35, 35)
            setVehicleLightState(vehicle, 0, 1)
            setVehicleLightState(vehicle, 1, 0)
            setVehicleLightState(vehicle, 2, 1)
            setVehicleLightState(vehicle, 3, 0)
        else
            setVehicleHeadLightColor(vehicle, 35, 35, 255)
            setVehicleLightState(vehicle, 0, 0)
            setVehicleLightState(vehicle, 1, 1)
            setVehicleLightState(vehicle, 2, 0)
            setVehicleLightState(vehicle, 3, 1)
        end

        triggerNearby(vehicle, "anna_sirene:strobePhase", strobePhase[vehicle])
    end, 420, 0)
end

local function cleanupVehicleStrobe(vehicle)
    stopServerStrobe(vehicle)
end

addEventHandler("onVehicleExplode", root, cleanupVehicleStrobe)
addEventHandler("onElementDestroy", root, function()
    if getElementType(source) == "vehicle" then
        cleanupVehicleStrobe(source)
    end
end)

function playSoundServerOff()
    local player = client
    local vehicle = getPlayerVehicle(player)
    if not vehicle then
        return
    end

    triggerNearby(vehicle, "anna_sirene:stopSounds")
    exports.chat:me(player, "apaga el sonido de la sirena.")
end
addEvent("anna_sirene:playSoundOff", true)
addEventHandler("anna_sirene:playSoundOff", root, playSoundServerOff)

function playSoundServer(soundType)
    local player = client
    local vehicle = getPlayerVehicle(player)
    if not vehicle then
        return
    end

    local soundPath = getSoundPath(getElementModel(vehicle), soundType or 1)
    if not soundPath then
        return
    end

    triggerNearby(vehicle, "anna_sirene:playSound", soundPath, soundType)
    exports.chat:me(player, "pulsa un botón de la sirena.")
end
addEvent("anna_sirene:playSound", true)
addEventHandler("anna_sirene:playSound", root, playSoundServer)

function toggleSirens(mode)
    local player = client
    local vehicle = getPlayerVehicle(player)
    if not vehicle then
        return
    end

    applyVehicleSirens(vehicle, mode)
    setElementData(vehicle, "sirenActive", mode and true or false)

    if mode then
        startServerStrobe(vehicle)
        exports.chat:me(player, "enciende las luces de la sirena.")
    else
        stopServerStrobe(vehicle)
        exports.chat:me(player, "apaga las luces de la sirena.")
    end
end
addEvent("anna_sirene:toggleSirens", true)
addEventHandler("anna_sirene:toggleSirens", root, toggleSirens)

function openSirenPanel(player)
    if not isElement(player) then
        return false
    end

    if not canUseSiren(player, false) then
        return false
    end

    triggerClientEvent(player, "anna_sirene:togglePanel", player, true, getSirenFactionLabel(player))
    return true
end

function closeSirenPanel(player)
    if isElement(player) then
        triggerClientEvent(player, "anna_sirene:togglePanel", player, false)
    end
end

local function togglePanelForPlayer(player)
    if not isInSirenFaction(player) then
        outputChatBox("#ca5454[Sirenas]: #ffffffSolo Policía (facción 1) o Ejército (facción 13).", player, 255, 255, 255, true)
        triggerClientEvent(player, "anna_sirene:togglePanel", player, false)
        return
    end

    local label = getSirenFactionLabel(player) or ""
    if not canUseSiren(player, true) then
        triggerClientEvent(player, "anna_sirene:syncAccess", player, false, label, false)
        outputChatBox("#ca5454[Sirenas]: #ffffffDebes estar conduciendo un vehículo autorizado.", player, 255, 255, 255, true)
        return
    end

    triggerClientEvent(player, "anna_sirene:togglePanel", player, nil, label)
end

addCommandHandler("sonoras", togglePanelForPlayer)

addEvent("anna_sirene:requestToggle", true)
addEventHandler("anna_sirene:requestToggle", root, function()
    togglePanelForPlayer(client)
end)

addEvent("anna_sirene:requestAccess", true)
addEventHandler("anna_sirene:requestAccess", root, function(autoShow)
    local player = client
    local allowed = canUseSiren(player, true) and true or false
    local label = getSirenFactionLabel(player) or ""

    triggerClientEvent(player, "anna_sirene:syncAccess", player, allowed, label, autoShow == true)
end)
