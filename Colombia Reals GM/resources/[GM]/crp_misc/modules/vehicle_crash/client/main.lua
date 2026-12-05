--[[
  Choque en auto -> eyeccion estilo knockoff de moto.
  crp_anims_02 reemplaza BIKE_fall_off / FALL_* y eso da la sensacion visual.
]]

local soundBeep = false
local trackedVehicle = nil
local beepWatchTimer = nil
local lastBeepCheck = 0
local lastEject = 0
local pendingEject = nil
local lastEjectVehicle = nil
local keepMomentumUntil = 0
local keepFx, keepFy, keepFz = 0, 0, 0
local knockoutActive = false
local knockoutRenderHooked = false
local knockoutBlinkTimer = nil
local knockoutWhiteFlash = false
local screenW, screenH = guiGetScreenSize()

local KNOCKOUT_KEYS = {
    'fire', 'aim_weapon', 'next_weapon', 'previous_weapon', 'forwards', 'backwards',
    'left', 'right', 'jump', 'sprint', 'crouch', 'enter_exit', 'enter_passenger', 'action', 'walk',
}

local BEEP_SOUND = ':' .. getResourceName(getThisResource()) .. '/modules/vehicle_crash/sounds/blip_cinto.mp3'

local function getBeepSoundPath()
    return BEEP_SOUND
end

local function isExcludedVehicle(vehicle)
    if not isElement(vehicle) then return true end
    return Config.excludeTypes[getVehicleType(vehicle)] == true
end

local function stopBeepWatch()
    if isTimer(beepWatchTimer) then
        killTimer(beepWatchTimer)
        beepWatchTimer = nil
    end
end

local function stopBeep()
    if isElement(soundBeep) then
        stopSound(soundBeep)
    end
    soundBeep = false
    trackedVehicle = nil
    stopBeepWatch()
end

local function isBeepPlaying()
    return isElement(soundBeep)
end

local function watchdogSeatbeltBeep()
    if not isBeepPlaying() then return end

    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh or not isElement(veh) or isPedDead(localPlayer) then
        stopBeep()
        return
    end
    if trackedVehicle and not isElement(trackedVehicle) then
        stopBeep()
        return
    end
    if isExcludedVehicle(veh) or getElementData(localPlayer, 'Cinto') then
        stopBeep()
    end
end

local function watchdogTick()
    if getTickCount() <= keepMomentumUntil then
        return
    end
    watchdogSeatbeltBeep()
end

local function ensureBeepWatch()
    if isTimer(beepWatchTimer) then return end
    beepWatchTimer = setTimer(watchdogTick, 400, 0)
end

local function startBeep()
    stopBeep()
    soundBeep = playSound(getBeepSoundPath(), true)
    if soundBeep then
        setSoundVolume(soundBeep, 0.85)
        ensureBeepWatch()
    end
end

local function syncSeatbeltBeep()
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh or not isElement(veh) or isExcludedVehicle(veh) or isPedDead(localPlayer) then
        stopBeep()
        return
    end
    trackedVehicle = veh
    if getElementData(localPlayer, 'Cinto') then
        stopBeep()
    else
        startBeep()
        trackedVehicle = veh
    end
end

local speedTracker = {
    previous = 0,
    current = 0,
    peak = 0,
    peakAt = 0,
    lastSampleAt = 0,
    fastSince = 0,
    sustainedReady = false,
    sustainedReadyAt = 0,
    hardDecelStreak = 0,
}

local function getPingCompensation()
    local cfg = Config.pingCompensation or {}
    if cfg.enabled == false then
        return 0, cfg
    end

    local ping = getPlayerPing(localPlayer) or 0
    local high = tonumber(cfg.highPing) or 100
    local maxPing = math.max(high + 1, tonumber(cfg.maxPing) or 280)
    if ping <= high then
        return 0, cfg
    end

    local factor = math.min(1, (ping - high) / (maxPing - high))
    return factor, cfg
end

local function getPeakWindowMs()
    local factor, cfg = getPingCompensation()
    local base = 1000
    local tight = tonumber(cfg.peakWindowMs) or 450
    return base - (base - tight) * factor
end

local function getDecelThreshold()
    local factor, cfg = getPingCompensation()
    local base = Config.decelThreshold or 0.22
    local mult = 1 + ((tonumber(cfg.decelMult) or 1.85) - 1) * factor
    return base * mult
end

local function getMinCollisionForce()
    local factor, cfg = getPingCompensation()
    local base = Config.forceMin or 35
    local mult = 1 + ((tonumber(cfg.minForceMult) or 1.35) - 1) * factor
    return base * mult
end

local function getRequiredDecelFrames()
    local factor, cfg = getPingCompensation()
    local base = tonumber(cfg.decelFrames) or 3
    return math.max(1, math.floor(base + factor * 2 + 0.5))
end

local function resetSpeedTracker()
    speedTracker.previous = 0
    speedTracker.current = 0
    speedTracker.peak = 0
    speedTracker.peakAt = 0
    speedTracker.lastSampleAt = 0
    speedTracker.fastSince = 0
    speedTracker.sustainedReady = false
    speedTracker.sustainedReadyAt = 0
    speedTracker.hardDecelStreak = 0
end

local function sampleVehicleSpeed(vehicle)
    if not isElement(vehicle) then
        resetSpeedTracker()
        return 0
    end

    local now = getTickCount()
    local _, pingCfg = getPingCompensation()
    local interval = tonumber(pingCfg.sampleIntervalMs) or 55
    if speedTracker.lastSampleAt > 0 and now - speedTracker.lastSampleAt < interval then
        return speedTracker.current * (Config.speedToKmh or 180)
    end

    local mult = Config.speedToKmh or 180
    speedTracker.previous = speedTracker.current
    speedTracker.lastSampleAt = now

    local vx, vy, vz = getElementVelocity(vehicle)
    local raw = math.sqrt(vx * vx + vy * vy + vz * vz)
    speedTracker.current = raw

    local kmh = raw * mult
    local peakWindow = getPeakWindowMs()
    if kmh > speedTracker.peak or now - speedTracker.peakAt > peakWindow then
        speedTracker.peak = kmh
        speedTracker.peakAt = now
    end

    local hasSeatbelt = getElementData(localPlayer, 'Cinto') or false
    local ejectThreshold = Config.getEjectSpeedThreshold(hasSeatbelt)
    local sustainedMs = tonumber(pingCfg.sustainedSpeedMs) or 280
    if kmh > ejectThreshold then
        if speedTracker.fastSince == 0 then
            speedTracker.fastSince = now
        end
        if now - speedTracker.fastSince >= sustainedMs then
            speedTracker.sustainedReady = true
            speedTracker.sustainedReadyAt = now
        end
    elseif speedTracker.fastSince > 0 and now - speedTracker.fastSince < sustainedMs then
        -- Frenando tras ir rápido: conservar ventana para detectar el choque
    elseif speedTracker.sustainedReady and now - speedTracker.sustainedReadyAt > 700 then
        speedTracker.fastSince = 0
        speedTracker.sustainedReady = false
        speedTracker.peak = kmh
        speedTracker.peakAt = now
    end

    local decel = speedTracker.previous - speedTracker.current
    if decel >= getDecelThreshold() then
        speedTracker.hardDecelStreak = speedTracker.hardDecelStreak + 1
    else
        speedTracker.hardDecelStreak = 0
    end

    return kmh
end

local function getImpactSpeedKmh(vehicle)
    local mult = Config.speedToKmh or 180
    local fromPrevious = speedTracker.previous * mult
    local fromNow = Config.getVehicleSpeedKmh(vehicle)
    local now = getTickCount()
    local fromPeak = 0
    if now - speedTracker.peakAt <= getPeakWindowMs() then
        fromPeak = speedTracker.peak
    end
    return math.max(fromPrevious, fromPeak, fromNow)
end

local function hasSustainedEjectSpeed()
    if not speedTracker.sustainedReady then return false end
    return getTickCount() - speedTracker.sustainedReadyAt <= 700
end

local function hasHardDeceleration()
    if not hasSustainedEjectSpeed() then return false end
    return speedTracker.hardDecelStreak >= getRequiredDecelFrames()
end

local function canEjectBySpeed(vehicle, impactSpeedKmh)
    local hasSeatbelt = getElementData(localPlayer, 'Cinto') or false
    local speedKmh = impactSpeedKmh or getImpactSpeedKmh(vehicle)
    local ok = Config.canEjectAtSpeed(vehicle, hasSeatbelt, speedKmh)
    return ok, speedKmh
end

local function enforceKnockoutAnimation()
    local cfg = Config.knockoutAnim or {}
    local block = cfg.block or 'crack'
    local name = cfg.name or 'crckidle4'
    local b, a = getPedAnimation(localPlayer)
    if b ~= block or a ~= name then
        setPedAnimation(localPlayer, block, name, -1, true, false, false, true)
    end
end

local function onKnockoutRender()
    if not knockoutActive then return end

    enforceKnockoutAnimation()
    toggleControl('chatbox', true)
    for i = 1, #KNOCKOUT_KEYS do
        toggleControl(KNOCKOUT_KEYS[i], false)
    end

    local pulse = (math.sin(getTickCount() / 240) + 1) * 0.5
    dxDrawRectangle(0, 0, screenW, screenH, tocolor(255, 255, 255, 25 + pulse * 150))
    if pulse > 0.7 then
        dxDrawRectangle(0, 0, screenW, screenH, tocolor(255, 255, 255, (pulse - 0.7) * 350))
    end
end

local function setKnockoutCameraFlash(on)
    knockoutWhiteFlash = on
    if on then
        fadeCamera(false, 0.15, 255, 255, 255)
    else
        fadeCamera(true, 0.2)
    end
end

local function stopKnockoutBlink()
    if knockoutBlinkTimer and isTimer(knockoutBlinkTimer) then
        killTimer(knockoutBlinkTimer)
    end
    knockoutBlinkTimer = nil
    knockoutWhiteFlash = false
end

local function startKnockoutBlink()
    stopKnockoutBlink()
    setKnockoutCameraFlash(true)
    knockoutBlinkTimer = setTimer(function()
        if not knockoutActive then return end
        setKnockoutCameraFlash(not knockoutWhiteFlash)
    end, 420, 0)
end

local function hookKnockoutRender()
    if knockoutRenderHooked then return end
    addEventHandler('onClientRender', root, onKnockoutRender)
    knockoutRenderHooked = true
end

local function unhookKnockoutRender()
    if not knockoutRenderHooked then return end
    removeEventHandler('onClientRender', root, onKnockoutRender)
    knockoutRenderHooked = false
end

local function startKnockoutClient()
    if knockoutActive then return end
    knockoutActive = true

    setElementVelocity(localPlayer, 0, 0, 0)
    keepMomentumUntil = 0
    enforceKnockoutAnimation()
    hookKnockoutRender()
    startKnockoutBlink()
end

local function endKnockoutClient()
    if not knockoutActive then return end
    knockoutActive = false
    stopKnockoutBlink()
    unhookKnockoutRender()
    fadeCamera(true, 0.7)
    toggleAllControls(true, true, true)
end

addEvent('crp_vehicle_crash:knockout', true)
addEventHandler('crp_vehicle_crash:knockout', root, function()
    if source ~= localPlayer then return end
    startKnockoutClient()
end)

addEvent('crp_vehicle_crash:knockoutEnd', true)
addEventHandler('crp_vehicle_crash:knockoutEnd', root, function()
    if source ~= localPlayer then return end
    endKnockoutClient()
end)

addEventHandler('onClientKey', root, function(button, press)
    if not knockoutActive or not press then return end
    if button == 't' or button == 'b' then return end
    cancelEvent()
end)

local function smashGlassLocal(vehicle, x, y, z, count)
    count = count or 20
    if x and y and z then
        fxAddGlass(x, y, z + 0.2, 200, 220, 255, 190, 0.14, count)
        fxAddGlass(x, y, z + 0.45, 180, 200, 230, 160, 0.1, math.floor(count * 0.7))
    end

    if not isElement(vehicle) or getElementType(vehicle) ~= 'vehicle' then
        return
    end

    setVehiclePanelState(vehicle, 4, 3)
    setVehicleComponentVisible(vehicle, 'windscreen_dummy', false)
    setVehicleComponentVisible(vehicle, 'windscreen', false)
end

--- Evita spawnear dentro / al otro lado de una pared.
local function losHit(x1, y1, z1, x2, y2, z2, ignoreElement)
    return processLineOfSight(
        x1, y1, z1,
        x2, y2, z2,
        true, true, true, true, true,
        false, false, false,
        ignoreElement
    )
end

local function clampSpawnAgainstWalls(ox, oy, oz, tx, ty, tz, ignoreElement)
    local cfg = Config.eject
    local maxDist = tonumber(cfg.maxSpawnDistance) or 1.8
    local clearance = tonumber(cfg.wallClearance) or 0.65
    local groundOff = tonumber(cfg.groundOffset) or 0.15

    local dx, dy, dz = tx - ox, ty - oy, tz - oz
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if dist > maxDist and dist > 0.001 then
        local scale = maxDist / dist
        tx = ox + dx * scale
        ty = oy + dy * scale
        tz = oz + dz * scale
        dist = maxDist
    end

    local hit, hx, hy, hz = processLineOfSight(
        ox, oy, oz + 0.35,
        tx, ty, tz + 0.35,
        true, true, true, true, true,
        false, false, false,
        ignoreElement
    )

    if hit and hx then
        local hx2, hy2, hz2 = hx - ox, hy - oy, hz - oz
        local hitDist = math.sqrt(hx2 * hx2 + hy2 * hy2 + hz2 * hz2)
        local safe = math.max(0.2, hitDist - clearance)
        if dist > 0.001 then
            local scale = safe / dist
            tx = ox + dx * scale
            ty = oy + dy * scale
            tz = oz + dz * scale
        else
            tx, ty, tz = ox, oy, oz
        end
    end

    local gHit, gx, gy, gz = processLineOfSight(
        tx, ty, tz + 1.5,
        tx, ty, tz - 4.0,
        true, true, false, true, false,
        false, false, false,
        ignoreElement
    )
    if gHit and gz then
        tz = gz + groundOff
    end

    return tx, ty, tz
end

local function isPedSpawnClear(x, y, z, ignoreElement)
    local cfg = Config.eject
    local radius = tonumber(cfg.pedClearRadius) or 0.42
    local groundOff = tonumber(cfg.groundOffset) or 0.15
    local waistZ = z + 0.55
    local headZ = z + 1.65

    local gHit, _, _, gz = processLineOfSight(
        x, y, z + 1.4,
        x, y, z - 4.0,
        true, true, false, true, false,
        false, false, false,
        ignoreElement
    )
    if not gHit or not gz then
        return false
    end

    for i = 0, 7 do
        local angle = math.rad(i * 45)
        local dx = math.sin(angle) * radius
        local dy = math.cos(angle) * radius
        if losHit(x, y, waistZ, x + dx, y + dy, waistZ, ignoreElement) then
            return false
        end
        if losHit(x, y, headZ, x + dx, y + dy, headZ, ignoreElement) then
            return false
        end
    end

    if losHit(x, y, z + 0.15, x, y, headZ + 0.25, ignoreElement) then
        return false
    end

    return true, gz + groundOff
end

local function resolveSafeEjectSpawn(ox, oy, oz, tx, ty, tz, ignoreElement)
    local cfg = Config.eject
    local groundOff = tonumber(cfg.groundOffset) or 0.15

    local primaryX, primaryY, primaryZ = clampSpawnAgainstWalls(ox, oy, oz, tx, ty, tz, ignoreElement)
    local candidates = {
        { primaryX, primaryY, primaryZ },
    }

    for _, scale in ipairs({ 0.8, 0.6, 0.45, 0.3, 0.15 }) do
        candidates[#candidates + 1] = {
            ox + (primaryX - ox) * scale,
            oy + (primaryY - oy) * scale,
            oz + (primaryZ - oz) * scale + groundOff,
        }
    end

    local dirX, dirY = primaryX - ox, primaryY - oy
    local len = math.sqrt(dirX * dirX + dirY * dirY)
    if len > 0.05 then
        local perpX, perpY = -dirY / len, dirX / len
        for _, side in ipairs({ 1, -1 }) do
            for _, dist in ipairs({ 0.9, 1.4, 1.9 }) do
                candidates[#candidates + 1] = {
                    ox + perpX * dist * side,
                    oy + perpY * dist * side,
                    oz + 0.55,
                }
            end
        end
    end

    for _, offset in ipairs({ { 1.1, 0 }, { -1.1, 0 }, { 0, 1.1 }, { 0, -1.1 } }) do
        candidates[#candidates + 1] = { ox + offset[1], oy + offset[2], oz + 0.55 }
    end

    candidates[#candidates + 1] = { ox, oy, oz + 0.95 }

    for i = 1, #candidates do
        local pos = candidates[i]
        local clear, safeZ = isPedSpawnClear(pos[1], pos[2], pos[3], ignoreElement)
        if clear then
            return pos[1], pos[2], safeZ
        end
    end

    return ox, oy, oz + 0.95
end

local function enforceSafeEjectPosition(vehicle, px, py, pz)
    if not px or not py or not pz then
        return px, py, pz
    end

    local ignore = isElement(vehicle) and vehicle or nil
    local clear, safeZ = isPedSpawnClear(px, py, pz, ignore)
    if clear then
        return px, py, safeZ
    end

    local ox, oy, oz = px, py, pz
    if isElement(vehicle) then
        ox, oy, oz = getElementPosition(vehicle)
        oz = oz + 0.4
    end

    return resolveSafeEjectSpawn(ox, oy, oz, px, py, pz, ignore)
end

local function scheduleEjectSafetyCheck(vehicle)
    local ignore = isElement(vehicle) and vehicle or nil

    local function fixIfStuck()
        if isPedInVehicle(localPlayer) then return end

        local x, y, z = getElementPosition(localPlayer)
        local clear = isPedSpawnClear(x, y, z, ignore)
        if clear then return end

        local ox, oy, oz = x, y, z
        if isElement(ignore) then
            ox, oy, oz = getElementPosition(ignore)
            oz = oz + 0.4
        end

        local sx, sy, sz = resolveSafeEjectSpawn(ox, oy, oz, x, y, z, ignore)
        setElementPosition(localPlayer, sx, sy, sz)
        setElementVelocity(localPlayer, 0, 0, 0)
    end

    setTimer(fixIfStuck, 120, 1)
    setTimer(fixIfStuck, 500, 1)
end

local function clampVelocity(fx, fy, fz)
    local cfg = Config.eject
    local maxSpeed = tonumber(cfg.maxSpeed) or 0.72
    local speed = math.sqrt(fx * fx + fy * fy + fz * fz)
    if speed > maxSpeed and speed > 0 then
        local scale = maxSpeed / speed
        return fx * scale, fy * scale, fz * scale
    end
    return fx, fy, fz
end

local function calcEjectVectors(vehicle, force)
    local cfg = Config.eject
    local m = getElementMatrix(vehicle)
    local forward, up, pos = m[2], m[3], m[4]
    local vx, vy, vz = getElementVelocity(vehicle)
    local boost = math.min(0.35, (force or 100) / 450)

    local fx = vx * cfg.inheritVelocity + forward[1] * (cfg.forwardBoost + boost)
    local fy = vy * cfg.inheritVelocity + forward[2] * (cfg.forwardBoost + boost)
    local fz = vz * cfg.inheritVelocity + cfg.upBoost + boost * 0.10

    local speed = math.sqrt(fx * fx + fy * fy + fz * fz)
    if speed < cfg.minSpeed then
        local scale = cfg.minSpeed / math.max(speed, 0.01)
        fx, fy, fz = fx * scale, fy * scale, fz * scale
    end
    fx, fy, fz = clampVelocity(fx, fy, fz)

    local desiredX = pos[1] + forward[1] * cfg.spawnForward + up[1] * cfg.spawnUp
    local desiredY = pos[2] + forward[2] * cfg.spawnForward + up[2] * cfg.spawnUp
    local desiredZ = pos[3] + forward[3] * cfg.spawnForward + up[3] * cfg.spawnUp

    local px, py, pz = resolveSafeEjectSpawn(
        pos[1], pos[2], pos[3] + 0.4,
        desiredX, desiredY, desiredZ,
        vehicle
    )

    -- Si el spawn fue recortado por una pared, reducir impulso hacia esa direccion
    local sdx, sdy = px - pos[1], py - pos[2]
    local wanted = math.sqrt(
        (desiredX - pos[1]) ^ 2 + (desiredY - pos[2]) ^ 2
    )
    local got = math.sqrt(sdx * sdx + sdy * sdy)
    if wanted > 0.3 and got < wanted * 0.65 then
        fx, fy, fz = fx * 0.45, fy * 0.45, math.min(fz, 0.12)
        fx, fy, fz = clampVelocity(fx, fy, fz)
    end

    return px, py, pz, fx, fy, fz
end

local function startMomentum(fx, fy, fz, ms)
    keepFx, keepFy, keepFz = fx, fy, fz
    keepMomentumUntil = getTickCount() + (ms or Config.eject.momentumMs or 280)
end

local function beginEject(vehicle, force, impactSpeedKmh)
    local now = getTickCount()
    if now - lastEject < Config.ejectCooldownMs then return end
    if isExcludedVehicle(vehicle) then return end
    if getPedOccupiedVehicle(localPlayer) ~= vehicle then return end

    local ok, speedKmh = canEjectBySpeed(vehicle, impactSpeedKmh)
    if not ok then return end

    lastEject = now
    stopBeep()
    lastEjectVehicle = vehicle

    local px, py, pz, fx, fy, fz = calcEjectVectors(vehicle, force)
    smashGlassLocal(vehicle, px, py, pz, math.min(40, 15 + math.floor(force / 8)))
    setCameraDrunkLevel(math.min(255, 70 + force / 2))
    setTimer(setCameraDrunkLevel, 800, 1, 0)

    pendingEject = {
        vehicle = vehicle,
        force = force,
        px = px, py = py, pz = pz,
        fx = fx, fy = fy, fz = fz,
        at = now,
    }

    triggerServerEvent('crp_vehicle_crash:requestEject', localPlayer, vehicle, force, px, py, pz, fx, fy, fz, speedKmh)
end

local function hasCrashObstacleAhead(vehicle)
    local px, py, pz = getElementPosition(localPlayer)
    local vx, vy = getElementVelocity(vehicle)
    local vh = math.sqrt(vx * vx + vy * vy)
    local dist = 3.5
    local tx, ty

    if vh > 0.02 then
        tx = px + (vx / vh) * dist
        ty = py + (vy / vh) * dist
    else
        local rz = getPedRotation(localPlayer)
        tx = px + math.sin(math.rad(rz)) * 2
        ty = py + math.cos(math.rad(rz)) * 2
    end

    local tz = getGroundPosition(tx, ty, pz)
    return processLineOfSight(px, py, pz + 1, tx, ty, tz + 1, true, true, true, true, true, false, false, false, vehicle)
end

local function tryDecelerationEject(vehicle)
    if not isElement(vehicle) or isExcludedVehicle(vehicle) then return end
    if isPedDead(localPlayer) or isElementFrozen(vehicle) then return end

    local seat = getPedOccupiedVehicleSeat(localPlayer)
    if seat ~= 0 and seat ~= 1 then return end
    if not hasHardDeceleration() then return end

    local impactKmh = getImpactSpeedKmh(vehicle)
    local ok = canEjectBySpeed(vehicle, impactKmh)
    if not ok then return end
    if not hasCrashObstacleAhead(vehicle) then return end

    local decel = speedTracker.previous - speedTracker.current
    local force = math.max(Config.forceMin or 35, 75 + decel * 420 + impactKmh * 0.15)
    beginEject(vehicle, force, impactKmh)
end

local crashRenderActive = false

local function onCrashVehicleRender()
    if CrpMiscPerf and CrpMiscPerf.shouldRun and not CrpMiscPerf.shouldRun("crp_misc.crash.vehicle", 1) then
        return
    end

    local now = getTickCount()
    local veh = getPedOccupiedVehicle(localPlayer)

    if veh and not isExcludedVehicle(veh) then
        sampleVehicleSpeed(veh)
        tryDecelerationEject(veh)
    else
        resetSpeedTracker()
    end

    if now > keepMomentumUntil then
        return
    end
    if isPedInVehicle(localPlayer) then return end

    local cx, cy, cz = getElementVelocity(localPlayer)
    local cur = math.sqrt(cx * cx + cy * cy + cz * cz)
    local want = math.sqrt(keepFx * keepFx + keepFy * keepFy + keepFz * keepFz)
    local keep = tonumber(Config.eject.momentumKeep) or 0.55
    if cur < want * keep then
        setElementVelocity(localPlayer, keepFx * 0.85, keepFy * 0.85, math.max(keepFz * 0.7, cz))
    end
end

local function setCrashRender(active)
    if active and not crashRenderActive then
        crashRenderActive = true
        addEventHandler('onClientRender', root, onCrashVehicleRender, false, 'high')
    elseif not active and crashRenderActive then
        -- Mantener 1 frame-path si aún hay momentum de eyección
        if getTickCount() <= keepMomentumUntil then
            return
        end
        crashRenderActive = false
        removeEventHandler('onClientRender', root, onCrashVehicleRender)
    end
end

-- Si momentum sigue, el render se queda; limpia cuando acaba
setTimer(function()
    if crashRenderActive and not getPedOccupiedVehicle(localPlayer) and getTickCount() > keepMomentumUntil then
        crashRenderActive = false
        removeEventHandler('onClientRender', root, onCrashVehicleRender)
    end
end, 500, 0)

addEventHandler('onClientPlayerVehicleExit', localPlayer, function(vehicle, seat, jacker, forcedByScript)
    stopBeep()
    resetSpeedTracker()
    setCrashRender(false)
    if not pendingEject then return end
    if pendingEject.vehicle ~= vehicle then return end

    local p = pendingEject
    pendingEject = nil

    local ox, oy, oz = getElementPosition(vehicle)
    local px, py, pz = enforceSafeEjectPosition(vehicle, p.px, p.py, p.pz)
    local fx, fy, fz = clampVelocity(p.fx, p.fy, p.fz)

    setElementPosition(localPlayer, px, py, pz)
    setElementRotation(localPlayer, 35, 0, select(3, getElementRotation(vehicle)))
    setElementVelocity(localPlayer, fx, fy, fz)
    setPedAnimation(localPlayer, Config.anim.flyBlock, Config.anim.flyName, -1, false, true, false, false)
    startMomentum(fx, fy, fz, Config.eject.momentumMs or 280)
    setCrashRender(true)
    scheduleEjectSafetyCheck(vehicle)
end)

addEvent('crp_vehicle_crash:applyEject', true)
addEventHandler('crp_vehicle_crash:applyEject', root, function(px, py, pz, fx, fy, fz, force)
    if source ~= localPlayer then return end
    pendingEject = nil

    if isPedInVehicle(localPlayer) then return end

    if px then
        px, py, pz = enforceSafeEjectPosition(lastEjectVehicle, px, py, pz)
        setElementPosition(localPlayer, px, py, pz)
    end
    if fx then
        fx, fy, fz = clampVelocity(fx, fy, fz)
        setElementVelocity(localPlayer, fx, fy, fz)
        startMomentum(fx, fy, fz, Config.eject.momentumMs or 280)
    end
    setPedAnimation(localPlayer, Config.anim.flyBlock, Config.anim.flyName, -1, false, true, false, false)
    if px and py and pz then
        fxAddGlass(px, py, pz + 0.2, 200, 220, 255, 190, 0.14, 18)
    end
    scheduleEjectSafetyCheck(lastEjectVehicle)
end)

addEvent('crp_vehicle_crash:ejectFX', true)
addEventHandler('crp_vehicle_crash:ejectFX', root, function(vehicle, x, y, z, force)
    if source == localPlayer then return end
    if isElement(vehicle) and getElementType(vehicle) == 'vehicle' then
        smashGlassLocal(vehicle, x, y, z, math.min(35, 12 + math.floor((force or 100) / 10)))
    elseif x and y and z then
        fxAddGlass(x, y, z + 0.2, 200, 220, 255, 190, 0.14, 18)
    end
    local s = playSound3D('modules/vehicle_crash/sounds/alertaCinto.mp3', x, y, z, false)
    if s then
        setSoundMaxDistance(s, 45)
        setSoundVolume(s, 0.4)
    end
end)

addEvent('crp_vehicle_crash:playSound', true)
addEventHandler('crp_vehicle_crash:playSound', root, function(path, volume)
    local sound = playSound(path, false)
    if sound and volume then
        setSoundVolume(sound, volume)
    end
end)

addEventHandler('onClientVehicleCollision', root, function(collider, force, bodyPart, x, y, z, nx, ny, nz)
    local vehicle = getPedOccupiedVehicle(localPlayer)
    if source ~= vehicle then return end
    if isExcludedVehicle(vehicle) then return end

    local seat = getPedOccupiedVehicleSeat(localPlayer)
    if seat ~= 0 and seat ~= 1 then return end

    local impactKmh = getImpactSpeedKmh(vehicle)
    local hasSeatbelt = getElementData(localPlayer, 'Cinto') or false
    if not Config.canEjectAtSpeed(vehicle, hasSeatbelt, impactKmh) then return end

    force = tonumber(force) or 0
    local baseMin = Config.forceMin or 35
    local minForce = getMinCollisionForce()
    local pingFactor = getPingCompensation()

    if force < baseMin then
        if pingFactor > 0 and impactKmh <= Config.getEjectSpeedThreshold(hasSeatbelt) + 15 then
            return
        end
        force = math.max(baseMin, 70 + impactKmh * 0.2)
    elseif force < minForce then
        return
    end

    local m = getElementMatrix(vehicle)
    local forwardDot = (nx or 0) * m[2][1] + (ny or 0) * m[2][2] + (nz or 0) * m[2][3]
    if forwardDot > 0.35 and force < (Config.heavyForce or 120) then
        if impactKmh <= Config.getEjectSpeedThreshold(hasSeatbelt) then
            return
        end
    end

    beginEject(vehicle, force, impactKmh)
end)

addEventHandler('onClientPlayerVehicleEnter', localPlayer, function(vehicle, seat)
    pendingEject = nil
    trackedVehicle = vehicle
    resetSpeedTracker()
    sampleVehicleSpeed(vehicle)
    syncSeatbeltBeep()
    setCrashRender(true)
    -- Por si elementData Cinto tarda en sincronizar desde el servidor
    setTimer(syncSeatbeltBeep, 150, 1)
    setTimer(syncSeatbeltBeep, 500, 1)
end)

addEventHandler('onClientElementDataChange', localPlayer, function(dataName)
    if dataName ~= 'Cinto' then return end
    syncSeatbeltBeep()
end)

addEventHandler('onClientPlayerWasted', localPlayer, function()
    stopBeep()
    endKnockoutClient()
end)

addEventHandler('onClientPlayerSpawn', localPlayer, function()
    stopBeep()
    setTimer(syncSeatbeltBeep, 300, 1)
end)

addEventHandler('onClientResourceStart', resourceRoot, function()
    setTimer(syncSeatbeltBeep, 250, 1)
end)

addEventHandler('onClientElementDestroy', root, function()
    if getElementType(source) ~= 'vehicle' then return end
    if source == trackedVehicle then
        stopBeep()
    elseif isBeepPlaying() and not getPedOccupiedVehicle(localPlayer) then
        stopBeep()
    end
end)

addCommandHandler('Colocar/retirar cinto', function()
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh or isExcludedVehicle(veh) then return end
    triggerServerEvent('CRP-Cinto', localPlayer, localPlayer)
end)

bindKey(Config.seatbeltKey, 'down', 'Colocar/retirar cinto')
