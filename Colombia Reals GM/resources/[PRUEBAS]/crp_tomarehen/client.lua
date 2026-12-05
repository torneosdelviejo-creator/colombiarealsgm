local rehens = {} -- [kidnapper] = victim
local kidnappedBy = nil -- kidnapper element when local player is victim
local activeKidnaps = {} -- [kidnapper] = victim for observer sync/cleanup
local vehicleKidnapStates = {} -- [kidnapper] = true when seat mode is active
local noCollisionVictims = {} -- [victim] = true when collisions disabled by this resource
local releaseCooldownByKidnapper = {} -- [kidnapper] = tick until syncVisual must be ignored

-- Idle-zero PreRender (tabla: nunca queda upvalue nil)
local KidnapIdle = {
    attached = false,
    sync = function() end,
}

local bindSoltar = "q"
local movementDisabled = false
local offsetX, offsetY, offsetZ = -0.05, 0.4, -0.05
local customBlockName = "crp_tomarehen_kidnap"
-- Duración (ms) de "otage_start" en KIDNAPING.ifp; ajusta si el clip es más corto/largo.
local OTAGE_RELEASE_START_MS = 3000

local hostagePostReleaseActive = false
local hostageReleaseStartTimer = nil
-- Timers para otage_start -> otage_idle en el ped del rehén visto por otros clientes
local remoteHostageReleaseTimerByVictim = {}

local victimLockedControls = {
    "forwards", "backwards", "left", "right", "jump", "sprint", "crouch",
    "aim_weapon", "fire", "action", "enter_exit", "next_weapon", "previous_weapon"
}

local blockedHostageKeys = {
    -- Z queda libre para voz (voiceptt)
    t = true,
    b = true,
    o = true,
    u = true,
    y = true,
    r = true,
    ["."] = true,
    f6 = true,
    space = true,
    x = true,
    mouse1 = true,
    mouse2 = true,
    lctrl = true,
    rctrl = true,
    lalt = true,
    ralt = true,
    f = true,
}

local kidnapperLockedControls = {
    "jump", "sprint", "crouch", "aim_weapon", "fire", "action", "enter_exit", "next_weapon", "previous_weapon"
}

-- Variantes que crp_anims_02 también reemplaza (ped.ifp); hay que pisarlas todas.
local PED_IDLE_ANIMS = {
    "idle_stance", "IDLE_stance",
    "idle_armed", "IDLE_armed",
    "Gun_stand",
    "Turn_L", "Turn_R", "turn_180",
}

-- Todos los slots de andar/correr/jog que usa GTA + crp_anims_02.
local PED_WALK_ANIMS = {
    "WALK_player", "walk_player",
    "WALK_armed", "walk_armed",
    "WALK_civi", "WALK_csaw", "WALK_drunk", "WALK_fat", "WALK_fatold",
    "WALK_gang1", "WALK_gang2", "WALK_old", "WALK_rocket", "WALK_shuffle",
    "WALK_start", "walk_start",
    "WALK_start_armed", "walk_start_armed",
    "WALK_start_csaw", "WALK_start_rocket",
    "Walk_Wuzi", "Walk_DoorPartial",
    "JOG_maleA", "JOG_femaleA",
    "run_player", "run_armed", "run_1armed", "run_civi", "run_csaw",
    "run_fat", "run_fatold", "run_gang1", "run_left", "run_old",
    "run_right", "run_rocket", "Run_Wuzi", "Run_stop", "Run_stopR",
    "sprint_civi", "sprint_panic", "Sprint_Wuzi", "swat_run",
    "Player_Sneak", "Player_Sneak_walkstart",
    "gunmove_fwd", "GunMove_FWD", "GunMove_L", "GunMove_R",
}

local PED_BACK_ANIMS = {
    "gunmove_bwd", "GunMove_BWD",
}

local kidnapperReplacements = {}
local victimReplacements = {}
local allKidnapAnimSlots = {}
local lastKidnapVisualByKidnapper = {} -- [kidnapper] = "idle"|"walk"|"back"|"vehicle"
local lastReplacementReapplyTick = 0
local REPLACEMENT_REAPPLY_MS = 500
local KIDNAP_FLAG_KEY = "crp_tomarehen:inKidnap"

local function setKidnapFlag(ped, active)
    if not isElement(ped) then
        return
    end
    -- sync=true: otros clientes (y crp_anims_02) ven el flag y no pisan replaces
    setElementData(ped, KIDNAP_FLAG_KEY, active and true or false, true)
end

local function buildClipReplacements(animNames, clip)
    local list = {}
    for _, animName in ipairs(animNames) do
        list[#list + 1] = { "ped", animName, clip }
    end
    return list
end

local function mergeReplacements(into, list)
    for _, replacement in ipairs(list) do
        into[#into + 1] = replacement
        allKidnapAnimSlots[#allKidnapAnimSlots + 1] = { replacement[1], replacement[2] }
    end
end

local function rebuildReplacementTables()
    kidnapperReplacements = {}
    victimReplacements = {}
    allKidnapAnimSlots = {}

    mergeReplacements(kidnapperReplacements, buildClipReplacements(PED_IDLE_ANIMS, "Terro_kidnap_o_TLoop2"))
    mergeReplacements(kidnapperReplacements, buildClipReplacements(PED_WALK_ANIMS, "Terro_kidnaping_o_walk"))
    mergeReplacements(kidnapperReplacements, buildClipReplacements(PED_BACK_ANIMS, "Terro_kidnaping_o_back"))

    mergeReplacements(victimReplacements, buildClipReplacements(PED_IDLE_ANIMS, "otage_kidnaped_idle2"))
    mergeReplacements(victimReplacements, buildClipReplacements(PED_WALK_ANIMS, "walkfix_1"))
    mergeReplacements(victimReplacements, buildClipReplacements(PED_BACK_ANIMS, "walkfix_1"))
end

rebuildReplacementTables()

local applyReplacementsToPed
local applyKidnapperMovementClip
local determineLocalAnimState
local forceKidnapperIdleAnimation
local forceKidnapperWalkAnimation
local forceVictimAnimation
local applyKidnapVisualState
local currentKidnapState -- "idle" | "walk" | "back"

local function applyReplacementsToPedImpl(ped, replacementList)
    if not isElement(ped) then
        return
    end

    for _, replacement in ipairs(replacementList) do
        engineReplaceAnimation(ped, replacement[1], replacement[2], customBlockName, replacement[3])
    end
end

applyReplacementsToPed = applyReplacementsToPedImpl

local function isPlayingKidnapClip(ped, clip)
    if not isElement(ped) then
        return false
    end
    local block, anim = getPedAnimation(ped)
    return block == customBlockName and anim == clip
end

local function clearKidnapVisualTracking(kidnapper)
    if kidnapper then
        lastKidnapVisualByKidnapper[kidnapper] = nil
    end
end

forceKidnapperIdleAnimation = function(kidnapper)
    if not isElement(kidnapper) then
        return
    end
    if kidnapper == localPlayer then
        setPedControlState(localPlayer, "walk", false)
    end
    applyReplacementsToPed(kidnapper, kidnapperReplacements)
    -- Sin setPedAnimation: permite girar con el mouse (A/D + cámara)
    local block = getPedAnimation(kidnapper)
    if block == customBlockName then
        setPedAnimation(kidnapper, false)
    end
end

-- Solo engineReplace + walk forzado. setPedAnimation bloquea el giro con mouse.
forceKidnapperWalkAnimation = function(kidnapper, animType)
    if not isElement(kidnapper) then
        return
    end
    applyKidnapperMovementClip(kidnapper, animType)
    if kidnapper == localPlayer then
        setPedControlState(localPlayer, "sprint", false)
        setPedControlState(localPlayer, "walk", true)
    end
    local block = getPedAnimation(kidnapper)
    if block == customBlockName then
        setPedAnimation(kidnapper, false)
    end
end

forceVictimAnimation = function(victim, animType)
    if not isElement(victim) then
        return
    end
    if getElementType(victim) == "ped" and getElementData(victim, "crp_npc") then
        return
    end
    if animType == "walk" or animType == "back" then
        if isPlayingKidnapClip(victim, "walkfix_1") then
            return
        end
        setPedAnimation(victim, customBlockName, "walkfix_1", -1, true, true, true, false, 250)
    else
        if isPlayingKidnapClip(victim, "otage_kidnaped_idle2") then
            return
        end
        setPedAnimation(victim, customBlockName, "otage_kidnaped_idle2", -1, true, false, true, false)
    end
end

local function applyClipReplacements(ped, animNames, clip)
    if not isElement(ped) then
        return
    end
    for _, animName in ipairs(animNames) do
        engineReplaceAnimation(ped, "ped", animName, customBlockName, clip)
    end
end

applyKidnapperMovementClip = function(kidnapper, animType)
    if animType == "back" then
        applyClipReplacements(kidnapper, PED_WALK_ANIMS, "Terro_kidnaping_o_back")
        applyClipReplacements(kidnapper, PED_BACK_ANIMS, "Terro_kidnaping_o_back")
    else
        applyClipReplacements(kidnapper, PED_WALK_ANIMS, "Terro_kidnaping_o_walk")
        applyClipReplacements(kidnapper, PED_BACK_ANIMS, "Terro_kidnaping_o_back")
    end
end

local function maintainActiveKidnapAnimations()
    if not next(activeKidnaps) then
        return
    end

    local now = getTickCount()
    if now - lastReplacementReapplyTick < REPLACEMENT_REAPPLY_MS then
        return
    end
    lastReplacementReapplyTick = now

    -- Solo refrescar engineReplaceAnimation (sin reiniciar setPedAnimation = sin parpadeo).
    for kidnapper, victim in pairs(activeKidnaps) do
        if isElement(kidnapper) and isElement(victim) and not vehicleKidnapStates[kidnapper] then
            applyReplacementsToPed(kidnapper, kidnapperReplacements)
            applyReplacementsToPed(victim, victimReplacements)
            local animType = lastKidnapVisualByKidnapper[kidnapper]
            if animType == "walk" or animType == "back" then
                applyKidnapperMovementClip(kidnapper, animType)
            end
        end
    end
end

function isPedInKidnap(ped)
    if not isElement(ped) then
        return false
    end
    if getElementData(ped, KIDNAP_FLAG_KEY) == true then
        return true
    end
    if rehens[ped] or activeKidnaps[ped] then
        return true
    end
    for _, victim in pairs(activeKidnaps) do
        if victim == ped then
            return true
        end
    end
    if ped == localPlayer and kidnappedBy then
        return true
    end
    return false
end

local function setControlsEnabled(controlList, enabled)
    for _, control in ipairs(controlList) do
        toggleControl(control, enabled)
        if enabled == false then
            setPedControlState(localPlayer, control, false)
        end
    end
end

local function setKidnapperAnimationLock(locked)
    setControlsEnabled(kidnapperLockedControls, not locked)
    -- crp_weapons mantiene next/previous_weapon en false con arma equipada; no reactivarlas al soltar.
    if not locked then
        local arma = getElementData(localPlayer, "Arma-Equipada")
        if arma and arma ~= false then
            toggleControl("next_weapon", false)
            toggleControl("previous_weapon", false)
        end
    end
end

function disableMovement(disabled)
    movementDisabled = disabled
    setControlsEnabled(victimLockedControls, not disabled)
    KidnapIdle.sync()
end

local function normalizeRotation(rotation)
    rotation = rotation % 360
    if rotation < 0 then
        rotation = rotation + 360
    end
    return rotation
end

local function syncHostageRotation()
    local victim = rehens[localPlayer]
    if isElement(victim) and not isPedInVehicle(localPlayer) then
        local _, _, rz = getElementRotation(localPlayer)
        setPedRotation(victim, normalizeRotation(rz))
    end

    if isElement(kidnappedBy) and not isPedInVehicle(kidnappedBy) then
        local _, _, rz = getElementRotation(kidnappedBy)
        setPedRotation(localPlayer, normalizeRotation(rz))
    end

    for kidnapper, vic in pairs(activeKidnaps) do
        if isElement(kidnapper) and isElement(vic) and kidnapper ~= localPlayer and vic ~= localPlayer then
            if not vehicleKidnapStates[kidnapper] then
                local _, _, rz = getElementRotation(kidnapper)
                setPedRotation(vic, normalizeRotation(rz))
            end
        end
    end
end

local function restorePedAnimations(ped)
    if isElement(ped) then
        engineRestoreAnimation(ped)
    end
end

local function restoreKidnapReplacements(ped)
    if not isElement(ped) then
        return
    end

    for _, slot in ipairs(allKidnapAnimSlots) do
        engineRestoreAnimation(ped, slot[1], slot[2])
    end
end

local function restoreExternalAnimations(ped)
    if not isElement(ped) then
        return
    end

    local animResource = getResourceFromName("crp_anims_02")
    if not animResource or getResourceState(animResource) ~= "running" then
        return
    end

    local ok = pcall(function()
        exports.crp_anims_02:replaceAnimationsForPlayer(ped)
    end)

    return ok
end

local function clearPedKidnapState(ped)
    if not isElement(ped) then
        return
    end

    setPedAnimation(ped, false)
    restoreKidnapReplacements(ped)
    engineRestoreAnimation(ped)
    setPedAnimation(ped)
    restoreExternalAnimations(ped)
end

local function setVictimCollision(victim, enabled)
    if not isElement(victim) then
        return
    end

    setElementCollisionsEnabled(victim, enabled)
    if enabled then
        noCollisionVictims[victim] = nil
    else
        noCollisionVictims[victim] = true
    end
end

-- Modo vehículo lo confirma el servidor (kidnap:syncVisual); evita desync entre clientes.

local function startKidnapVisuals(kidnapper, victim)
    -- Quitar replaces de crp_anims_02 antes de aplicar los del rehén
    if isElement(kidnapper) then
        engineRestoreAnimation(kidnapper)
    end
    if isElement(victim) then
        engineRestoreAnimation(victim)
    end
    applyReplacementsToPed(kidnapper, kidnapperReplacements)
    applyReplacementsToPed(victim, victimReplacements)
    lastKidnapVisualByKidnapper[kidnapper] = "idle"
    forceKidnapperIdleAnimation(kidnapper)
    forceVictimAnimation(victim, "idle")
end

-- omitVictimRepeatTimer: al soltar un jugador rehén, no borrar su ped en timers repetidos (otros clientes reproducen otage_*).
local function stopKidnapVisuals(kidnapper, victim, skipRepeatCleanupForLocalVictim, omitVictimRepeatTimer)
    local skipVictimAnimWipe = skipRepeatCleanupForLocalVictim and localPlayer == victim and hostagePostReleaseActive

    if isElement(victim) then
        setVictimCollision(victim, true)
        if not skipVictimAnimWipe then
            clearPedKidnapState(victim)
            setPedAnimation(victim, false)
        end
    end

    if isElement(kidnapper) then
        clearPedKidnapState(kidnapper)
        setPedAnimation(kidnapper, false)
    end

    -- No repetir limpieza del rehén local: en soltar va la secuencia otage_start -> otage_idle.
    if skipRepeatCleanupForLocalVictim and localPlayer == victim then
        return
    end

    setTimer(function()
        if isElement(victim) and not omitVictimRepeatTimer then
            clearPedKidnapState(victim)
            setPedAnimation(victim, false)
            restoreExternalAnimations(victim)
        end
        if isElement(kidnapper) then
            clearPedKidnapState(kidnapper)
            setPedAnimation(kidnapper, false)
            restoreExternalAnimations(kidnapper)
        end
    end, 120, 3)
end

local function clearHostagePostReleaseAnim()
    hostagePostReleaseActive = false
    if hostageReleaseStartTimer and isTimer(hostageReleaseStartTimer) then
        killTimer(hostageReleaseStartTimer)
        hostageReleaseStartTimer = nil
    end
    if isElement(localPlayer) then
        setPedAnimation(localPlayer, false)
        restoreExternalAnimations(localPlayer)
    end
    KidnapIdle.sync()
end

local function cancelRemoteHostageReleaseAnim(victim)
    local t = remoteHostageReleaseTimerByVictim[victim]
    if t and isTimer(t) then
        killTimer(t)
    end
    remoteHostageReleaseTimerByVictim[victim] = nil
end

-- Secuencia post-soltar en el ped del rehén (otro jugador o ped visto desde este cliente).
local function applyHostageReleaseAnimOnRemotePed(victim)
    if not isElement(victim) or victim == localPlayer then
        return
    end
    cancelRemoteHostageReleaseAnim(victim)
    setPedAnimation(
        victim,
        customBlockName,
        "otage_start",
        OTAGE_RELEASE_START_MS,
        false,
        false,
        false,
        false
    )
    remoteHostageReleaseTimerByVictim[victim] = setTimer(function(v)
        remoteHostageReleaseTimerByVictim[v] = nil
        if isElement(v) then
            setPedAnimation(
                v,
                customBlockName,
                "otage_idle",
                -1,
                true,
                false,
                true,
                false
            )
        end
    end, OTAGE_RELEASE_START_MS, 1, victim)
end

local function beginHostageReleasedAnimSequence()
    if not isElement(localPlayer) then
        return
    end

    clearHostagePostReleaseAnim()
    hostagePostReleaseActive = true
    KidnapIdle.sync()

    setPedAnimation(
        localPlayer,
        customBlockName,
        "otage_start",
        OTAGE_RELEASE_START_MS,
        false,
        false,
        false,
        false
    )

    hostageReleaseStartTimer = setTimer(function()
        hostageReleaseStartTimer = nil
        if not hostagePostReleaseActive or not isElement(localPlayer) then
            return
        end
        setPedAnimation(
            localPlayer,
            customBlockName,
            "otage_idle",
            -1,
            true,
            false,
            true,
            false
        )
    end, OTAGE_RELEASE_START_MS, 1)
end

local function ensureHostageVictimAnimation()
    if not kidnappedBy or not isElement(kidnappedBy) or hostagePostReleaseActive then
        return
    end
    if vehicleKidnapStates[kidnappedBy] then
        return
    end

    local animType = lastKidnapVisualByKidnapper[kidnappedBy] or "idle"
    local block, anim = getPedAnimation(localPlayer)
    if animType == "walk" or animType == "back" then
        if block ~= customBlockName or anim ~= "walkfix_1" then
            forceVictimAnimation(localPlayer, animType)
        end
    elseif block ~= customBlockName or anim ~= "otage_kidnaped_idle2" then
        forceVictimAnimation(localPlayer, "idle")
    end
end

local function onKidnapPreRender()
    if hostagePostReleaseActive then
        if getPedControlState(localPlayer, "forwards") or getPedControlState(localPlayer, "backwards")
            or getPedControlState(localPlayer, "left") or getPedControlState(localPlayer, "right")
            or getPedControlState(localPlayer, "jump") or getPedControlState(localPlayer, "sprint")
            or getPedControlState(localPlayer, "crouch") or getPedControlState(localPlayer, "enter_exit")
            or getPedControlState(localPlayer, "action") or getPedControlState(localPlayer, "fire") then
            clearHostagePostReleaseAnim()
        end
    end

    if movementDisabled then
        setPedControlState(localPlayer, "forwards", false)
        setPedControlState(localPlayer, "backwards", false)
        setPedControlState(localPlayer, "left", false)
        setPedControlState(localPlayer, "right", false)
        setPedControlState(localPlayer, "jump", false)
        setPedControlState(localPlayer, "sprint", false)
        setPedControlState(localPlayer, "fire", false)
        setPedControlState(localPlayer, "action", false)
        setPedControlState(localPlayer, "aim_weapon", false)
        setPedControlState(localPlayer, "next_weapon", false)
        setPedControlState(localPlayer, "previous_weapon", false)
    end

    if rehens[localPlayer] then
        setPedControlState(localPlayer, "sprint", false)
        if not isPedInVehicle(localPlayer) then
            local state = determineLocalAnimState()
            local victim = rehens[localPlayer]
            local turningOnly = (getPedControlState(localPlayer, "left") or getPedControlState(localPlayer, "right") or getKeyState("a") or getKeyState("d"))
                and state == "idle"

            if state ~= currentKidnapState then
                currentKidnapState = state
                if isElement(victim) then
                    applyKidnapVisualState(localPlayer, victim, state, false)
                    triggerServerEvent("kidnap:syncAnimation", localPlayer, victim, state)
                end
            end

            if state == "walk" or state == "back" then
                -- Cada frame: walk forzado + sin clip IFP (solo replace nativo)
                forceKidnapperWalkAnimation(localPlayer, state)
            elseif turningOnly then
                setPedControlState(localPlayer, "walk", false)
                local block = getPedAnimation(localPlayer)
                if block == customBlockName then
                    setPedAnimation(localPlayer, false)
                end
            else
                forceKidnapperIdleAnimation(localPlayer)
            end
        end
    end

    syncHostageRotation()
    if kidnappedBy then
        ensureHostageVictimAnimation()
    end
    maintainActiveKidnapAnimations()

    if not (hostagePostReleaseActive or movementDisabled or rehens[localPlayer] or kidnappedBy or next(activeKidnaps)) then
        KidnapIdle.sync()
    end
end

KidnapIdle.sync = function()
    local need = hostagePostReleaseActive or movementDisabled or rehens[localPlayer] or kidnappedBy or next(activeKidnaps) ~= nil
    if need and not KidnapIdle.attached then
        addEventHandler("onClientPreRender", root, onKidnapPreRender)
        KidnapIdle.attached = true
    elseif not need and KidnapIdle.attached then
        removeEventHandler("onClientPreRender", root, onKidnapPreRender)
        KidnapIdle.attached = false
    end
end

addEventHandler("onClientKey", root, function(button, press)
    if not press then
        return
    end
    if not kidnappedBy and not movementDisabled then
        return
    end

    if blockedHostageKeys[button] then
        cancelEvent()
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    local ok = engineLoadIFP("KIDNAPING.ifp", customBlockName)
    if not ok then
        outputDebugString("[crp_tomarehen] ERROR: no se pudo cargar KIDNAPING.ifp", 1)
    end
end)

-- State sync for forwards/backwards/idle when local player is the kidnapper
local statePollTimer = nil
currentKidnapState = nil

determineLocalAnimState = function()
    if not rehens[localPlayer] then return "idle" end
    if isPedInVehicle(localPlayer) then return "idle" end
    -- Controles + teclas (getPedControlState a veces falla con anim forzada)
    local fwd = getPedControlState(localPlayer, "forwards") or getKeyState("w") or getKeyState("arrow_u")
    local back = getPedControlState(localPlayer, "backwards") or getKeyState("s") or getKeyState("arrow_d")
    if back and not fwd then
        return "back"
    elseif fwd then
        return "walk"
    else
        return "idle"
    end
end

applyKidnapVisualState = function(kidnapper, victim, animType, inVehicle)
    if not isElement(kidnapper) or not isElement(victim) then return end

    if inVehicle then
        vehicleKidnapStates[kidnapper] = true
        lastKidnapVisualByKidnapper[kidnapper] = "vehicle"
        setVictimCollision(victim, false)
        if not (getElementType(victim) == "ped" and getElementData(victim, "crp_npc")) then
            setPedAnimation(victim, customBlockName, "SEAT_idle", -1, true, false, false, true)
        end
        if isElement(kidnapper) and isElement(victim) then
            if localPlayer == kidnapper then
                if isElement(victim) then detachElements(victim) end
                attachElements(victim, kidnapper, offsetX, offsetY, offsetZ, 0, 0, 0)
            elseif localPlayer == victim then
                if isElement(localPlayer) then detachElements(localPlayer) end
                attachElements(localPlayer, kidnapper, offsetX, offsetY, offsetZ, 0, 0, 0)
            else
                if isElement(victim) then detachElements(victim) end
                attachElements(victim, kidnapper, offsetX, offsetY, offsetZ, 0, 0, 0)
            end
        end
        return
    end

    vehicleKidnapStates[kidnapper] = nil

    local stateChanged = lastKidnapVisualByKidnapper[kidnapper] ~= animType
    if not stateChanged then
        return
    end
    lastKidnapVisualByKidnapper[kidnapper] = animType

    applyReplacementsToPed(kidnapper, kidnapperReplacements)
    applyReplacementsToPed(victim, victimReplacements)

    -- adjust attach offsets when walking or backing
    local useX, useY, useZ = offsetX, offsetY, offsetZ
    if animType == "walk" or animType == "back" then
        useX, useY = -0.06, 0.35
    end

    -- reattach elements with new offsets (handle local roles)
    if isElement(kidnapper) and isElement(victim) then
        if localPlayer == kidnapper then
            if isElement(victim) then detachElements(victim) end
            attachElements(victim, kidnapper, useX, useY, useZ, 0, 0, 0)
        elseif localPlayer == victim then
            if isElement(localPlayer) then detachElements(localPlayer) end
            attachElements(localPlayer, kidnapper, useX, useY, useZ, 0, 0, 0)
        else
            if isElement(victim) then detachElements(victim) end
            attachElements(victim, kidnapper, useX, useY, useZ, 0, 0, 0)
        end
    end

    if animType == "walk" or animType == "back" then
        applyReplacementsToPed(kidnapper, kidnapperReplacements)
        forceKidnapperWalkAnimation(kidnapper, animType)
        forceVictimAnimation(victim, animType)
    else
        if kidnapper == localPlayer then
            setPedControlState(localPlayer, "walk", false)
        end
        applyReplacementsToPed(kidnapper, kidnapperReplacements)
        forceKidnapperIdleAnimation(kidnapper)
        forceVictimAnimation(victim, "idle")
    end

end

addEvent("kidnap:syncVisual", true)
addEventHandler("kidnap:syncVisual", root, function(kidnapper, victim, animType, inVehicle)
    if not isElement(kidnapper) or not isElement(victim) then return end
    -- Evita que un sync en cola reaplique la anim de rehén tras soltar (activeKidnaps aún no limpiado).
    if localPlayer == victim then
        if kidnappedBy ~= kidnapper then
            return
        end
    end
    local cooldownUntil = releaseCooldownByKidnapper[kidnapper]
    if cooldownUntil and getTickCount() < cooldownUntil then return end
    if activeKidnaps[kidnapper] ~= victim then return end
    applyKidnapVisualState(kidnapper, victim, animType, inVehicle)
end)

local function startStatePoll()
    if statePollTimer then return end
    currentKidnapState = determineLocalAnimState()
    -- El PreRender ya aplica cambios de estado; este poll solo respalda sync si el render no corrió
    statePollTimer = setTimer(function()
        if not rehens[localPlayer] then
            return
        end
        local newState = determineLocalAnimState()
        if newState ~= currentKidnapState then
            currentKidnapState = newState
            local target = rehens[localPlayer]
            if target and isElement(target) then
                applyKidnapVisualState(localPlayer, target, newState, isPedInVehicle(localPlayer))
                triggerServerEvent("kidnap:syncAnimation", localPlayer, target, newState)
            end
        end
    end, 100, 0)
end

local function stopStatePoll()
    if statePollTimer then
        killTimer(statePollTimer)
        statePollTimer = nil
        currentKidnapState = nil
    end
end

addEvent("kidnap:start", true)
addEventHandler("kidnap:start", root, function(kidnapper, victim)
    if not isElement(kidnapper) or not isElement(victim) then
        return
    end

    cancelRemoteHostageReleaseAnim(victim)

    activeKidnaps[kidnapper] = victim
    setKidnapFlag(kidnapper, true)
    setKidnapFlag(victim, true)

    if localPlayer == kidnapper then
        rehens[localPlayer] = victim
        attachElements(victim, localPlayer, offsetX, offsetY, offsetZ, 0, 0, 0)
        startKidnapVisuals(localPlayer, victim)
        setKidnapperAnimationLock(true)
        -- start polling for forwards/backwards to sync animation state
        startStatePoll()
        -- ensure initial state applied
        applyKidnapVisualState(localPlayer, victim, determineLocalAnimState(), isPedInVehicle(localPlayer))
    elseif localPlayer == victim then
        clearHostagePostReleaseAnim()
        kidnappedBy = kidnapper
        attachElements(localPlayer, kidnapper, offsetX, offsetY, offsetZ, 0, 0, 0)
        startKidnapVisuals(kidnapper, localPlayer)
        disableMovement(true)
    else
        attachElements(victim, kidnapper, offsetX, offsetY, offsetZ, 0, 0, 0)
        startKidnapVisuals(kidnapper, victim)
    end
    KidnapIdle.sync()
end)

function soltarRehen()
    local target = rehens[localPlayer]
    if not target then
        return
    end

    local victimElement = target
    
    -- 1. Limpiar referencias inmediatamente
    rehens[localPlayer] = nil
    releaseCooldownByKidnapper[localPlayer] = getTickCount() + 1500
    activeKidnaps[localPlayer] = nil
    vehicleKidnapStates[localPlayer] = nil
    clearKidnapVisualTracking(localPlayer)
    setKidnapFlag(localPlayer, false)
    setKidnapFlag(victimElement, false)

    -- 2. Detener el rastreo de movimiento
    stopStatePoll()
    KidnapIdle.sync()

    -- 3. LIMPIEZA INMEDIATA Y AGRESIVA del rehén (localmente)
    if isElement(victimElement) then
        detachElements(victimElement)
        
        -- Método 1: Restaurar todo
        restoreKidnapReplacements(victimElement)
        engineRestoreAnimation(victimElement)
        setPedAnimation(victimElement, false)
        setPedAnimation(victimElement, "ped", "idle_stance", 1, false, true, true, false)
        
        -- Método 2: Forzar animación de pie normal
        setTimer(function(vic)
            if isElement(vic) then
                setPedAnimation(vic, "ped", "idle_stance", 1, false, true, true, false)
                setTimer(function(v)
                    if isElement(v) then
                        setPedAnimation(v, false)
                        restoreExternalAnimations(v)
                    end
                end, 100, 1, vic)
            end
        end, 50, 1, victimElement)
        
        setVictimCollision(victimElement, true)
        
        -- Forzar actualización visual
        setElementPosition(victimElement, getElementPosition(victimElement))
    end

    -- 4. Limpiar al secuestrador (localPlayer)
    setKidnapperAnimationLock(false)
    restoreKidnapReplacements(localPlayer)
    engineRestoreAnimation(localPlayer)
    setPedAnimation(localPlayer, false)
    setPedAnimation(localPlayer, "ped", "idle_stance", 1, false, true, true, false)
    restoreExternalAnimations(localPlayer)

    -- 5. Informar al servidor
    triggerServerEvent("kidnap:stop", localPlayer, victimElement)
    
    -- 6. Múltiples timers de respaldo
    for i = 1, 10 do
        setTimer(function(vic, kid)
            if isElement(vic) then
                setPedAnimation(vic, false)
                restoreExternalAnimations(vic)
                setElementCollisionsEnabled(vic, true)
            end
            if isElement(kid) then
                setPedAnimation(kid, false)
                restoreExternalAnimations(kid)
            end
        end, i * 100, 1, victimElement, localPlayer)
    end
end
bindKey(bindSoltar, "down", soltarRehen)

addEvent("kidnap:stopClient", true)
addEventHandler("kidnap:stopClient", root, function(kidnapper, victim)
    releaseCooldownByKidnapper[kidnapper] = getTickCount() + 1500
    activeKidnaps[kidnapper] = nil
    vehicleKidnapStates[kidnapper] = nil
    clearKidnapVisualTracking(kidnapper)
    setKidnapFlag(kidnapper, false)
    setKidnapFlag(victim, false)

    if isElement(victim) then
        detachElements(victim)
        local preserveVictimPostRelease = localPlayer == victim and hostagePostReleaseActive
        if not preserveVictimPostRelease then
            restoreKidnapReplacements(victim)
            setPedAnimation(victim, false)
        end
    end

    if localPlayer == victim then
        disableMovement(false)
        kidnappedBy = nil
        if not hostagePostReleaseActive then
            setPedAnimation(localPlayer, false)
            clearPedKidnapState(localPlayer)
        end
    elseif localPlayer == kidnapper then
        rehens[localPlayer] = nil
        stopStatePoll()
        setKidnapperAnimationLock(false)
        clearPedKidnapState(localPlayer)
    end

    local victimIsPlayer = isElement(victim) and getElementType(victim) == "player"
    stopKidnapVisuals(kidnapper, victim, localPlayer == victim, victimIsPlayer)

    if localPlayer == victim and not hostagePostReleaseActive then
        beginHostageReleasedAnimSequence()
    elseif isElement(victim) and victim ~= localPlayer then
        applyHostageReleaseAnimOnRemotePed(victim)
    end
    KidnapIdle.sync()
end)

addEvent("kidnap:forceVictimCleanup", true)
addEventHandler("kidnap:forceVictimCleanup", root, function()
    if not localPlayer then return end

    -- Invalidar estado de secuestro antes de tocar animaciones (evita carrera con kidnap:syncVisual).
    local kid = kidnappedBy
    if kid then
        releaseCooldownByKidnapper[kid] = getTickCount() + 1500
        activeKidnaps[kid] = nil
        clearKidnapVisualTracking(kid)
    end
    kidnappedBy = nil
    setKidnapFlag(localPlayer, false)
    disableMovement(false)
    setElementCollisionsEnabled(localPlayer, true)

    -- Tras soltar con Q, kidnap:stopClient ya arranca otage_start -> otage_idle.
    if hostagePostReleaseActive then
        return
    end

    setPedAnimation(localPlayer, false)
    clearPedKidnapState(localPlayer)
    beginHostageReleasedAnimSequence()
end)

-- Evento de debug para verificar qué está pasando
addEvent("kidnap:debug", true)
addEventHandler("kidnap:debug", root, function(msg)
    outputChatBox("DEBUG KIDNAP: " .. tostring(msg), 255, 255, 0)
end)


-- NUEVO: Evento para forzar limpieza específica del secuestrador
addEvent("kidnap:forceKidnapperCleanup", true)
addEventHandler("kidnap:forceKidnapperCleanup", root, function()
    if not localPlayer then return end
    
    -- Limpieza para el secuestrador
    rehens[localPlayer] = nil
    setKidnapFlag(localPlayer, false)
    stopStatePoll()
    setKidnapperAnimationLock(false)
    clearPedKidnapState(localPlayer)
    restoreExternalAnimations(localPlayer)
    
    -- Detener cualquier animación
    for i = 1, 5 do
        setTimer(function()
            if isElement(localPlayer) then
                setPedAnimation(localPlayer, false)
                clearPedKidnapState(localPlayer)
            end
        end, i * 100, 1)
    end
    
    -- Limpiar otras variables
    releaseCooldownByKidnapper[localPlayer] = nil
    activeKidnaps[localPlayer] = nil
    vehicleKidnapStates[localPlayer] = nil
    clearKidnapVisualTracking(localPlayer)
end)


addEventHandler("onClientResourceStop", resourceRoot, function()
    clearHostagePostReleaseAnim()
    for vic, tmr in pairs(remoteHostageReleaseTimerByVictim) do
        if tmr and isTimer(tmr) then
            killTimer(tmr)
        end
        remoteHostageReleaseTimerByVictim[vic] = nil
    end
    stopStatePoll()
    if kidnappedBy then
        restorePedAnimations(kidnappedBy)
        restorePedAnimations(localPlayer)
    end

    local target = rehens[localPlayer]
    if target then
        restorePedAnimations(localPlayer)
        restorePedAnimations(target)
    end

    for victim, _ in pairs(noCollisionVictims) do
        if isElement(victim) then
            setElementCollisionsEnabled(victim, true)
        end
    end
    noCollisionVictims = {}
    vehicleKidnapStates = {}
    for kidnapper, victim in pairs(activeKidnaps) do
        setKidnapFlag(kidnapper, false)
        setKidnapFlag(victim, false)
    end
    setKidnapFlag(localPlayer, false)
end)