--[[
    Colisión en animaciones — optimizado:
    - Sin getElementsByType cada frame
    - pedsProcessed / preRender solo con gente trackeada
    - toggleControl solo al cambiar estado (no cada frame)
]]

local cfg = (config and config.animPhysics) or {}
local collisionGuard = cfg.collisionGuard ~= false
local freezePosition = cfg.freezePosition ~= false
local maxDrift = tonumber(cfg.maxDrift) or 0.06
local cameraFollow = cfg.cameraFollow ~= false
local camDist = tonumber(cfg.cameraDistance) or 5.0
local camHeight = tonumber(cfg.cameraHeight) or 1.35
local camLookZ = tonumber(cfg.cameraLookOffsetZ) or 0.55

local animTrack = {}
local lastSnapTick = {}
local trackedCount = 0
local cameraWasFollowing = false
local lastLocalLocked = nil
local lastLocalDead = nil
local guardHandlerActive = false
local preRenderActive = false

local ANIM_MOVE_CONTROLS = { "forwards", "backwards", "left", "right", "walk", "sprint" }

local function isAnimPanelOpen()
    if type(isEventHandlerAdded) ~= "function" or type(drawAnimations) ~= "function" then
        return false
    end
    return isEventHandlerAdded("onClientRender", root, drawAnimations)
end

local function pedHasActiveAnimation(ped)
    if not isElement(ped) then
        return false
    end
    local block, anim = getPedAnimation(ped)
    return block ~= nil and anim ~= nil
end

local function isPedAnimLocked(ped)
    return isElement(ped) and getElementData(ped, "crp_anim:locked") == true
end

local function readAnchorFromData(ped)
    local anchor = getElementData(ped, "crp_anim:anchor")
    if type(anchor) == "table" then
        local x = tonumber(anchor.x or anchor[1])
        local y = tonumber(anchor.y or anchor[2])
        local z = tonumber(anchor.z or anchor[3])
        if x and y and z then
            return x, y, z
        end
    end
    return nil
end

local function setAnchor(ped, x, y, z)
    local was = animTrack[ped]
    animTrack[ped] = animTrack[ped] or {}
    animTrack[ped].anchorX = x
    animTrack[ped].anchorY = y
    animTrack[ped].anchorZ = z
    if not was then
        trackedCount = trackedCount + 1
    end
end

local function clearTrack(ped)
    if animTrack[ped] then
        animTrack[ped] = nil
        trackedCount = math.max(0, trackedCount - 1)
    end
    lastSnapTick[ped] = nil
end

local function getAnchor(ped)
    local state = animTrack[ped]
    if state and state.anchorX then
        return state.anchorX, state.anchorY, state.anchorZ
    end
    return readAnchorFromData(ped)
end

local function initTrackState(ped, x, y, z)
    if not x or not y or not z then
        x, y, z = readAnchorFromData(ped)
    end
    if not x then
        x, y, z = getElementPosition(ped)
    end
    setAnchor(ped, x, y, z)
end

local function correctPedDrift(ped)
    if not isElement(ped) or isPedInVehicle(ped) or ped == localPlayer then
        return
    end
    if not freezePosition and not collisionGuard then
        return
    end

    local ax, ay, az = getAnchor(ped)
    if not ax then
        return
    end

    local x, y, z = getElementPosition(ped)
    local dist = getDistanceBetweenPoints3D(x, y, z, ax, ay, az)
    if dist <= maxDrift then
        return
    end

    -- setElementPosition del jugador local se sincroniza. No hacerlo cada frame.
    local now = getTickCount()
    if now - (lastSnapTick[ped] or 0) < 400 then
        return
    end
    lastSnapTick[ped] = now

    -- Solo line-of-sight si el drift es grande (caro)
    if dist > (maxDrift * 3) then
        local hit = processLineOfSight(
            ax, ay, az + 0.5,
            x, y, z + 0.5,
            true, true, true, true, true, false, false, false, ped
        )
        if hit then
            setElementPosition(ped, ax, ay, az, false)
            setElementVelocity(ped, 0, 0, 0)
            return
        end
    end

    setElementPosition(ped, ax, ay, az, false)
    setElementVelocity(ped, 0, 0, 0)
end

local function applyLocalMoveControls(force)
    if not isElement(localPlayer) or cfg.disableMoveControls == false then
        return
    end

    local dead = getElementData(localPlayer, "muerto") == true or isPedDead(localPlayer)
    local locked = (not dead) and isPedAnimLocked(localPlayer)

    if not force and dead == lastLocalDead and locked == lastLocalLocked then
        return
    end
    lastLocalDead = dead
    lastLocalLocked = locked

    local enable = not dead and not locked
    for i = 1, #ANIM_MOVE_CONTROLS do
        toggleControl(ANIM_MOVE_CONTROLS[i], enable)
    end
end

local function getPedFocusPosition(ped)
    local bx, by, bz = getPedBonePosition(ped, 3)
    if bx then
        return bx, by, bz
    end
    return getElementPosition(ped)
end

local function updateFollowCamera()
    if not cameraFollow or not isElement(localPlayer) then
        return
    end
    if isPedInVehicle(localPlayer) or isAnimPanelOpen() then
        if cameraWasFollowing then
            setCameraTarget(localPlayer)
            cameraWasFollowing = false
        end
        return
    end
    if not pedHasActiveAnimation(localPlayer) and not isPedAnimLocked(localPlayer) then
        if cameraWasFollowing then
            setCameraTarget(localPlayer)
            cameraWasFollowing = false
        end
        return
    end

    local px, py, pz = getPedFocusPosition(localPlayer)
    local _, _, rz = getElementRotation(localPlayer)
    local rad = math.rad(rz)
    setCameraMatrix(
        px - math.sin(rad) * camDist,
        py - math.cos(rad) * camDist,
        pz + camHeight,
        px, py, pz + camLookZ
    )
    cameraWasFollowing = true
end

local function shouldTrackPed(ped)
    if not isElement(ped) or isPedInVehicle(ped) then
        return false
    end
    return isPedAnimLocked(ped)
end

local function runPositionGuard()
    if trackedCount == 0 then
        return
    end
    for ped in pairs(animTrack) do
        if not shouldTrackPed(ped) then
            clearTrack(ped)
        else
            correctPedDrift(ped)
        end
    end
end

local function onPreRender()
    applyLocalMoveControls(false)
    if cameraFollow then
        updateFollowCamera()
    elseif cameraWasFollowing and isElement(localPlayer) then
        setCameraTarget(localPlayer)
        cameraWasFollowing = false
    end
end

local function syncHandlers()
    -- El servidor congela al jugador. Este bucle por frame era el gasto de Lua timing.
    local needGuard = false
    if needGuard and not guardHandlerActive then
        addEventHandler("onClientPedsProcessed", root, runPositionGuard, false, "low")
        guardHandlerActive = true
    elseif not needGuard and guardHandlerActive then
        removeEventHandler("onClientPedsProcessed", root, runPositionGuard)
        guardHandlerActive = false
    end

    local needPre = cameraFollow == true
    if needPre and not preRenderActive then
        addEventHandler("onClientPreRender", root, onPreRender, false, "low")
        preRenderActive = true
    elseif not needPre and preRenderActive then
        removeEventHandler("onClientPreRender", root, onPreRender)
        preRenderActive = false
        applyLocalMoveControls(true)
    end
end

local function trackPed(ped, x, y, z)
    if not isElement(ped) then
        return
    end
    initTrackState(ped, x, y, z)
    syncHandlers()
    if ped == localPlayer then
        if getElementData(localPlayer, "crp_anim:locked") ~= true then
            setElementData(localPlayer, "crp_anim:locked", true, false)
        end
        applyLocalMoveControls(true)
    end
end

local function untrackPed(ped)
    clearTrack(ped)
    syncHandlers()
    if ped == localPlayer then
        if getElementData(localPlayer, "crp_anim:locked") ~= false then
            setElementData(localPlayer, "crp_anim:locked", false, false)
        end
        applyLocalMoveControls(true)
        if cameraWasFollowing then
            setCameraTarget(localPlayer)
            cameraWasFollowing = false
        end
    end
end

addEvent("crp_anim:syncAnchor", true)
addEventHandler("crp_anim:syncAnchor", root, function(x, y, z)
    if not isElement(source) or getElementType(source) ~= "player" then
        return
    end
    trackPed(source, tonumber(x), tonumber(y), tonumber(z))
end)

addEvent("crp_anim:syncAnchorClear", true)
addEventHandler("crp_anim:syncAnchorClear", root, function()
    untrackPed(source)
end)

addEvent("JOAO.stopAnimationsClient", true)
addEventHandler("JOAO.stopAnimationsClient", root, function(player)
    untrackPed(player)
end)

addEvent("Caio.onSetAnimation", true)
addEventHandler("Caio.onSetAnimation", root, function(player)
    if isElement(player) and isPedAnimLocked(player) then
        trackPed(player)
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if cameraWasFollowing and isElement(localPlayer) then
        setCameraTarget(localPlayer)
    end
    for i = 1, #ANIM_MOVE_CONTROLS do
        toggleControl(ANIM_MOVE_CONTROLS[i], true)
    end
    if guardHandlerActive then
        removeEventHandler("onClientPedsProcessed", root, runPositionGuard)
        guardHandlerActive = false
    end
    if preRenderActive then
        removeEventHandler("onClientPreRender", root, onPreRender)
        preRenderActive = false
    end
    animTrack = {}
    trackedCount = 0
    cameraWasFollowing = false
end)
