local CFG = PASAJERO_CFG or {}
local DATA_KEY = "crp_basurero_pasajero:vehicle"
local OFFSET_KEY = "crp_basurero_pasajero:offset"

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

local function updatePasajeroRotations()
    local hasAny = false

    for _, player in ipairs(getElementsByType("player", root, true)) do
        local veh = getPasajeroVehicle(player)
        if veh then
            hasAny = true
            local _, _, vrz = getElementRotation(veh)
            local offsetRz = pasajeroGetPlayerFaceRotation(CFG, getPlayerOffsetData(player))
            setElementRotation(player, 0, 0, (vrz + offsetRz) % 360, "default", true)
        end
    end

    if not hasAny and rotationActive then
        stopPasajeroRotation()
    end
end

function startPasajeroRotation()
    if rotationActive then
        return
    end
    rotationActive = true
    updatePasajeroRotations()
    addEventHandler("onClientPreRender", root, updatePasajeroRotations)
end

function stopPasajeroRotation()
    if not rotationActive then
        return
    end
    rotationActive = false
    removeEventHandler("onClientPreRender", root, updatePasajeroRotations)
end

local function refreshRotationState()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if getPasajeroVehicle(player) then
            startPasajeroRotation()
            return
        end
    end
    stopPasajeroRotation()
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
    stopPasajeroRotation()
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    refreshRotationState()
end)

addEventHandler("onClientPlayerQuit", root, function()
    setTimer(refreshRotationState, 50, 1)
end)
