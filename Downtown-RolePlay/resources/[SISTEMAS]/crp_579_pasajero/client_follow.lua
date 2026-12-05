local CFG = PASAJERO579_CFG or {}
local DATA_KEY = "crp_579_pasajero:vehicle"
local OFFSET_KEY = "crp_579_pasajero:offset"
local COMPONENT = tostring(CFG.component or "chassis_hi")

local followActive = false

local function getOffsetData(player)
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

local function placePlayerOnChassis(player, vehicle)
    local off = getOffsetData(player)
    local ox = tonumber(off.x) or 0
    local oy = tonumber(off.y) or 0
    local oz = tonumber(off.z) or 0
    local component = tostring(off.component or COMPONENT)

    local x, y, z = pasajero579GetComponentSeatWorldPos(vehicle, component, ox, oy, oz)
    if not x then
        return false
    end

    setElementPosition(player, x, y, z, false)
    setElementInterior(player, getElementInterior(vehicle))
    setElementDimension(player, getElementDimension(vehicle))
    return true
end

local function updateFollow()
    local hasAny = false

    for _, player in ipairs(getElementsByType("player", root, true)) do
        local veh = getPasajeroVehicle(player)
        if veh then
            hasAny = true
            placePlayerOnChassis(player, veh)
        end
    end

    if not hasAny and followActive then
        stopPasajero579Follow()
    end
end

function startPasajero579Follow()
    if followActive then
        return
    end
    followActive = true
    updateFollow()
    addEventHandler("onClientPreRender", root, updateFollow)
end

function stopPasajero579Follow()
    if not followActive then
        return
    end
    followActive = false
    removeEventHandler("onClientPreRender", root, updateFollow)
end

local function refreshFollowState()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if getPasajeroVehicle(player) then
            startPasajero579Follow()
            return
        end
    end
    stopPasajero579Follow()
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key == DATA_KEY or key == OFFSET_KEY then
        refreshFollowState()
        setTimer(refreshFollowState, 80, 1)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" and getPasajeroVehicle(source) then
        startPasajero579Follow()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    refreshFollowState()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopPasajero579Follow()
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    refreshFollowState()
end)

addEventHandler("onClientPlayerQuit", root, function()
    setTimer(refreshFollowState, 50, 1)
end)
