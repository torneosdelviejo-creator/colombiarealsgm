local EVENT_TOGGLE_DOOR = "ventanas:toggleDoor"
local EVENT_SYNC_DOOR = "ventanas:syncDoor"
local EVENT_TOGGLE_WINDOW = "ventanas:toggleWindow"
local EVENT_SYNC_WINDOW = "ventanas:syncWindow"
local EVENT_ACTION_DENIED = "ventanas:actionDenied"

local VALID_WINDOWS = {
    [2] = true,
    [3] = true,
    [4] = true,
    [5] = true,
}

local function deny(player, message)
    if isElement(player) then
        triggerClientEvent(player, EVENT_ACTION_DENIED, resourceRoot, message or "Acción no permitida.")
    end
end

local function playerInVehicle(player, vehicle)
    return isElement(player) and isElement(vehicle) and getPedOccupiedVehicle(player) == vehicle
end

local function isDriver(player, vehicle)
    return playerInVehicle(player, vehicle) and getPedOccupiedVehicleSeat(player) == 0
end

--- Igual que vehicles_auxiliar/openDoor: aplica ratio sin comprobar soporte en servidor.
local function applyDoorRatio(vehicle, doorId, open)
    if not isElement(vehicle) then
        return false
    end
    doorId = tonumber(doorId)
    if doorId == nil or doorId < 0 or doorId > 5 then
        return false
    end
    setVehicleDoorOpenRatio(vehicle, doorId, open and 1 or 0, 0.5)
    return true
end

local function resolvePlayerVehicle(player)
    if not isElement(player) then
        return nil
    end
    return getPedOccupiedVehicle(player)
end

local function handleToggleDoor(player, _clientVehicle, doorId, open)
    doorId = tonumber(doorId)
    open = open == true

    if not isElement(player) then
        return false
    end

    local vehicle = resolvePlayerVehicle(player)
    if not vehicle then
        deny(player, "Debes estar dentro del vehículo.")
        return false
    end

    if Config.driverOnlyDoors and getPedOccupiedVehicleSeat(player) ~= 0 then
        deny(player, "Solo el conductor puede controlar puertas, capó y maletero.")
        return false
    end

    if doorId == nil or doorId < 0 or doorId > 5 then
        deny(player, "Puerta no válida.")
        return false
    end

    if not applyDoorRatio(vehicle, doorId, open) then
        deny(player, "No se pudo mover la puerta.")
        return false
    end

    triggerClientEvent(root, EVENT_SYNC_DOOR, resourceRoot, vehicle, doorId, open)
    return true
end

--- Igual que ventanas/server.lua anterior: validar ID y sincronizar a clientes.
--- isVehicleWindowOpen NO existe en servidor MTA.
local function handleToggleWindow(player, _clientVehicle, windowId, open)
    windowId = tonumber(windowId)
    open = open == true

    if not isElement(player) then
        return false
    end

    local vehicle = resolvePlayerVehicle(player)
    if not vehicle then
        deny(player, "Debes estar dentro del vehículo.")
        return false
    end

    if not Config.anyOccupantWindows and getPedOccupiedVehicleSeat(player) ~= 0 then
        deny(player, "Solo el conductor puede controlar las ventanas.")
        return false
    end

    if not VALID_WINDOWS[windowId] then
        deny(player, "Ventana no válida.")
        return false
    end

    triggerClientEvent(root, EVENT_SYNC_WINDOW, resourceRoot, vehicle, windowId, open)
    return true
end

addEvent(EVENT_TOGGLE_DOOR, true)
addEventHandler(EVENT_TOGGLE_DOOR, resourceRoot, function(vehicle, doorId, open)
    handleToggleDoor(client, vehicle, doorId, open)
end)

addEvent(EVENT_TOGGLE_WINDOW, true)
addEventHandler(EVENT_TOGGLE_WINDOW, resourceRoot, function(vehicle, windowId, open)
    handleToggleWindow(client, vehicle, windowId, open)
end)

addEvent("vehicleWindows:requestToggle", true)
addEventHandler("vehicleWindows:requestToggle", resourceRoot, function(vehicle, windowId, newState)
    handleToggleWindow(client, vehicle, windowId, newState == true)
end)

addEvent("moveThisShit", true)
addEventHandler("moveThisShit", root, function(doorId, position)
    local player = client
    if not isElement(player) then
        return
    end

    local open = (tonumber(position) or 0) >= 50
    handleToggleDoor(player, nil, doorId, open)
end)

local function isLocalizarRunning()
    local res = getResourceFromName("LocalizarPlayers")
    return res and getResourceState(res) == "running"
end

local function playerHasStaffAcl(player)
    if not isLocalizarRunning() then
        return false
    end
    return exports.LocalizarPlayers:playerHasStaffAcl(player) == true
end

local function isOnStaffDuty(player)
    if not isLocalizarRunning() then
        return false
    end
    return exports.LocalizarPlayers:isOnStaffDutyExport(player) == true
end

local function shouldShowStaffVehicleMenu(player)
    return playerHasStaffAcl(player) and isOnStaffDuty(player)
end

local function tryLocalizar(player)
    if not isLocalizarRunning() then
        return
    end
    local ok, msg = exports.LocalizarPlayers:canUseLocalizarExport(player)
    if ok then
        triggerClientEvent(player, "LocalizarPlayers:toggle", player)
    elseif msg and msg ~= "" then
        outputChatBox(msg, player, 255, 80, 80)
    end
end

addEvent("ventanas:f7Request", true)
addEventHandler("ventanas:f7Request", resourceRoot, function()
    local player = client
    if not isElement(player) then
        return
    end

    local vehicle = getPedOccupiedVehicle(player)
    if vehicle then
        if shouldShowStaffVehicleMenu(player) then
            triggerClientEvent(player, "ventanas:showStaffVehicleMenu", player)
        else
            triggerClientEvent(player, "ventanas:openPanel", player)
        end
        return
    end

    if playerHasStaffAcl(player) then
        tryLocalizar(player)
    end
end)

addEvent("ventanas:staffLocalizar", true)
addEventHandler("ventanas:staffLocalizar", resourceRoot, function()
    tryLocalizar(client)
end)
