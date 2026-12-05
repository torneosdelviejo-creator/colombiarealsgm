--[[
    crp_tactical_recoil — Cliente
    Apuntado nativo GTA + recoil (cámara/spread). Sin tocar movimiento ni aim_weapon.
]]

if type(TAC_RECOIL) ~= "table" then
    outputDebugString("[crp_tactical_recoil] TAC_RECOIL no cargó.", 1)
    return
end

local gameplayMode = TAC_RECOIL.isGameplayMode()
local M = TAC_RECOIL.RECOIL_MULTIPLIER

local recoilState = {}
local sprayIndex = {}
local fireHold = {}
local lastRecSync = 0
local lastNoAmmoCleanupKey = nil

local RELEASE_CONTROLS = {
    "fire", "aim_weapon", "action",
}

local suppressCacheTick = 0
local suppressCacheValue = false

local function isRecoilSuppressed(player)
    if not isElement(player) then
        return false
    end
    -- Cache local: evita export items + elementData cada PreRender.
    if player == localPlayer then
        local now = getTickCount()
        if now - suppressCacheTick < 200 then
            return suppressCacheValue
        end
        suppressCacheTick = now
    end
    local suppressed = false
    if getElementData(player, "gummyBuff") == true then
        local endAt = tonumber(getElementData(player, "gummyBuffEnd"))
        if not endAt then
            suppressed = true
        elseif endAt > 1000000000 then
            suppressed = endAt > os.time()
        else
            suppressed = endAt > getTickCount()
        end
    elseif player == localPlayer then
        local itemsRes = getResourceFromName("items")
        if itemsRes and getResourceState(itemsRes) == "running" then
            local ok, active = pcall(function()
                return exports.items:isGummyBuffActive()
            end)
            if ok and active then
                suppressed = true
            end
        end
    end
    if player == localPlayer then
        suppressCacheValue = suppressed
    end
    return suppressed
end

local recoilSuppressionLocked = false

local getWeaponSlotAmmo, hasUsableAmmo, getRecoil, syncSpreadToServer
local restoreCamera, releaseStuckPedControls, cleanupRecoilState, forceRecoilSuppressed
local attachRecoilRender, detachRecoilRender
local ensureHudCrosshair, isExternalCameraActive, canUseRecoil, isAimingADS, shouldApplyRecoil, hasActiveRecoil
local customCrosshairActive = false
local scrW, scrH = guiGetScreenSize()
local lastVehicleWeaponActive = false
local lastVehicleShakeTick = 0
local VEHICLE_SHAKE_COOLDOWN_MS = 150

local function isVehicleWeaponActive(player)
    player = player or localPlayer
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if not getPedOccupiedVehicle(player) then
        return false
    end
    if isPedDoingGangDriveby(player) then
        return true
    end
    local weapon = getPedWeapon(player) or 0
    if not TAC_RECOIL.isFirearm(weapon) then
        return false
    end
    return getPedWeaponSlot(player) ~= 0
end

-- No tocar cámara: freecam, UIs con matrix (conce, barber, ropa, etc.).
-- En vehículo solo bloquear si NO tiene arma activa (drive-by / realdriveby).
local externalCamCacheTick = 0
local externalCamCacheValue = false

isExternalCameraActive = function()
    local now = getTickCount()
    if now - externalCamCacheTick < 100 then
        return externalCamCacheValue
    end
    externalCamCacheTick = now
    local active = false
    if isElement(localPlayer) then
        if getElementData(localPlayer, "freecam.enabled") == true
            or getElementData(localPlayer, "spec") == true
            or getElementData(localPlayer, "toto.dealerOpen") == true then
            active = true
        else
            local veh = getPedOccupiedVehicle(localPlayer)
            if veh and isElement(veh) and not isVehicleWeaponActive(localPlayer) then
                active = true
            else
                -- setCameraMatrix (conce, barber, etc.): sin target. En drive-by también puede ser false.
                local camTarget = getCameraTarget()
                if camTarget == false and not isVehicleWeaponActive(localPlayer) then
                    active = true
                end
            end
        end
    end
    externalCamCacheValue = active
    return active
end

local function clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function lerpValue(cur, tgt, factor, maxStep)
    local diff = tgt - cur
    local step = diff * factor
    if step > maxStep then step = maxStep elseif step < -maxStep then step = -maxStep end
    return cur + step
end

getWeaponSlotAmmo = function(player, weaponId)
    local slot = getSlotFromWeapon(weaponId)
    if not slot then
        return 0
    end
    return getPedTotalAmmo(player, slot) or 0
end

hasUsableAmmo = function(player, weaponId)
    if not TAC_RECOIL.isFirearm(weaponId) then
        return false
    end
    -- Mismo criterio que items: con 1 bala no se puede disparar (recarga con R).
    return getWeaponSlotAmmo(player, weaponId) > 1
end

getRecoil = function(player)
    if not recoilState[player] then
        recoilState[player] = {
            x = 0, y = 0, shake = 0, spread = 0, burst = 0,
            velX = 0, velY = 0, swayX = 0, swayY = 0,
            activeWeapon = 0,
        }
    end
    return recoilState[player]
end

hasActiveRecoil = function(player)
    local rec = getRecoil(player)
    if rec.spread > 0.15 or rec.shake > 0.04 or math.abs(rec.x) > 0.05 or math.abs(rec.y) > 0.05 then
        return true
    end
    if fireHold[player] and getTickCount() - fireHold[player] < 900 then
        return true
    end
    return false
end

syncSpreadToServer = function(weaponId, spreadLevel, adsMult, reset)
    if not TAC_RECOIL.ENABLE_WEAPON_SPREAD then return end
    triggerServerEvent("tacrecoil:spread", localPlayer, weaponId, spreadLevel or 0, adsMult or 1, reset == true)
end

restoreCamera = function()
    setCameraDrunkLevel(0)
    if isExternalCameraActive() then
        return
    end
    -- Solo restaurar target al ped a pie; en vehículo/freecam rompe la vista
    if isElement(localPlayer) and not getPedOccupiedVehicle(localPlayer) and getCameraTarget() ~= localPlayer then
        setCameraTarget(localPlayer)
    end
end

-- Solo al iniciar/parar resource: limpia look analog forzado, no tocar WASD
releaseStuckPedControls = function()
    if not isElement(localPlayer) then
        return
    end
    for i = 1, #RELEASE_CONTROLS do
        setPedControlState(localPlayer, RELEASE_CONTROLS[i], false)
    end
    setPedAnalogControlState(localPlayer, "look_left_right", 0, true)
    setPedAnalogControlState(localPlayer, "look_up_down", 0, true)
    toggleControl("aim_weapon", true)
    toggleControl("fire", true)
    toggleControl("action", true)
    toggleControl("forwards", true)
    toggleControl("backwards", true)
    toggleControl("left", true)
    toggleControl("right", true)
    toggleControl("walk", true)
    toggleControl("sprint", true)
    toggleControl("jump", true)
    toggleControl("crouch", true)
    toggleControl("next_weapon", true)
    toggleControl("previous_weapon", true)
end

local lastCrosshairWant = nil
local crosshairCheckTick = 0

ensureHudCrosshair = function()
    local now = getTickCount()
    if now - crosshairCheckTick < 200 and lastCrosshairWant ~= nil then
        return
    end
    crosshairCheckTick = now

    local wantVisible = true
    if TAC_RECOIL.ENABLE_CUSTOM_CROSSHAIR and customCrosshairActive then
        wantVisible = false
    elseif getElementData(localPlayer, "crp_miras:hideCrosshair") == true then
        wantVisible = false
    end
    if lastCrosshairWant == wantVisible then
        return
    end
    lastCrosshairWant = wantVisible
    setPlayerHudComponentVisible("crosshair", wantVisible)
end

-- Crosshair custom desactivado (mira = crp_miras). Sin onClientRender muerto.

cleanupRecoilState = function(weaponId)
    weaponId = tonumber(weaponId) or getPedWeapon(localPlayer)

    local rec = getRecoil(localPlayer)
    rec.x, rec.y = 0, 0
    rec.velX, rec.velY = 0, 0
    rec.spread, rec.shake = 0, 0
    rec.swayX, rec.swayY = 0, 0
    rec.burst = 0
    sprayIndex[localPlayer] = 0
    fireHold[localPlayer] = nil

    if TAC_RECOIL.isFirearm(weaponId) then
        syncSpreadToServer(weaponId, 0, 1, true)
    end

    restoreCamera()
    ensureHudCrosshair()

    setElementData(localPlayer, TAC_RECOIL.DATA_SHOOTING, false, false)
    setElementData(localPlayer, TAC_RECOIL.DATA_ENABLED, false, false)
    setElementData(localPlayer, TAC_RECOIL.DATA_RECOIL_X, 0, false)
    setElementData(localPlayer, TAC_RECOIL.DATA_RECOIL_Y, 0, false)
end

forceRecoilSuppressed = function()
    if not recoilSuppressionLocked then
        cleanupRecoilState(getPedWeapon(localPlayer))
        recoilSuppressionLocked = true
    end
    setCameraDrunkLevel(0)
    if type(resetShakeCamera) == "function" then
        resetShakeCamera()
    end
end

local function releaseRecoilSuppression()
    recoilSuppressionLocked = false
end

canUseRecoil = function(player)
    if isRecoilSuppressed(player) then
        return false
    end
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end
    if player == localPlayer and isExternalCameraActive() then
        return false
    end
    if isPedDead(player) then return false end
    if getPedOccupiedVehicle(player) and not isVehicleWeaponActive(player) then
        return false
    end
    if isPedWearingJetpack(player) then return false end
    if getElementData(player, "apuntar:dedo") then return false end
    local weapon = getPedWeapon(player)
    if not TAC_RECOIL.isFirearm(weapon) then return false end
    if player == localPlayer and not hasUsableAmmo(player, weapon) then
        return false
    end
    return true
end

isAimingADS = function(player)
    if player == localPlayer then
        if isVehicleWeaponActive(localPlayer) then
            return true
        end
        return getPedControlState(localPlayer, "aim_weapon")
    end
    return getElementData(player, TAC_RECOIL.DATA_SHOOTING) == true
end

shouldApplyRecoil = function(player)
    if not canUseRecoil(player) then
        return false
    end

    if TAC_RECOIL.RECOIL_ALWAYS_ON then
        if TAC_RECOIL.RECOIL_REQUIRES_AIM and not isAimingADS(player) then
            return hasActiveRecoil(player)
        end
        return true
    end

    local aiming = isAimingADS(player)
    local firing = player == localPlayer and getPedControlState(localPlayer, "fire")
    local active = hasActiveRecoil(player)

    if TAC_RECOIL.RECOIL_REQUIRES_AIM then
        return aiming and (firing or active)
    end

    return aiming or firing or active
end

local function getBreathSway()
    local t = getTickCount() * 0.001
    return math.sin(t * 0.85) * TAC_RECOIL.BREATH_SWAY_AMP,
           math.sin(t * 0.62) * TAC_RECOIL.BREATH_SWAY_AMP * 0.6
end

local function getSprayOffset(weaponId, index)
    if isRecoilSuppressed(localPlayer) then
        return 0, 0
    end
    if weaponId == 30 and TAC_RECOIL.AK30_ALTERNATE_STRAFE_PATTERN then
        -- Alterna izquierda/derecha en cada bala: L-R-L-R...
        local side = (index % 2 == 0) and 1 or -1
        local mag = tonumber(TAC_RECOIL.AK30_PATTERN_SIDE) or 1.0
        return side * mag, 1.0
    end
    local pattern = TAC_RECOIL.SPRAY_PATTERNS[weaponId]
    if pattern then
        local i = (index % #pattern) + 1
        return pattern[i][1], pattern[i][2]
    end
    local w = TAC_RECOIL.getWeaponConfig(weaponId)
    return math.sin(index * 0.75) * w.recoilSide * 0.18, 1 + index * 0.03
end

local function applyShot(player, firedWeapon)
    if isRecoilSuppressed(player) then
        return
    end
    local weaponId = TAC_RECOIL.resolveWeaponId(player, firedWeapon)
    if not TAC_RECOIL.isFirearm(weaponId) then
        return
    end

    local wcfg = TAC_RECOIL.getWeaponConfig(weaponId)
    local rec = getRecoil(player)
    rec.activeWeapon = weaponId
    local ads = isAimingADS(player)
    local adsMult = ads and 1.0 or 0.72

    sprayIndex[player] = (sprayIndex[player] or 0) + 1
    local pSide, pUp = getSprayOffset(weaponId, sprayIndex[player])

    local randSide = (0.5 + math.random() * 0.4)
    local randUp = (0.8 + math.random() * 0.2)
    if weaponId == 30 and TAC_RECOIL.AK30_ALTERNATE_STRAFE_PATTERN then
        -- Sin aleatoriedad para que sea exactamente L-R-L-R.
        randSide = 1.0
        randUp = 1.0
    end

    local sideKick = wcfg.recoilSide * M * adsMult * randSide * pSide
    local upKick = wcfg.recoilUp * M * adsMult * pUp * randUp
    if weaponId == 30 and TAC_RECOIL.AK30_DISABLE_UP_KICK then
        upKick = 0
    end

    if weaponId == 30 and TAC_RECOIL.AK30_ALTERNATE_STRAFE_PATTERN then
        -- Para evitar "círculos": no acumular lateral; el vertical se usa solo para el brinco de cámara.
        rec.x = sideKick
        rec.y = 0
    else
        rec.x = rec.x + sideKick
        rec.y = rec.y + upKick
    end
    rec.shake = math.min(3, rec.shake + wcfg.bodyShake * 0.25 * M)
    rec.spread = math.min(
        TAC_RECOIL.SPREAD_MAX_LEVEL,
        rec.spread + (wcfg.recoilSide + wcfg.recoilUp) * TAC_RECOIL.SPREAD_BUILD_RATE
    )
    rec.burst = rec.burst + 1
    fireHold[player] = getTickCount()

    if player == localPlayer then
        local spreadMult = ads and 1.0 or TAC_RECOIL.SPREAD_HIP_FIRE_MULT
        syncSpreadToServer(weaponId, rec.spread, spreadMult, false)
        setElementData(localPlayer, TAC_RECOIL.DATA_SHOOTING, true, false)
        setElementData(localPlayer, TAC_RECOIL.DATA_ENABLED, true, false)
        setElementData(localPlayer, TAC_RECOIL.DATA_RECOIL_X, rec.x, false)
        setElementData(localPlayer, TAC_RECOIL.DATA_RECOIL_Y, rec.y, false)

        -- setCameraDrunkLevel no se nota en drive-by; shakeCamera con fuerza baja y cooldown.
        if isVehicleWeaponActive(localPlayer) and type(shakeCamera) == "function" then
            local now = getTickCount()
            local cooldown = wcfg.auto and VEHICLE_SHAKE_COOLDOWN_MS or 110
            if now - lastVehicleShakeTick >= cooldown then
                lastVehicleShakeTick = now
                local autoMult = wcfg.auto and 0.55 or 0.85
                local force = clamp((math.abs(sideKick) + math.abs(upKick) + wcfg.bodyShake) * 0.025 * autoMult, 0.025, 0.12)
                local px, py, pz = getElementPosition(localPlayer)
                shakeCamera(force, px, py, pz)
            end
        end
    end
end

local function updateRecoil(player, dt, weaponId)
    local rec = getRecoil(player)
    local wcfg = TAC_RECOIL.getWeaponConfig(weaponId)
    local recovery = wcfg.recovery ^ (dt / 16.67)

    rec.x = rec.x * recovery
    rec.y = rec.y * recovery
    rec.shake = rec.shake * (recovery * 0.97)
    rec.spread = rec.spread * (recovery * 0.95)
    rec.velX = rec.velX * (recovery * 0.92)
    rec.velY = rec.velY * (recovery * 0.92)

    if player == localPlayer and isAimingADS(localPlayer) then
        local bx, by = getBreathSway()
        rec.swayX = bx + rec.x * 0.15
        rec.swayY = by + rec.y * 0.12
    else
        rec.swayX = rec.swayX * 0.9
        rec.swayY = rec.swayY * 0.9
    end

    if fireHold[player] and getTickCount() - fireHold[player] > 140 then
        rec.burst = math.max(0, rec.burst - dt * 0.005)
        if rec.burst < 0.4 then
            sprayIndex[player] = 0
            if player == localPlayer then
                syncSpreadToServer(weaponId, 0, 1, true)
                setElementData(localPlayer, TAC_RECOIL.DATA_SHOOTING, false, false)
            end
        end
    end

    if player ~= localPlayer then
        local rx = tonumber(getElementData(player, TAC_RECOIL.DATA_RECOIL_X)) or 0
        local ry = tonumber(getElementData(player, TAC_RECOIL.DATA_RECOIL_Y)) or 0
        rec.x = lerpValue(rec.x, rx, 0.3, 6)
        rec.y = lerpValue(rec.y, ry, 0.3, 6)
    end

    return rec
end

local lastWrittenRx, lastWrittenRy

local function applyCameraKick(_rec)
    -- Intencionalmente vacío: empujar look_left_right/look_up_down con setPedAnalogControlState
    -- bloquea WASD mientras apuntas y disparas (bug de MTA). El recoil visual va en crp_miras.
end

local function applyCameraRecoil(rec)
    if isRecoilSuppressed(localPlayer) then
        setCameraDrunkLevel(0)
        return
    end
    if isExternalCameraActive() then
        setCameraDrunkLevel(0)
        return
    end
    if not shouldApplyRecoil(localPlayer) then
        setCameraDrunkLevel(0)
        return
    end

    ensureHudCrosshair()
    -- Solo escribir elementData si cambió (evita spam por PreRender).
    if not lastWrittenRx or math.abs(lastWrittenRx - rec.x) > 0.02 then
        setElementData(localPlayer, TAC_RECOIL.DATA_RECOIL_X, rec.x, false)
        lastWrittenRx = rec.x
    end
    if not lastWrittenRy or math.abs(lastWrittenRy - rec.y) > 0.02 then
        setElementData(localPlayer, TAC_RECOIL.DATA_RECOIL_Y, rec.y, false)
        lastWrittenRy = rec.y
    end

    -- En vehículo el temblor va por shakeCamera (por tiro); drunk no se percibe.
    if isVehicleWeaponActive(localPlayer) then
        setCameraDrunkLevel(0)
        return
    end

    local firing = getPedControlState(localPlayer, "fire")
    local allowDrunk = TAC_RECOIL.ENABLE_CAMERA_SWAY
        and (not TAC_RECOIL.DRUNK_ONLY_WHILE_FIRING or firing)

    if allowDrunk then
        local drunk = clamp(
            (rec.shake + math.abs(rec.x) * 0.35 + math.abs(rec.y) * 0.2 + rec.spread * 0.08)
                * TAC_RECOIL.CAM_SWAY_DRUNK_SCALE,
            0, 255
        )
        setCameraDrunkLevel(drunk)
    else
        setCameraDrunkLevel(0)
    end
end

local function syncRecoilToServer()
    if not shouldApplyRecoil(localPlayer) then return end
    local now = getTickCount()
    if now - lastRecSync < TAC_RECOIL.RECOIL_SYNC_MS then return end
    lastRecSync = now
    local rec = getRecoil(localPlayer)
    triggerServerEvent("tacrecoil:syncRecoil", localPlayer, rec.x, rec.y, isAimingADS(localPlayer))
end

addEvent("tacrecoil:suppress", true)
addEventHandler("tacrecoil:suppress", localPlayer, function()
    recoilSuppressionLocked = false
    forceRecoilSuppressed()
end)

addEventHandler("onClientPlayerWeaponFire", root, function(weapon, ammo)
    if source == localPlayer then
        attachRecoilRender()
    end
    if not isElement(source) or getElementType(source) ~= "player" then return end

    if isRecoilSuppressed(source) then
        if source == localPlayer then
            forceRecoilSuppressed()
        end
        return
    end

    if source == localPlayer and TAC_RECOIL.isFirearm(weapon) then
        local left = tonumber(ammo) or getWeaponSlotAmmo(localPlayer, weapon)
        if left < 1 then
            cleanupRecoilState(weapon)
            return
        end
    end

    if not shouldApplyRecoil(source) and source == localPlayer then
        if canUseRecoil(source) then
            applyShot(source, weapon)
        end
        return
    end

    if not shouldApplyRecoil(source) then return end
    applyShot(source, weapon)

    if source == localPlayer and TAC_RECOIL.isFirearm(weapon) then
        local left = tonumber(ammo) or getWeaponSlotAmmo(localPlayer, weapon)
        if left <= 1 then
            setTimer(function()
                if isElement(localPlayer) and getPedWeapon(localPlayer) == weapon then
                    if getWeaponSlotAmmo(localPlayer, weapon) <= 1 then
                        cleanupRecoilState(weapon)
                    end
                end
            end, 150, 1)
        end
    end
end)

addEvent("tacrecoil:applyRecoil", true)
addEventHandler("tacrecoil:applyRecoil", localPlayer, function(weaponId)
    if canUseRecoil(localPlayer) then
        applyShot(localPlayer, tonumber(weaponId) or getPedWeapon(localPlayer))
    end
end)

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function(prevWeapon, newWeapon)
    if TAC_RECOIL.isFirearm(prevWeapon) then
        cleanupRecoilState(prevWeapon)
    end

    local rec = getRecoil(localPlayer)
    rec.activeWeapon = TAC_RECOIL.resolveWeaponId(localPlayer, newWeapon)

    if not TAC_RECOIL.isFirearm(newWeapon) or not hasUsableAmmo(localPlayer, newWeapon) then
        cleanupRecoilState(newWeapon)
    end

    triggerServerEvent("tacrecoil:resetSpread", localPlayer)
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    restoreCamera()
    ensureHudCrosshair()
end)

addEventHandler("onClientPlayerVehicleExit", localPlayer, function()
    cleanupRecoilState(getPedWeapon(localPlayer))
    lastVehicleWeaponActive = false
    lastVehicleShakeTick = 0
    setCameraDrunkLevel(0)
    if type(resetShakeCamera) == "function" then
        resetShakeCamera()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    local function bootClientControls()
        if not isExternalCameraActive() then
            releaseStuckPedControls()
            restoreCamera()
        else
            setCameraDrunkLevel(0)
        end
        lastCrosshairWant = nil
        ensureHudCrosshair()
    end
    bootClientControls()
    -- Tras el boot masivo otros resources pueden pisar aim_weapon / cámara.
    setTimer(bootClientControls, 2000, 1)
    setTimer(bootClientControls, 7000, 1)
    outputDebugString("[crp_tactical_recoil] Apuntado nativo + recoil (sin hacks de movimiento).", 3)
end)

local recoilRenderAttached = false

local function recoilRenderNeeded()
    if not isElement(localPlayer) then
        return false
    end
    if isRecoilSuppressed(localPlayer) then
        return false
    end
    local weaponId = getPedWeapon(localPlayer)
    local firearm = TAC_RECOIL.isFirearm(weaponId)
    local vehicleWeaponActive = isVehicleWeaponActive(localPlayer)
    if hasActiveRecoil(localPlayer) then
        return true
    end
    if not firearm and not vehicleWeaponActive then
        return false
    end
    return getPedControlState(localPlayer, "aim_weapon")
        or getPedControlState(localPlayer, "fire")
end

local function onRecoilPreRender()
    local weaponId = getPedWeapon(localPlayer)
    local firearm = TAC_RECOIL.isFirearm(weaponId)
    local vehicleWeaponActive = isVehicleWeaponActive(localPlayer)
    local activeKick = hasActiveRecoil(localPlayer)

    if not recoilRenderNeeded() then
        if vehicleWeaponActive ~= lastVehicleWeaponActive then
            lastVehicleWeaponActive = vehicleWeaponActive
        end
        setCameraDrunkLevel(0)
        detachRecoilRender()
        return
    end

    if isRecoilSuppressed(localPlayer) then
        forceRecoilSuppressed()
        detachRecoilRender()
        return
    end

    if vehicleWeaponActive ~= lastVehicleWeaponActive then
        if lastVehicleWeaponActive and not vehicleWeaponActive then
            cleanupRecoilState(getPedWeapon(localPlayer))
            if type(resetShakeCamera) == "function" then
                resetShakeCamera()
            end
        end
        lastVehicleWeaponActive = vehicleWeaponActive
    end

    if isExternalCameraActive() then
        setCameraDrunkLevel(0)
        detachRecoilRender()
        return
    end

    ensureHudCrosshair()

    if firearm and getWeaponSlotAmmo(localPlayer, weaponId) < 1 then
        local key = tostring(weaponId) .. "_" .. getPedWeaponSlot(localPlayer)
        if lastNoAmmoCleanupKey ~= key then
            cleanupRecoilState(weaponId)
            lastNoAmmoCleanupKey = key
        end
        setCameraDrunkLevel(0)
        detachRecoilRender()
        return
    end
    lastNoAmmoCleanupKey = nil

    if shouldApplyRecoil(localPlayer) then
        weaponId = TAC_RECOIL.resolveWeaponId(localPlayer, weaponId)
        local rec = updateRecoil(localPlayer, 16, weaponId)
        applyCameraRecoil(rec)
        syncRecoilToServer()
    else
        restoreCamera()
        if not activeKick then
            detachRecoilRender()
        end
    end

    -- Salvaguarda: nunca dejar WASD deshabilitado por otro script mientras usas armas.
    if firearm and (isAimingADS(localPlayer) or getPedControlState(localPlayer, "fire") or vehicleWeaponActive) then
        toggleControl("forwards", true)
        toggleControl("backwards", true)
        toggleControl("left", true)
        toggleControl("right", true)
        toggleControl("walk", true)
        toggleControl("sprint", true)
        toggleControl("jump", true)
        toggleControl("crouch", true)
    end
end

attachRecoilRender = function()
    if recoilRenderAttached then
        return
    end
    addEventHandler("onClientPreRender", root, onRecoilPreRender)
    recoilRenderAttached = true
end

detachRecoilRender = function()
    if not recoilRenderAttached then
        return
    end
    removeEventHandler("onClientPreRender", root, onRecoilPreRender)
    recoilRenderAttached = false
end

bindKey("aim_weapon", "down", attachRecoilRender)
bindKey("fire", "down", attachRecoilRender)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName == "gummyBuff" then
        if getElementData(localPlayer, "gummyBuff") == true then
            forceRecoilSuppressed()
        else
            releaseRecoilSuppression()
            cleanupRecoilState(getPedWeapon(localPlayer))
        end
    elseif dataName == "freecam.enabled" or dataName == "spec" or dataName == "toto.dealerOpen" then
        if isExternalCameraActive() then
            setCameraDrunkLevel(0)
        else
            restoreCamera()
        end
    elseif dataName == "apuntar:dedo" then
        cleanupRecoilState(getPedWeapon(localPlayer))
        triggerServerEvent("tacrecoil:resetSpread", localPlayer)
        releaseStuckPedControls()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    detachRecoilRender()
    if TAC_RECOIL.isFirearm(getPedWeapon(localPlayer)) then
        syncSpreadToServer(getPedWeapon(localPlayer), 0, 1, true)
    end
    releaseStuckPedControls()
    restoreCamera()
    ensureHudCrosshair()
end)

if not gameplayMode then
    bindKey("mouse2", "down", function()
        if getPedOccupiedVehicle(localPlayer) or isPedDucked(localPlayer) then return end
        if not TAC_RECOIL.isFirearm(getPedWeapon(localPlayer)) then return end
        triggerServerEvent("tacrecoil:requestStart", localPlayer)
    end)
    bindKey("mouse2", "up", function()
        triggerServerEvent("tacrecoil:requestStop", localPlayer)
    end)
end
