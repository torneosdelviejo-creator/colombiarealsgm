--[[ Caminata al punto, animación y barra de progreso al colocar/retirar macetas ]]

local progressActive = false
local progressStart = 0
local progressEnd = 0
local progressText = ""
local progressAlpha = 0
local progressToken = nil
local renderHooked = false

local walkState = nil
local walkRenderHooked = false
local cancelKeyBound = false
local stopWalk, stopProgress, stopAllAction

local function cancelKeyName()
    return tostring(Config.ActionCancelKey or "space"):lower()
end

local function cancelHintText()
    return tostring(Config.ActionCancelHint or "para cancelar")
end

local function cancelHintSubtext()
    local hint = cancelHintText()
    local key = cancelKeyName()
    if key == "space" then
        return hint:gsub("^[Ee]spacio%s*", "") ~= "" and hint:gsub("^[Ee]spacio%s*", "") or "para cancelar"
    end
    return hint
end

local function cancelActionKey()
    if progressActive then
        stopProgress(true)
    elseif walkState then
        stopWalk(true)
    end
end

local function setCancelKeyEnabled(enabled)
    local key = cancelKeyName()
    if enabled and not cancelKeyBound then
        bindKey(key, "down", cancelActionKey)
        cancelKeyBound = true
    elseif not enabled and cancelKeyBound then
        unbindKey(key, "down", cancelActionKey)
        cancelKeyBound = false
    end
end

local function isActionActive()
    return progressActive or walkState ~= nil
end

local function syncCancelKey()
    setCancelKeyEnabled(isActionActive())
end

local function normalizeAngle(deg)
    while deg > 180 do
        deg = deg - 360
    end
    while deg < -180 do
        deg = deg + 360
    end
    return deg
end

local function shortestAngleDiff(from, to)
    return normalizeAngle(to - from)
end

local function lerpAngle(from, to, t)
    return normalizeAngle(from + shortestAngleDiff(from, to) * t)
end

local function syncWalkRender()
    if walkState and not walkRenderHooked then
        addEventHandler("onClientPreRender", root, onWalkPreRender)
        walkRenderHooked = true
    elseif not walkState and walkRenderHooked then
        removeEventHandler("onClientPreRender", root, onWalkPreRender)
        walkRenderHooked = false
    end
end

local function syncRender()
    if progressActive and not renderHooked then
        addEventHandler("onClientRender", root, onProgressRender)
        renderHooked = true
    elseif not progressActive and renderHooked then
        removeEventHandler("onClientRender", root, onProgressRender)
        renderHooked = false
    end
end

function onProgressRender(deltaTime)
    if not progressActive then
        return
    end

    local now = getTickCount()
    local total = progressEnd - progressStart
    local elapsed = now - progressStart
    local frac = total > 0 and math.min(1, elapsed / total) or 1

    if now >= progressEnd then
        local token = progressToken
        progressActive = false
        progressToken = nil
        progressAlpha = 0
        MacetaProgressUI.reset()
        toggleAllControls(true, true, false)
        syncRender()
        syncCancelKey()
        if token then
            triggerServerEvent("cr_alfombra_macetas:completeAction", localPlayer, token)
        end
        return
    end

    progressAlpha = math.min(255, progressAlpha + 18)
    MacetaProgressUI.draw({
        alpha = progressAlpha,
        frac = frac,
        text = progressText,
        cancelHint = cancelHintSubtext(),
        cancelKey = cancelKeyName(),
        deltaTime = deltaTime,
    })
end

stopWalk = function(sendAbort)
    if not walkState then
        return
    end

    local token = walkState.token
    setPedControlState("forwards", false)
    setPedControlState("sprint", false)
    setPedControlState("walk", false)
    toggleControl("fire", true)
    toggleControl("aim_weapon", true)
    toggleControl("jump", true)
    toggleControl("sprint", true)

    walkState = nil
    syncWalkRender()
    syncCancelKey()

    if sendAbort and token then
        triggerServerEvent("cr_alfombra_macetas:abortAction", localPlayer, token)
    end
end

local function finishWalkAtTarget(tx, ty, tz, rot)
    setPedControlState("forwards", false)
    setPedControlState("sprint", false)
    setPedControlState("walk", false)

    local px, py, pz = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints2D(px, py, tx, ty)
    if dist > 0.15 then
        setElementPosition(localPlayer, tx, ty, pz, false)
    end
    setPedRotation(localPlayer, rot)
end

local function completeWalkArrival()
    if not walkState then
        return
    end
    local currentToken = walkState.token
    local tx, ty, tz, rot = walkState.tx, walkState.ty, walkState.tz, walkState.rot
    finishWalkAtTarget(tx, ty, tz, rot)
    walkState = nil
    syncWalkRender()
    syncCancelKey()
    triggerServerEvent("cr_alfombra_macetas:arrivedAtAction", localPlayer, currentToken)
end

local function alignPedToRotation(targetRot, dt, rotLerp)
    local snapDeg = tonumber(Config.ActionWalkRotSnapDeg) or 3
    local currentRot = getPedRotation(localPlayer)
    local diff = math.abs(shortestAngleDiff(currentRot, targetRot))
    if diff <= snapDeg then
        setPedRotation(localPlayer, targetRot)
        return true
    end
    setPedRotation(localPlayer, lerpAngle(currentRot, targetRot, math.min(1, dt * rotLerp)))
    return false
end

function onWalkPreRender(deltaTime)
    if not walkState then
        return
    end

    if isPedInVehicle(localPlayer) or isPedDead(localPlayer) then
        stopWalk(true)
        return
    end

    local now = getTickCount()
    local timeoutMs = tonumber(Config.ActionWalkTimeoutMs) or 12000
    if now - walkState.startedAt > timeoutMs then
        stopWalk(true)
        return
    end

    local arriveDist = tonumber(Config.ActionWalkArriveDistance) or 0.55
    local rotLerp = tonumber(Config.ActionWalkRotLerp) or 5.0
    local settleMs = tonumber(Config.ActionWalkSettleMs) or 300
    local dt = math.min(0.05, tonumber(deltaTime) or 0.016)

    local px, py, pz = getElementPosition(localPlayer)
    local dx, dy = walkState.tx - px, walkState.ty - py
    local remaining = math.sqrt(dx * dx + dy * dy)

    if remaining <= arriveDist then
        setPedControlState("forwards", false)
        setPedControlState("walk", false)

        if not walkState.reachedDestAt then
            walkState.reachedDestAt = now
        end

        alignPedToRotation(walkState.rot, dt, rotLerp)

        local destMaxWait = tonumber(Config.ActionWalkDestMaxWaitMs) or 1200
        local finishAt = math.max(walkState.minArriveAt, walkState.reachedDestAt + settleMs)
        local forceAt = walkState.reachedDestAt + destMaxWait

        if now >= finishAt or now >= forceAt then
            completeWalkArrival()
        end
        return
    end

    if not walkState.controlsActive then
        setPedControlState("forwards", true)
        setPedControlState("sprint", false)
        walkState.controlsActive = true
    end

    if walkState.controlsActive then
        local stuckWindow = 900
        if not walkState.lastProgressAt then
            walkState.lastProgressAt = now
            walkState.lastProgressDist = remaining
        elseif remaining < walkState.lastProgressDist - 0.06 then
            walkState.lastProgressAt = now
            walkState.lastProgressDist = remaining
        elseif remaining <= arriveDist + 1.0 and now - walkState.lastProgressAt >= stuckWindow then
            completeWalkArrival()
            return
        end
    end

    local targetRot = -math.deg(math.atan2(dx, dy))
    if math.abs(shortestAngleDiff(getPedRotation(localPlayer), targetRot)) > 4 then
        alignPedToRotation(targetRot, dt, rotLerp)
    end
end

local function calcMinWalkMs(dist2d)
    local baseMs = tonumber(Config.ActionWalkMinMs) or 800
    local perMeterMs = tonumber(Config.ActionWalkMsPerMeter) or 400
    return math.max(300, math.min(3500, baseMs + dist2d * perMeterMs))
end

local function startWalkToAction(tx, ty, tz, rot, token)
    stopWalk(false)

    local skipDist = tonumber(Config.ActionWalkSkipDistance) or 0.28
    local px, py = getElementPosition(localPlayer)
    local dist = getDistanceBetweenPoints2D(px, py, tx, ty)

    if dist <= skipDist then
        finishWalkAtTarget(tx, ty, tz, rot)
        triggerServerEvent("cr_alfombra_macetas:arrivedAtAction", localPlayer, token)
        return
    end

    walkState = {
        tx = tx,
        ty = ty,
        tz = tz,
        rot = rot,
        token = token,
        startedAt = getTickCount(),
        minArriveAt = getTickCount() + calcMinWalkMs(dist),
        initialDist = dist,
        controlsActive = false,
    }

    toggleControl("fire", false)
    toggleControl("aim_weapon", false)
    toggleControl("jump", false)
    toggleControl("sprint", false)

    syncWalkRender()
    syncCancelKey()
end

stopProgress = function(sendAbort)
    if not progressActive then
        return
    end
    local token = progressToken
    progressActive = false
    progressToken = nil
    progressAlpha = 0
    MacetaProgressUI.reset()
    toggleAllControls(true, true, false)
    syncRender()
    syncCancelKey()
    if sendAbort and token then
        triggerServerEvent("cr_alfombra_macetas:abortAction", localPlayer, token)
    end
end

stopAllAction = function(sendAbort)
    stopWalk(sendAbort)
    stopProgress(sendAbort)
end

addEvent("cr_alfombra_macetas:walkToAction", true)
addEventHandler("cr_alfombra_macetas:walkToAction", root, function(tx, ty, tz, rot, token, durationMs, label)
    if getPedOccupiedVehicle(localPlayer) then
        triggerServerEvent("cr_alfombra_macetas:abortAction", localPlayer, tostring(token or ""))
        return
    end
    startWalkToAction(tonumber(tx), tonumber(ty), tonumber(tz), tonumber(rot), tostring(token or ""))
end)

addEvent("cr_alfombra_macetas:beginAction", true)
addEventHandler("cr_alfombra_macetas:beginAction", root, function(durationMs, label, token)
    durationMs = tonumber(durationMs) or 10000
    progressStart = getTickCount()
    progressEnd = progressStart + durationMs
    progressText = tostring(label or "Procesando...")
    progressToken = tostring(token or "")
    progressAlpha = 0
    MacetaProgressUI.reset()
    progressActive = true
    toggleAllControls(false, true, false)
    syncRender()
    syncCancelKey()
end)

addEvent("cr_alfombra_macetas:cancelAction", true)
addEventHandler("cr_alfombra_macetas:cancelAction", root, function()
    stopAllAction(false)
end)

local function playMacetaActionSound(file, x, y, z, interior, dimension)
    file = tostring(file or "")
    if file == "" or not fileExists(file) then
        return
    end
    local snd = playSound3D(file, tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0, false)
    if not isElement(snd) then
        return
    end
    setSoundMaxDistance(snd, tonumber(Config.WaterSoundMaxDistance) or 20)
    setSoundVolume(snd, tonumber(Config.WaterSoundVolume) or 0.9)
    setElementInterior(snd, tonumber(interior) or 0)
    setElementDimension(snd, tonumber(dimension) or 0)
end

addEvent("cr_alfombra_macetas:playMacetaSound", true)
addEventHandler("cr_alfombra_macetas:playMacetaSound", resourceRoot, function(file, x, y, z, interior, dimension)
    playMacetaActionSound(file, x, y, z, interior, dimension)
end)

-- Compatibilidad con builds anteriores
addEvent("cr_alfombra_macetas:playWaterSound", true)
addEventHandler("cr_alfombra_macetas:playWaterSound", resourceRoot, function(x, y, z, interior, dimension)
    playMacetaActionSound(Config.WaterSoundFile or "sounds/regar_planta.mp3", x, y, z, interior, dimension)
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopAllAction(false)
    setCancelKeyEnabled(false)
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    stopAllAction(true)
end)

addEventHandler("onClientVehicleEnter", localPlayer, function()
    if walkState then
        stopWalk(true)
    end
end)
