local CFG = PASAJERO579_CFG or {}
local DATA_KEY = "crp_579_pasajero:vehicle"
local OFFSET_KEY = "crp_579_pasajero:offset"
local SEAT_KEY = "crp_579_pasajero:seat"

local bonesActive = false

local function isLeftSeatPlayer(player)
    local seat = tonumber(getElementData(player, SEAT_KEY))
    if seat == 2 then
        return true
    end
    local o = getElementData(player, OFFSET_KEY)
    if type(o) == "table" then
        local ox = tonumber(o.x)
        if ox and ox < 0 then
            return true
        end
        if tonumber(o.seat) == 2 then
            return true
        end
    end
    return false
end

local function getPassengerBonesForPlayer(player)
    if isLeftSeatPlayer(player) then
        if type(CFG.passengerBones2) == "table" and next(CFG.passengerBones2) then
            return CFG.passengerBones2
        end
        return pasajero579MirrorPassengerBones(CFG.passengerBones or {})
    end
    return CFG.passengerBones or {}
end

local function isPasajero(player)
    return isElement(player) and isElement(getElementData(player, DATA_KEY))
end

local function restoreCrpAnims(player)
    if not isElement(player) then
        return
    end

    setPedAnimation(player)

    local res = getResourceFromName("crp_anims_02")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.crp_anims_02:replaceAnimationsForPlayer(player)
        end)
    end
end

local function applyPassengerBones(player)
    local bones = getPassengerBonesForPlayer(player)
    if not isElement(player) or not next(bones) then
        return
    end

    setPedAnimation(player)

    for boneId, rot in pairs(bones) do
        setElementBoneRotation(player, boneId, rot[1], rot[2], rot[3])
    end
    updateElementRpHAnim(player)
end

local function preparePasajeroPlayer(player)
    if not isElement(player) then
        return
    end
    engineRestoreAnimation(player)
    setPedAnimation(player)
end

local function onPasajeroPedsProcessed()
    local hasAny = false

    for _, player in ipairs(getElementsByType("player", root, true)) do
        if isPasajero(player) then
            hasAny = true
            applyPassengerBones(player)
        end
    end

    if not hasAny and bonesActive then
        stopPasajero579Bones()
    end
end

function startPasajero579Bones()
    if bonesActive then
        return
    end
    bonesActive = true
    onPasajeroPedsProcessed()
    addEventHandler("onClientPedsProcessed", root, onPasajeroPedsProcessed, false, "high+45")
end

function stopPasajero579Bones()
    if not bonesActive then
        return
    end
    bonesActive = false
    removeEventHandler("onClientPedsProcessed", root, onPasajeroPedsProcessed)
end

local function refreshPlayerAnims(player)
    if isPasajero(player) then
        preparePasajeroPlayer(player)
    else
        restoreCrpAnims(player)
    end
end

local function refreshBonesState()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if isPasajero(player) then
            preparePasajeroPlayer(player)
            startPasajero579Bones()
            return
        end
    end
    stopPasajero579Bones()
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= DATA_KEY and key ~= SEAT_KEY and key ~= OFFSET_KEY then
        return
    end
    refreshPlayerAnims(source)
    setTimer(function()
        if isElement(source) then
            refreshPlayerAnims(source)
        end
        refreshBonesState()
    end, 120, 1)
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" and isPasajero(source) then
        preparePasajeroPlayer(source)
        startPasajero579Bones()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player", root, true)) do
        refreshPlayerAnims(player)
    end
    refreshBonesState()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopPasajero579Bones()
    restoreCrpAnims(localPlayer)
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    restoreCrpAnims(localPlayer)
    refreshBonesState()
end)

addEventHandler("onClientPlayerQuit", root, function()
    setTimer(refreshBonesState, 50, 1)
end)
