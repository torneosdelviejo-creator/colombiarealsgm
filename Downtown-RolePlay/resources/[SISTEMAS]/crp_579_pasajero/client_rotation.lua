local CFG = PASAJERO579_CFG or {}
local DATA_KEY = "crp_579_pasajero:vehicle"
local OFFSET_KEY = "crp_579_pasajero:offset"
local COMPONENT = tostring(CFG.component or "chassis_hi")

local rotationActive = false

local function getPlayerOffsetData(player)
    local o = getElementData(player, OFFSET_KEY)
    if type(o) == "table" then
        return o
    end
    return CFG.manualOffset or {}
end

local function getPasajeroVehicle(player)
    local veh = getElementData(player, DATA_KEY)
    if isElement(veh) and getElementType(veh) == "vehicle" then
        return veh
    end
    return nil
end

local function getComponentWorldRz(vehicle, component)
    if type(getVehicleComponentRotation) == "function" then
        local _, _, rz = getVehicleComponentRotation(vehicle, component, "world")
        if rz then
            return rz
        end
    end
    local _, _, vrz = getElementRotation(vehicle)
    return vrz or 0
end

local function updatePasajeroRotations()
    local hasAny = false

    for _, player in ipairs(getElementsByType("player", root, true)) do
        local veh = getPasajeroVehicle(player)
        if veh then
            hasAny = true
            local off = getPlayerOffsetData(player)
            local component = tostring(off.component or COMPONENT)
            local vrz = getComponentWorldRz(veh, component)
            local offsetRz = pasajero579GetPlayerFaceRotation(CFG, off)
            setElementRotation(player, 0, 0, (vrz + offsetRz) % 360, "default", true)
        end
    end

    if not hasAny and rotationActive then
        stopPasajero579Rotation()
    end
end

function startPasajero579Rotation()
    if rotationActive then
        return
    end
    rotationActive = true
    updatePasajeroRotations()
    addEventHandler("onClientPreRender", root, updatePasajeroRotations)
end

function stopPasajero579Rotation()
    if not rotationActive then
        return
    end
    rotationActive = false
    removeEventHandler("onClientPreRender", root, updatePasajeroRotations)
end

local function refreshRotationState()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if getPasajeroVehicle(player) then
            startPasajero579Rotation()
            return
        end
    end
    stopPasajero579Rotation()
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key == DATA_KEY then
        refreshRotationState()
        setTimer(refreshRotationState, 120, 1)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    refreshRotationState()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopPasajero579Rotation()
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    refreshRotationState()
end)

addEventHandler("onClientPlayerQuit", root, function()
    setTimer(refreshRotationState, 50, 1)
end)
