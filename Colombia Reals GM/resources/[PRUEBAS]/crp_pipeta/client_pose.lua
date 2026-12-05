--[[
  Pose brazo abajo. Solo engancha onClientPedsProcessed si hace falta.
]]

local DATA_KEY = "crp_pipeta:active"

local BONES = {
    torso = 21,
    shoulder = 22,
    elbow = 23,
    wrist = 24,
}

local POSE_CARRY = {
    [21] = { -6, -8, 0 },
    [22] = { -35, -10, 12 },
    [23] = { -18, 0, 8 },
    [24] = { 0, 0, 10 },
}

local APUNTAR_KEY = "apuntar:dedo"
local active = false
local baseRot = nil
local poseHandlerAttached = false

-- Remotos con pipeta (evita getElementsByType + getElementData cada frame)
local carriers = {} -- [player] = true
local carrierCount = 0

local function isPointingFinger(ped)
    return isElement(ped) and getElementData(ped, APUNTAR_KEY) == true
end

local function setCarrier(player, on)
    if not isElement(player) or player == localPlayer then
        return
    end
    if on then
        if not carriers[player] then
            carriers[player] = true
            carrierCount = carrierCount + 1
        end
    else
        if carriers[player] then
            carriers[player] = nil
            carrierCount = math.max(0, carrierCount - 1)
        end
    end
end

local function readBaseRot(ped)
    local rot = {}
    for _, bone in pairs(BONES) do
        local rx, ry, rz = getElementBoneRotation(ped, bone)
        rot[bone] = { rx or 0, ry or 0, rz or 0 }
    end
    return rot
end

local function applyCarryPoseToPed(ped, rotBase)
    if not isElement(ped) then
        return
    end
    if not rotBase then
        rotBase = readBaseRot(ped)
    end
    for bone, off in pairs(POSE_CARRY) do
        local b = rotBase[bone]
        if b then
            setElementBoneRotation(ped, bone, b[1] + off[1], b[2] + off[2], b[3] + off[3])
        end
    end
    updateElementRpHAnim(ped)
end

local function restoreBaseRot()
    if not baseRot then
        return
    end
    for bone, r in pairs(baseRot) do
        setElementBoneRotation(localPlayer, bone, r[1], r[2], r[3])
    end
    updateElementRpHAnim(localPlayer)
end

local function onPedsProcessed()
    if active and not isPointingFinger(localPlayer) then
        if not baseRot then
            baseRot = readBaseRot(localPlayer)
        end
        applyCarryPoseToPed(localPlayer, baseRot)
    end

    if carrierCount > 0 then
        for player in pairs(carriers) do
            if not isElement(player) or getElementData(player, DATA_KEY) ~= true then
                setCarrier(player, false)
            elseif isElementStreamedIn(player) and not isPointingFinger(player) then
                applyCarryPoseToPed(player, readBaseRot(player))
            end
        end
    end
end

local function syncPoseHandler()
    local need = active or carrierCount > 0
    if need and not poseHandlerAttached then
        addEventHandler("onClientPedsProcessed", root, onPedsProcessed, false, "high+40")
        poseHandlerAttached = true
    elseif not need and poseHandlerAttached then
        removeEventHandler("onClientPedsProcessed", root, onPedsProcessed)
        poseHandlerAttached = false
    end
end

local function setLocalActive(enabled)
    enabled = not not enabled
    if active == enabled then
        syncPoseHandler()
        return
    end
    active = enabled
    if active then
        baseRot = nil
    else
        restoreBaseRot()
        baseRot = nil
    end
    syncPoseHandler()
end

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= DATA_KEY then
        return
    end
    if getElementType(source) ~= "player" then
        return
    end
    if source == localPlayer then
        setLocalActive(getElementData(localPlayer, DATA_KEY) == true)
    else
        setCarrier(source, getElementData(source, DATA_KEY) == true and isElementStreamedIn(source))
        syncPoseHandler()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    setLocalActive(getElementData(localPlayer, DATA_KEY) == true)
    for _, player in ipairs(getElementsByType("player", root, true)) do
        if player ~= localPlayer and getElementData(player, DATA_KEY) == true then
            setCarrier(player, true)
        end
    end
    syncPoseHandler()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if poseHandlerAttached then
        removeEventHandler("onClientPedsProcessed", root, onPedsProcessed)
        poseHandlerAttached = false
    end
    setLocalActive(false)
    carriers = {}
    carrierCount = 0
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) == "player" and source ~= localPlayer and getElementData(source, DATA_KEY) == true then
        setCarrier(source, true)
        syncPoseHandler()
    end
end)

addEventHandler("onClientElementStreamOut", root, function()
    if getElementType(source) == "player" then
        setCarrier(source, false)
        syncPoseHandler()
    end
end)

addEventHandler("onClientPlayerQuit", root, function()
    setCarrier(source, false)
    syncPoseHandler()
end)
