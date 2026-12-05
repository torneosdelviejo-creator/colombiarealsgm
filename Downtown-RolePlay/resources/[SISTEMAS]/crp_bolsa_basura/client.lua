local DATA_KEY = "crp_bolsa_basura:active"
local CFG = BOLSA_BASURA or {}
local TRASH_MODEL = tonumber(CFG.ModelId) or 1265
local TRASH_MODEL_ALT = tonumber(CFG.AltModelId) or 1440
local hiddenBags = {}

local BONES = {
    torso = 21,
    shoulder = 22,
    elbow = 23,
    wrist = 24,
}

-- Offsets sobre la rotacion base del ped (carry = brazo abajo)
local POSE_CARRY = {
    [21] = { -6, -8, 0 },
    [22] = { -35, -10, 12 },
    [23] = { -18, 0, 8 },
    [24] = { 0, 0, 10 },
}

local POSE_THROW = {
    [21] = { 8, -22, -4 },
    [22] = { 62, -18, -8 },
    [23] = { -52, 6, -12 },
    [24] = { 14, 0, -18 },
}

local active = false
local throwing = false
local syncBagPreRender -- idle-zero
local throwStart = 0
local throwDuration = 2200
local throwVehicle = nil
local baseRot = nil
local controlsBlocked = false
local remoteThrows = {}
local THROWING_KEY = "crp_bolsa_basura:throwing"
local APUNTAR_KEY = "apuntar:dedo"

local function isPointingFinger(ped)
    ped = ped or localPlayer
    return isElement(ped) and getElementData(ped, APUNTAR_KEY) == true
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function clamp01(t)
    if t < 0 then return 0 end
    if t > 1 then return 1 end
    return t
end

local function readBaseRot()
    baseRot = {}
    for _, bone in pairs(BONES) do
        local rx, ry, rz = getElementBoneRotation(localPlayer, bone)
        baseRot[bone] = { rx or 0, ry or 0, rz or 0 }
    end
end

local function restoreBaseRot()
    if not baseRot then
        return
    end
    for bone, r in pairs(baseRot) do
        setElementBoneRotation(localPlayer, bone, r[1], r[2], r[3])
    end
end

local function getTruckRearPoint(vehicle)
    if not isElement(vehicle) then
        return nil
    end
    local vx, vy, vz = getElementPosition(vehicle)
    local _, _, rz = getElementRotation(vehicle)
    local rad = math.rad(rz)
    local fx, fy = -math.sin(rad), math.cos(rad)
    return vx - fx * 3.4, vy - fy * 3.4, vz + 0.55
end

local function faceToward(x, y, ped)
    ped = ped or localPlayer
    if not isElement(ped) then
        return
    end
    local px, py = getElementPosition(ped)
    local rz = -math.deg(math.atan2(x - px, y - py))
    if rz < 0 then
        rz = rz + 360
    end
    setPedRotation(ped, rz)
end

local function stopRemoteThrow(thrower)
    if not isElement(thrower) or thrower == localPlayer then
        return
    end
    remoteThrows[thrower] = nil
    setPedAnimation(thrower, false)
    syncBagPreRender()
end

local function startRemoteThrow(thrower, vehicle)
    if not isElement(thrower) or thrower == localPlayer or not isElement(vehicle) then
        return
    end
    remoteThrows[thrower] = {
        vehicle = vehicle,
        start = getTickCount(),
    }
    local rx, ry = getTruckRearPoint(vehicle)
    if rx then
        faceToward(rx, ry, thrower)
    end
    setPedAnimation(thrower, "CARRY", "putdwn", throwDuration, false, true, false, false)
    syncBagPreRender()
end

local function setControlsBlocked(state)
    if controlsBlocked == state then
        return
    end
    controlsBlocked = state
    local keys = { "forwards", "backwards", "left", "right", "sprint", "jump", "fire", "aim_weapon" }
    for _, key in ipairs(keys) do
        toggleControl(key, not state)
    end
end

local function drawThrowProgressBar(_progress)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" then
        return
    end
    local progress = clamp01(_progress)
    local sw, sh = guiGetScreenSize()
    local barW = math.min(420, sw * 0.42)
    local barH = 18
    local x = (sw - barW) / 2
    local y = sh * 0.82
    dxDrawRectangle(x - 2, y - 28, barW + 4, barH + 32, tocolor(0, 0, 0, 120), true)
    dxDrawText("Depositando basura en el camion...", x, y - 26, x + barW, y,
        tocolor(255, 255, 255, 235), 1, "default-bold", "center", "bottom", false, false, true)
    dxDrawRectangle(x, y, barW, barH, tocolor(28, 28, 32, 230), true)
    dxDrawRectangle(x, y, barW * progress, barH, tocolor(220, 20, 20, 235), true)
end

local function startThrowProgressUi()
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.crp_progress:startProgress(throwDuration, "Depositando basura en el camion", {
                subtitle = "Camion basurero",
                showPercent = true,
            })
        end)
    end
end

local function stopThrowProgressUi(cancelled)
    local res = getResourceFromName("crp_progress")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.crp_progress:stopProgress(cancelled == true)
        end)
    end
end

local function applyBonePose(offsetTable, blend)
    blend = clamp01(blend or 1)
    if not baseRot then
        readBaseRot()
    end

    for bone, off in pairs(offsetTable) do
        local b = baseRot[bone]
        if b then
            setElementBoneRotation(localPlayer, bone,
                b[1] + off[1] * blend,
                b[2] + off[2] * blend,
                b[3] + off[3] * blend
            )
        end
    end
    updateElementRpHAnim(localPlayer)
end

local function applyCarryPose()
    applyBonePose(POSE_CARRY, 1)
end

local function applyThrowPose(progress)
    local t = clamp01(progress)
    local mixed = {}
    for bone, carryOff in pairs(POSE_CARRY) do
        local throwOff = POSE_THROW[bone] or carryOff
        mixed[bone] = {
            lerp(carryOff[1], throwOff[1], t),
            lerp(carryOff[2], throwOff[2], t),
            lerp(carryOff[3], throwOff[3], t),
        }
    end
    applyBonePose(mixed, 1)
end

local function stopThrow(cancelled)
    if not throwing then
        return
    end

    throwing = false
    throwVehicle = nil
    stopThrowProgressUi(cancelled)
    setControlsBlocked(false)
    setPedAnimation(localPlayer, false)
    syncBagPreRender()

    if cancelled then
        triggerServerEvent("crp_bolsa_basura:cancelThrow", resourceRoot)
    else
        triggerServerEvent("crp_bolsa_basura:finishThrow", resourceRoot)
    end
end

local function startThrow(vehicle)
    if throwing or not active then
        return
    end

    throwVehicle = vehicle
    throwing = true
    syncBagPreRender()
    throwStart = getTickCount()
    baseRot = nil
    readBaseRot()

    local rx, ry, rz = getTruckRearPoint(vehicle)
    if rx then
        faceToward(rx, ry)
    end

    setControlsBlocked(true)
    startThrowProgressUi()
    setPedAnimation(localPlayer, "CARRY", "putdwn", 2200, false, true, false, false)
end

local function setLocalActive(enabled)
    enabled = not not enabled
    if active == enabled then
        return
    end

    active = enabled
    if active then
        baseRot = nil
    else
        if throwing then
            stopThrow(true)
        end
        restoreBaseRot()
        baseRot = nil
    end
    syncBagPreRender()
end

local function isTrashModel(mid)
    mid = tonumber(mid)
    return mid == TRASH_MODEL or mid == TRASH_MODEL_ALT
end

local function hideTrashObject(obj)
    if not isElement(obj) then
        return
    end
    setElementAlpha(obj, 0)
    setElementCollisionsEnabled(obj, false)
    hiddenBags[obj] = true
end

local function hideTrashAt(x, y, z, interior, dimension, modelId)
    local radius = tonumber(CFG.HideRadius) or 1.8
    interior = tonumber(interior) or 0
    dimension = tonumber(dimension) or 0

    for _, obj in ipairs(getElementsByType("object", root, true)) do
        if isElement(obj) and isTrashModel(modelId or getElementModel(obj)) then
            if getElementInterior(obj) == interior and getElementDimension(obj) == dimension then
                local ox, oy, oz = getElementPosition(obj)
                if getDistanceBetweenPoints3D(x, y, z, ox, oy, oz) <= radius then
                    hideTrashObject(obj)
                end
            end
        end
    end
end

addEvent("crp_bolsa_basura:hideBagAt", true)
addEventHandler("crp_bolsa_basura:hideBagAt", resourceRoot, function(arg1, arg2, arg3, arg4, arg5, arg6)
    if isElement(arg1) and getElementType(arg1) == "object" then
        hideTrashObject(arg1)
        return
    end
    hideTrashAt(arg1, arg2, arg3, arg4, arg5, arg6)
end)

addEvent("crp_bolsa_basura:playThrowRemote", true)
addEventHandler("crp_bolsa_basura:playThrowRemote", resourceRoot, function(thrower, vehicle)
    startRemoteThrow(thrower, vehicle)
end)

addEvent("crp_bolsa_basura:stopThrowRemote", true)
addEventHandler("crp_bolsa_basura:stopThrowRemote", resourceRoot, function(thrower)
    stopRemoteThrow(thrower)
end)

addEvent("crp_bolsa_basura:playThrow", true)
addEventHandler("crp_bolsa_basura:playThrow", resourceRoot, function(vehicle)
    if not isElement(vehicle) then
        triggerServerEvent("crp_bolsa_basura:cancelThrow", resourceRoot)
        return
    end
    startThrow(vehicle)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    setLocalActive(getElementData(localPlayer, DATA_KEY) == true)
end)

addEventHandler("onClientElementDataChange", root, function(key)
    if key ~= THROWING_KEY or source == localPlayer then
        return
    end
    if getElementData(source, THROWING_KEY) ~= true then
        stopRemoteThrow(source)
    end
end)

addEventHandler("onClientElementDataChange", localPlayer, function(key)
    if key ~= DATA_KEY then
        return
    end
    setLocalActive(getElementData(localPlayer, DATA_KEY) == true)
end)

local bagPreRenderAttached = false
local function onBagPreRender()
    for thrower, data in pairs(remoteThrows) do
        if not isElement(thrower) then
            remoteThrows[thrower] = nil
        elseif getTickCount() - (data.start or 0) >= throwDuration then
            stopRemoteThrow(thrower)
        elseif isElement(data.vehicle) then
            local rx, ry = getTruckRearPoint(data.vehicle)
            if rx then
                faceToward(rx, ry, thrower)
            end
        end
    end

    if throwing then
        local elapsed = getTickCount() - throwStart
        local progress = elapsed / throwDuration

        if isElement(throwVehicle) then
            local rx, ry = getTruckRearPoint(throwVehicle)
            if rx then
                faceToward(rx, ry)
            end
        end

        applyThrowPose(progress)
        drawThrowProgressBar(progress)

        if progress >= 1 then
            stopThrow(false)
        end
        return
    end

    if active and not isPointingFinger(localPlayer) then
        applyCarryPose()
    end

    if not active and not throwing and not next(remoteThrows) then
        syncBagPreRender()
    end
end

syncBagPreRender = function()
    local need = active or throwing or next(remoteThrows) ~= nil
    if need and not bagPreRenderAttached then
        addEventHandler("onClientPreRender", root, onBagPreRender)
        bagPreRenderAttached = true
    elseif not need and bagPreRenderAttached then
        removeEventHandler("onClientPreRender", root, onBagPreRender)
        bagPreRenderAttached = false
    end
end

addEventHandler("onClientResourceStop", resourceRoot, function()
    for thrower, _ in pairs(remoteThrows) do
        stopRemoteThrow(thrower)
    end
    setControlsBlocked(false)
    setLocalActive(false)
end)
