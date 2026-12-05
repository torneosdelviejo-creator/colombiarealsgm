local cfg = FishingCfg or {}
local interactRadius = tonumber(cfg.interactRadius) or 2.5
local fishSpawns = cfg.fishSpawns or {}
local fishingAnimState = {}

local function getSpots()
    if type(FishingCfg_getSpots) == "function" then
        local spots = FishingCfg_getSpots()
        if #spots > 0 then
            return spots
        end
    end
    if type(cfg.spots) == "table" and #cfg.spots > 0 then
        return cfg.spots
    end
    if cfg.spot then
        return { cfg.spot }
    end
    return {}
end

local function headingToward(sx, sy, tx, ty)
    return -math.deg(math.atan2(tx - sx, ty - sy))
end

local function getSpotCastHeading(spotData)
    if not spotData then
        return nil
    end
    local offset = tonumber(spotData.headingOffset) or tonumber(cfg.defaultHeadingOffset) or 0
    if tonumber(spotData.heading) then
        return tonumber(spotData.heading) + offset
    end
    if spotData.castTarget then
        return headingToward(spotData.x, spotData.y, spotData.castTarget.x, spotData.castTarget.y) + offset
    end
    local castLine = spotData.castLine
    if type(castLine) == "table" and #castLine > 0 then
        local tx, ty = 0, 0
        for i = 1, #castLine do
            tx = tx + castLine[i].x
            ty = ty + castLine[i].y
        end
        tx = tx / #castLine
        ty = ty / #castLine
        return headingToward(spotData.x, spotData.y, tx, ty) + offset
    end
    return nil
end

local function applyFishingHeading(player, heading)
    if not isElement(player) or not heading then
        return
    end
    setPedRotation(player, heading)
end

local function updateFishingHeadingLock()
	if type(fishingAnimState) ~= "table" then
		return
	end
	for player, state in pairs(fishingAnimState) do
        if state.fishingHeading and isElement(player) and getElementType(player) == "player" then
            if state.phase ~= "stopped" then
                applyFishingHeading(player, state.fishingHeading)
            end
        end
    end
end

local function findNearestSpotIndex(px, py, pz)
    local spots = getSpots()
    local bestIndex, bestDist = nil, interactRadius + 1
    for i = 1, #spots do
        local s = spots[i]
        local dist = getDistanceBetweenPoints3D(px, py, pz, s.x, s.y, s.z)
        if dist <= interactRadius and dist < bestDist then
            bestDist = dist
            bestIndex = i
        end
    end
    return bestIndex
end

local function getSpotByIndex(index)
    local spots = getSpots()
    return spots[tonumber(index) or 0]
end

local function pickFishSpawn()
    if #fishSpawns == 0 then
        return nil
    end
    return fishSpawns[math.random(1, #fishSpawns)]
end

local function getFishSpawnForSpot(spotData)
    if spotData and spotData.castTarget then
        local ct = spotData.castTarget
        local depth = math.max(1.0, tonumber(cfg.fishCastDepth) or 6.0)
        local z = tonumber(ct.z) - depth
        if z > -1.0 then
            z = -6.0
        end
        return { x = ct.x, y = ct.y, z = z }
    end
    return pickFishSpawn()
end

local ifpLoaded = false
local nearSpot = false
local pescaRenderActive = false
local fishingActive = false

local ifpBlock = cfg.ifpBlock or "crp_misc.Fishingmod2"
local introAnim = cfg.introAnim or { block = "BASEBALL", anim = "Bat_1", durationMs = 2400 }
local loopAnim = cfg.loopAnim or {
    block = ifpBlock,
    anim = cfg.animName or "gg_katushka_idle",
}
local waitBeforeBiteMs = math.max(1000, tonumber(cfg.waitBeforeBiteMs) or 120000)
local catchPhases = cfg.catchPhases or {}
local fishCfg = cfg.fish or {}
local fishAnim = fishCfg.anim or { block = ifpBlock, anim = "fish_idle" }

local rodByPlayer = {}
local fishByPlayer = {}
local fishAnimLastApply = {}
local nearSpotTimer = nil

local function ifpPath()
    return tostring(cfg.ifpFile or "modules/pesca/Fishingmod2.ifp")
end

local function loadFishingIFP()
    if ifpLoaded then
        return true
    end
    local path = ifpPath()
    local block = tostring(cfg.ifpBlock or "crp_misc.Fishingmod2")
    -- Preferir ruta relativa al resource (mas estable que :resource/path anidado).
    local ok = engineLoadIFP(path, block)
    if not ok then
        ok = engineLoadIFP(":" .. getResourceName(getThisResource()) .. "/" .. path, block)
    end
    if ok then
        ifpLoaded = true
        ifpBlock = block
        return true
    end
    outputDebugString("[sistema-pesca] No se pudo cargar IFP: " .. path, 1)
    return false
end

local function newmodelsReady()
    local r = getResourceFromName("newmodels_red")
    return r and getResourceState(r) == "running" and exports.newmodels_red and exports.newmodels_red.createObject
end

local function preloadCustomModels()
    local ids = {}
    local rodId = tonumber(cfg.modelId)
    local fishId = tonumber(fishCfg.modelId)
    if rodId then
        ids[#ids + 1] = rodId
    end
    if fishId then
        ids[#ids + 1] = fishId
    end
    if #ids > 0 then
        triggerEvent("newmodels_red:preDownloadNewModels", localPlayer, ids)
    end
end

local function crpAttachReady()
    local r = getResourceFromName("crp_attach")
    return r and getResourceState(r) == "running" and exports.crp_attach and exports.crp_attach.attach
end

local function clearStateTimers(state)
    if not state then
        return
    end
    if state.introTimer and isTimer(state.introTimer) then
        killTimer(state.introTimer)
    end
    if state.loopWaitTimer and isTimer(state.loopWaitTimer) then
        killTimer(state.loopWaitTimer)
    end
    if state.phaseTimer and isTimer(state.phaseTimer) then
        killTimer(state.phaseTimer)
    end
    if state.fishMoveTimer and isTimer(state.fishMoveTimer) then
        killTimer(state.fishMoveTimer)
    end
    state.introTimer = nil
    state.loopWaitTimer = nil
    state.phaseTimer = nil
    state.fishMoveTimer = nil
end

local function createRodObject(px, py, pz)
    local modelId = tonumber(cfg.modelId)
    if not modelId or not newmodelsReady() then
        return nil
    end
    local ok, rod = pcall(function()
        return exports.newmodels_red:createObject(modelId, px, py, pz)
    end)
    if ok and isElement(rod) then
        return rod
    end
    return nil
end

local function destroyRodForPlayer(player)
    local rod = rodByPlayer[player]
    rodByPlayer[player] = nil
    if not isElement(rod) then
        return
    end
    if crpAttachReady() and exports.crp_attach.isAttached and exports.crp_attach:isAttached(rod) then
        pcall(function()
            exports.crp_attach:detach(rod)
        end)
    end
    pcall(function()
        destroyElement(rod)
    end)
end

local function createFishObject(px, py, pz)
    local modelId = tonumber(fishCfg.modelId)
    if not modelId or not newmodelsReady() then
        return nil
    end
    local ok, fish = pcall(function()
        return exports.newmodels_red:createPed(modelId, px, py, pz, 0)
    end)
    if ok and isElement(fish) then
        return fish
    end
    return nil
end

local function detachFishFromPlayer(fish)
    if not isElement(fish) then
        return
    end
    if crpAttachReady() and exports.crp_attach.isAttached and exports.crp_attach:isAttached(fish) then
        pcall(function()
            exports.crp_attach:detach(fish)
        end)
    end
end

local function destroyFishForPlayer(player)
    local fish = fishByPlayer[player]
    fishByPlayer[player] = nil
    if not isElement(fish) then
        return
    end
    fishAnimLastApply[fish] = nil
    detachFishFromPlayer(fish)
    pcall(function()
        destroyElement(fish)
    end)
end

local function getPlayerMatrixVectors(player)
    local m = getElementMatrix(player)
    if type(m) ~= "table" or not m[4] then
        local px, py, pz = getElementPosition(player)
        local _, _, rz = getElementRotation(player)
        local rad = math.rad(rz)
        return {
            px = px, py = py, pz = pz,
            fx = -math.sin(rad), fy = math.cos(rad), fz = 0,
            rx = math.cos(rad), ry = math.sin(rad), rz = 0,
            ux = 0, uy = 0, uz = 1,
        }
    end
    return {
        px = m[4][1], py = m[4][2], pz = m[4][3],
        fx = m[2][1], fy = m[2][2], fz = m[2][3],
        rx = m[1][1], ry = m[1][2], rz = m[1][3],
        ux = m[3][1], uy = m[3][2], uz = m[3][3],
    }
end

local function getOffsetFromPlayer(player, offsetCfg)
    local v = getPlayerMatrixVectors(player)
    local off = offsetCfg or {}
    local fwd = tonumber(off.forward) or tonumber(off.x) or 0
    local right = tonumber(off.right) or tonumber(off.y) or 0
    local up = tonumber(off.up) or tonumber(off.z) or 0
    return
        v.px + v.fx * fwd + v.rx * right + v.ux * up,
        v.py + v.fy * fwd + v.ry * right + v.uy * up,
        v.pz + v.fz * fwd + v.rz * right + v.uz * up
end

local function getFishWaterPosition(player)
    local state = fishingAnimState[player]
    if state and state.fishSpawn then
        return state.fishSpawn.x, state.fishSpawn.y, state.fishSpawn.z
    end
    return getOffsetFromPlayer(player, fishCfg.waterOffset)
end

local function getFishPullEndPosition(player)
    return getOffsetFromPlayer(player, fishCfg.pullEndOffset or { forward = 1.0, right = 0.0, up = 0.35 })
end

local function faceFishToward(fish, tx, ty)
    if not isElement(fish) then
        return
    end
    local fx, fy = getElementPosition(fish)
    local rot = -math.deg(math.atan2(tx - fx, ty - fy))
    setPedRotation(fish, rot)
end

local function hideRodForPlayer(player)
    destroyRodForPlayer(player)
end

local function applyFishAnim(fish, force)
    if not isElement(fish) or not loadFishingIFP() then
        return false
    end

    local now = getTickCount()
    if not force then
        local last = fishAnimLastApply[fish]
        if last and now - last < 500 then
            return true
        end
    end

    setElementFrozen(fish, false)
    setPedAnimation(
        fish,
        fishAnim.block or ifpBlock,
        fishAnim.anim or "fish_idle",
        -1,
        true,
        false,
        true,
        false
    )
    fishAnimLastApply[fish] = now
    return true
end

local function ensureFishAnimLoop(fish)
    if not isElement(fish) then
        return
    end
    local wantBlock = fishAnim.block or ifpBlock
    local wantAnim = fishAnim.anim or "fish_idle"
    local block, anim = getPedAnimation(fish)
    if block ~= wantBlock or anim ~= wantAnim then
        applyFishAnim(fish, true)
    end
end

local function placeFishAtHandBone(player, fish)
    if not isElement(player) or not isElement(fish) then
        return
    end

    local att = fishCfg.handAttach or {}
    local bone = tonumber(att.bone) or 25
    local ox = tonumber(att.x) or 0
    local oy = tonumber(att.y) or 0
    local oz = tonumber(att.z) or 0

    if getElementBoneMatrix then
        local m = getElementBoneMatrix(player, bone)
        if type(m) == "table" and m[4] then
            local px = m[4][1] + m[1][1] * ox + m[2][1] * oy + m[3][1] * oz
            local py = m[4][2] + m[1][2] * ox + m[2][2] * oy + m[3][2] * oz
            local pz = m[4][3] + m[1][3] * ox + m[2][3] * oy + m[3][3] * oz
            setElementPosition(fish, px, py, pz)
            setElementInterior(fish, getElementInterior(player))
            setElementDimension(fish, getElementDimension(player))
            setElementFrozen(fish, false)
            return
        end
    end

    local bx, by, bz = getPedBonePosition(player, bone)
    if bx then
        setElementPosition(fish, bx + ox, by + oy, bz + oz)
        setElementInterior(fish, getElementInterior(player))
        setElementDimension(fish, getElementDimension(player))
        setElementFrozen(fish, false)
    end
end

local function setFishAnimLoopForPlayer(player, active)
    local state = fishingAnimState[player]
    if state then
        state.fishAnimLoop = active == true
    end
    if active then
        ensureFishAnimLoop(fishByPlayer[player])
    end
end

local function attachFishToHand(player, fish)
    if not isElement(player) or not isElement(fish) or not crpAttachReady() then
        return false
    end
    detachFishFromPlayer(fish)
    setElementCollisionsEnabled(fish, false)
    setElementInterior(fish, getElementInterior(player))
    setElementDimension(fish, getElementDimension(player))
    setElementFrozen(fish, false)

    local att = fishCfg.handAttach or {}
    local ok = exports.crp_attach:attach(
        fish,
        player,
        tonumber(att.bone) or 25,
        tonumber(att.x) or 0.06,
        tonumber(att.y) or 0.04,
        tonumber(att.z) or 0.02,
        tonumber(att.rx) or 0,
        tonumber(att.ry) or 90,
        tonumber(att.rz) or 0
    )
    return ok == true
end

local function ensureFishForPlayer(player, retryAttempt)
    if fishByPlayer[player] and isElement(fishByPlayer[player]) then
        return fishByPlayer[player]
    end

    local wx, wy, wz = getFishWaterPosition(player)
    local fish = createFishObject(wx, wy, wz)
    if not isElement(fish) then
        local attempt = tonumber(retryAttempt) or 0
        if attempt < 6 and player == localPlayer then
            preloadCustomModels()
            setTimer(function()
                if not isElement(player) then
                    return
                end
                local state = fishingAnimState[player]
                if not state or state.phase == "stopped" then
                    return
                end
                ensureFishForPlayer(player, attempt + 1)
            end, 400, 1)
        end
        return nil
    end

    setElementCollisionsEnabled(fish, false)
    setElementInterior(fish, getElementInterior(player))
    setElementDimension(fish, getElementDimension(player))
    setElementFrozen(fish, false)
    setElementAlpha(fish, 255)
    local px, py = getElementPosition(player)
    faceFishToward(fish, px, py)
    applyFishAnim(fish, true)
    fishByPlayer[player] = fish
    return fish
end

local function ensureFishInHand(player)
    local state = fishingAnimState[player]
    local fish = fishByPlayer[player]
    if not isElement(fish) then
        fish = ensureFishForPlayer(player)
    end
    if not isElement(fish) then
        return nil
    end
    if state then
        state.fishAnimLoop = true
        state.fishHandFollow = true
    end

    detachFishFromPlayer(fish)
    setElementAlpha(fish, 255)
    placeFishAtHandBone(player, fish)
    applyFishAnim(fish, true)
    return fish
end

local function stopPullMotion(state)
    if not state then
        return
    end
    state.pullActive = false
    state.pullFish = nil
    state.pullReachedEnd = nil
    state.pullEx = nil
    state.pullEy = nil
    state.pullEz = nil
end

local function updatePullMotions()
    local now = getTickCount()
    for player, state in pairs(fishingAnimState) do
        if state.pullActive and isElement(state.pullFish) and isElement(player) then
            local duration = math.max(500, tonumber(state.pullDuration) or 9000)
            local t = (now - (state.pullStart or now)) / duration
            t = math.max(0, math.min(1, t))
            local ease = t * t * (3 - 2 * t)

            local sx, sy, sz = state.pullSx, state.pullSy, state.pullSz
            local ex, ey, ez = getFishPullEndPosition(player)
            if t >= 1 then
                ex, ey, ez = state.pullEx or ex, state.pullEy or ey, state.pullEz or ez
            else
                state.pullEx, state.pullEy, state.pullEz = ex, ey, ez
            end

            setElementPosition(
                state.pullFish,
                sx + (ex - sx) * ease,
                sy + (ey - sy) * ease,
                sz + (ez - sz) * ease
            )
            setElementInterior(state.pullFish, getElementInterior(player))
            setElementDimension(state.pullFish, getElementDimension(player))
            if t < 0.02 or t > 0.98 then
                faceFishToward(state.pullFish, ex, ey)
            end
            ensureFishAnimLoop(state.pullFish)

            if t >= 1 and not state.pullReachedEnd then
                state.pullReachedEnd = true
            end
        end
    end
end

local function updateFishAnimLoops()
    for player, state in pairs(fishingAnimState) do
        if state.fishAnimLoop then
            local fish = fishByPlayer[player]
            ensureFishAnimLoop(fish)
            if state.fishHandFollow then
                placeFishAtHandBone(player, fish)
            end
        end
    end
end

local function startPullMotion(player, state, fish, phase)
    local sx, sy, sz = getFishWaterPosition(player)
    setElementPosition(fish, sx, sy, sz)
    setElementFrozen(fish, false)
    state.fishAnimLoop = true
    applyFishAnim(fish, true)

    state.pullActive = true
    state.pullFish = fish
    state.pullStart = getTickCount()
    state.pullDuration = math.max(500, tonumber(phase.durationMs) or 9000)
    state.pullSx, state.pullSy, state.pullSz = sx, sy, sz
end

local function playPlayerAnim(player, block, anim, durationMs, loop)
    setPedAnimation(
        player,
        block,
        anim,
        loop and -1 or durationMs,
        loop,
        false,
        false,
        false
    )
end

local function handleFishForPhase(player, phase)
    local state = fishingAnimState[player]
    if not state or state.phase == "stopped" then
        return
    end

    local action = phase and phase.fishAction or nil
    if action == "bite" or action == "struggle" then
        local fish = ensureFishForPlayer(player)
        if isElement(fish) then
            local wx, wy, wz = getFishWaterPosition(player)
            local px, py = getElementPosition(player)
            setElementPosition(fish, wx, wy, wz)
            faceFishToward(fish, px, py)
            state.fishAnimLoop = true
            applyFishAnim(fish, true)
        end
        return
    end

    if action == "pull" then
        local fish = ensureFishForPlayer(player)
        if not isElement(fish) then
            return
        end
        detachFishFromPlayer(fish)
        startPullMotion(player, state, fish, phase)
        return
    end

    if action == "hand" then
        stopPullMotion(state)
        hideRodForPlayer(player)
        local fish = fishByPlayer[player]
        if not isElement(fish) then
            fish = ensureFishForPlayer(player)
        end
        if isElement(fish) then
            detachFishFromPlayer(fish)
            local ex, ey, ez
            if state.pullEx then
                ex, ey, ez = state.pullEx, state.pullEy, state.pullEz
            else
                ex, ey, ez = getFishPullEndPosition(player)
            end
            setElementPosition(fish, ex, ey, ez)
            state.fishAnimLoop = true
            state.fishHandFollow = true
            applyFishAnim(fish, true)
        end
        return
    end

    if action == "keep" or action == "store" then
        ensureFishInHand(player)
        return
    end
end

local function destroyFishAfterStore(player)
    local state = fishingAnimState[player]
    if state then
        state.fishHandFollow = false
    end
    setFishAnimLoopForPlayer(player, false)
    destroyFishForPlayer(player)
end

local function finishCatch(player)
    if not isElement(player) then
        return
    end
    if player == localPlayer then
        triggerServerEvent("pesca:catchComplete", resourceRoot)
    end
end

local runCatchPhase

runCatchPhase = function(player, phaseIndex)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    local state = fishingAnimState[player]
    if not state or state.phase == "stopped" then
        return
    end

    local phase = catchPhases[phaseIndex]
    if not phase then
        state.phase = "done"
        finishCatch(player)
        return
    end

    if not loadFishingIFP() then
        return
    end

    local block = phase.block or ifpBlock
    local anim = phase.anim
    local loop = phase.loop == true
    local duration = math.max(300, tonumber(phase.durationMs) or 3000)

    state.phase = phase.id or ("catch_" .. tostring(phaseIndex))
    state.catchPhaseIndex = phaseIndex

    if phase.hideRod == true then
        hideRodForPlayer(player)
    end

    playPlayerAnim(player, block, anim, duration, loop)
    handleFishForPhase(player, phase)

    state.phaseTimer = setTimer(function()
        if not isElement(player) then
            return
        end
        if phase.fishAction == "store" then
            destroyFishAfterStore(player)
        end
        runCatchPhase(player, phaseIndex + 1)
    end, duration, 1)
end

local function startCatchSequence(player)
    local state = fishingAnimState[player]
    if not state or state.phase == "stopped" then
        return
    end
    state.phase = "catch"
    runCatchPhase(player, 1)
end

local function startIdleLoop(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    local state = fishingAnimState[player]
    if not state or state.phase == "stopped" then
        return
    end

    if not loadFishingIFP() then
        return
    end

    state.phase = "loop"
    playPlayerAnim(player, loopAnim.block, loopAnim.anim, -1, true)

    state.loopWaitTimer = setTimer(function()
        if not isElement(player) then
            return
        end
        startCatchSequence(player)
    end, waitBeforeBiteMs, 1)
end

local function attachRodForPlayer(player, retryAttempt)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if not crpAttachReady() then
        outputDebugString("[sistema-pesca] crp_attach no disponible.", 1)
        return
    end

    destroyRodForPlayer(player)

    local att = cfg.rodAttach or {}
    local px, py, pz = getElementPosition(player)
    local rod = createRodObject(px, py, pz)
    if not isElement(rod) then
        local attempt = tonumber(retryAttempt) or 0
        if attempt < 6 then
            if player == localPlayer then
                preloadCustomModels()
            end
            setTimer(function()
                if not isElement(player) then
                    return
                end
                local state = fishingAnimState[player]
                if not state or state.phase == "stopped" then
                    return
                end
                attachRodForPlayer(player, attempt + 1)
            end, 400, 1)
            return
        end
        outputDebugString("[sistema-pesca] No se pudo crear la caña (modelo " .. tostring(cfg.modelId) .. ").", 1)
        return
    end

    setElementCollisionsEnabled(rod, false)
    setElementInterior(rod, getElementInterior(player))
    setElementDimension(rod, getElementDimension(player))

    local ok = exports.crp_attach:attach(
        rod,
        player,
        tonumber(att.bone) or 25,
        tonumber(att.x) or 0,
        tonumber(att.y) or 0,
        tonumber(att.z) or 0,
        tonumber(att.rx) or 0,
        tonumber(att.ry) or 0,
        tonumber(att.rz) or 0
    )
    if not ok then
        destroyElement(rod)
        outputDebugString("[sistema-pesca] crp_attach:attach falló.", 1)
        return
    end

    rodByPlayer[player] = rod
end

local function cleanupAllFishingClient()
    for player, state in pairs(fishingAnimState) do
        stopPullMotion(state)
        state.fishAnimLoop = false
        clearStateTimers(state)
        if isElement(player) and getElementType(player) == "player" then
            pcall(function()
                setPedAnimation(player)
            end)
        end
    end
    fishingAnimState = {}
    fishingActive = false

    local rodPlayers = {}
    for player in pairs(rodByPlayer) do
        rodPlayers[#rodPlayers + 1] = player
    end
    for i = 1, #rodPlayers do
        destroyRodForPlayer(rodPlayers[i])
    end

    local fishPlayers = {}
    for player in pairs(fishByPlayer) do
        fishPlayers[#fishPlayers + 1] = player
    end
    for i = 1, #fishPlayers do
        destroyFishForPlayer(fishPlayers[i])
    end
end

local function startFishingSequence(player, spotIndex)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end

    local spotData = getSpotByIndex(spotIndex)
    if not spotData and player == localPlayer then
        local px, py, pz = getElementPosition(player)
        spotIndex = findNearestSpotIndex(px, py, pz)
        spotData = getSpotByIndex(spotIndex)
    end

    local duration = math.max(500, tonumber(introAnim.durationMs) or 2400)
    local state = {
        phase = "intro",
        spotIndex = spotIndex,
        fishSpawn = getFishSpawnForSpot(spotData),
    }
    fishingAnimState[player] = state

    local heading = getSpotCastHeading(spotData)
    if heading then
        state.fishingHeading = heading
        applyFishingHeading(player, heading)
    end

    setPedAnimation(
        player,
        introAnim.block,
        introAnim.anim,
        duration,
        false,
        false,
        false,
        false
    )

    state.introTimer = setTimer(function()
        if not isElement(player) then
            return
        end
        startIdleLoop(player)
    end, duration, 1)

    if player == localPlayer then
        fishingActive = true
    end

    attachRodForPlayer(player)
end

local function stopFishingAnim(player)
    local state = fishingAnimState[player]
    if state then
        stopPullMotion(state)
        state.fishAnimLoop = false
        clearStateTimers(state)
    end

    if isElement(player) and getElementType(player) == "player" then
        fishingAnimState[player] = { phase = "stopped" }
        setPedAnimation(player)
    else
        fishingAnimState[player] = nil
    end

    if player == localPlayer then
        fishingActive = false
    end

    destroyRodForPlayer(player)
    destroyFishForPlayer(player)
end

local function isLocalNearSpot()
    local px, py, pz = getElementPosition(localPlayer)
    return findNearestSpotIndex(px, py, pz) ~= nil
end

local function drawHint()
    if not nearSpot or fishingActive then
        return
    end
    local sx, sy = guiGetScreenSize()
    dxDrawText(
        "Pulsa ~y~E~w~ para pescar",
        0,
        sy * 0.78,
        sx,
        sy * 0.82,
        tocolor(255, 255, 255, 230),
        1.1,
        "default-bold",
        "center",
        "center",
        false,
        false,
        false,
        true
    )
end

local function pescaRenderTick()
    drawHint()
    if next(fishingAnimState) then
        updatePullMotions()
        updateFishAnimLoops()
        updateFishingHeadingLock()
    end
end

local function refreshPescaRender()
    local need = nearSpot or next(fishingAnimState) ~= nil
    if need and not pescaRenderActive then
        pescaRenderActive = true
        addEventHandler("onClientRender", root, pescaRenderTick)
    elseif not need and pescaRenderActive then
        pescaRenderActive = false
        removeEventHandler("onClientRender", root, pescaRenderTick)
    end
end

local function updateNearState()
    nearSpot = isLocalNearSpot()
    refreshPescaRender()
end

addEvent("pesca:playAnim", true)
addEventHandler("pesca:playAnim", root, function(player, spotIndex)
    startFishingSequence(player, spotIndex)
    refreshPescaRender()
end)

addEvent("pesca:stopAnim", true)
addEventHandler("pesca:stopAnim", root, function(player)
    stopFishingAnim(player)
    refreshPescaRender()
end)

bindKey("e", "down", function()
    if not nearSpot then
        return
    end
    if isPedInVehicle(localPlayer) then
        return
    end
    if isChatBoxInputActive() or isConsoleActive() then
        return
    end
    triggerServerEvent("pesca:toggle", resourceRoot)
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    cleanupAllFishingClient()
    preloadCustomModels()
    loadFishingIFP()
    nearSpotTimer = setTimer(updateNearState, 400, 0)
    refreshPescaRender()
end)

addEventHandler("onClientPlayerVehicleEnter", localPlayer, function()
    if fishingActive then
        triggerServerEvent("pesca:toggle", resourceRoot)
    end
end)

addEventHandler("onClientPlayerQuit", root, function()
    local state = fishingAnimState[source]
    if state then
        clearStateTimers(state)
    end
    fishingAnimState[source] = nil
    destroyRodForPlayer(source)
    destroyFishForPlayer(source)
    refreshPescaRender()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    if nearSpotTimer and isTimer(nearSpotTimer) then
        killTimer(nearSpotTimer)
        nearSpotTimer = nil
    end
    if pescaRenderActive then
        removeEventHandler("onClientRender", root, pescaRenderTick)
        pescaRenderActive = false
    end
    cleanupAllFishingClient()
end)
