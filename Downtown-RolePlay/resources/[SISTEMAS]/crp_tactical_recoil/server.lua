--[[
    crp_tactical_recoil — Servidor
]]

if type(TAC_RECOIL) ~= "table" then
    outputDebugString("[crp_tactical_recoil] TAC_RECOIL no cargó en el servidor.", 1)
    return
end

local gameplayMode = TAC_RECOIL.isGameplayMode()
local aimingPlayers = {}
local playerStatBase = {}

local WEAPON_SKILL_LEVELS = { "poor", "std", "pro" }
local WEAPON_RESTORE_PROPS = { "accuracy", "weapon_range", "maximum_clip_ammo", "flags" }

local function restoreVanillaWeaponProps(weaponId)
    weaponId = tonumber(weaponId)
    if not weaponId or not TAC_RECOIL.isFirearm(weaponId) then
        return
    end
    if type(getOriginalWeaponProperty) ~= "function" then
        return
    end
    for i = 1, #WEAPON_SKILL_LEVELS do
        local skill = WEAPON_SKILL_LEVELS[i]
        for j = 1, #WEAPON_RESTORE_PROPS do
            local prop = WEAPON_RESTORE_PROPS[j]
            local original = getOriginalWeaponProperty(weaponId, skill, prop)
            if original ~= nil and type(setWeaponProperty) == "function" then
                setWeaponProperty(weaponId, skill, prop, original)
            end
        end
    end
end

-- Solo AK-47: el hack viejo de utilidades/teleports podía romper flags de movimiento.
-- flag_move_and_aim = true desacopla el cuerpo de la mira (strafe sin girar el ped).
-- flag_move_and_shoot = true permite WASD mientras disparas SIN perder rotación al apuntar.
local AK_MOVEMENT_FIX_ID = 30
local AK_RANGE_REFERENCE_ID = 31

local function syncAkRangeToM4()
    if type(getOriginalWeaponProperty) ~= "function" or type(setWeaponProperty) ~= "function" then
        return
    end
    for i = 1, #WEAPON_SKILL_LEVELS do
        local skill = WEAPON_SKILL_LEVELS[i]
        local m4Range = getOriginalWeaponProperty(AK_RANGE_REFERENCE_ID, skill, "weapon_range")
        if m4Range ~= nil then
            setWeaponProperty(AK_MOVEMENT_FIX_ID, skill, "weapon_range", m4Range)
        end
    end
end

local function applyAkMovementFix(weaponId)
    weaponId = tonumber(weaponId)
    if weaponId ~= AK_MOVEMENT_FIX_ID or type(setWeaponProperty) ~= "function" then
        return
    end
    for i = 1, #WEAPON_SKILL_LEVELS do
        local skill = WEAPON_SKILL_LEVELS[i]
        setWeaponProperty(weaponId, skill, "flag_move_and_aim", false)
        setWeaponProperty(weaponId, skill, "flag_move_and_shoot", true)
    end
end

local function restoreAllManagedWeapons()
    for weaponId in pairs(TAC_RECOIL.WEAPON_CONFIG) do
        restoreVanillaWeaponProps(weaponId)
        applyAkMovementFix(weaponId)
    end
    syncAkRangeToM4()
end

local function isValidPlayer(player)
    return isElement(player) and getElementType(player) == "player"
end

local function getWeaponStatId(weaponId)
    return TAC_RECOIL.WEAPON_STAT[weaponId] or 77
end

local function applyPlayerSpread(player, weaponId, spreadLevel, adsMult)
    if not TAC_RECOIL.ENABLE_WEAPON_SPREAD or not isValidPlayer(player) then
        return
    end
    local stat = getWeaponStatId(weaponId)
    if not playerStatBase[player] then
        playerStatBase[player] = {}
    end
    if not playerStatBase[player][stat] then
        playerStatBase[player][stat] = getPedStat(player, stat)
    end
    local base = playerStatBase[player][stat]
    local baseLoss = tonumber(TAC_RECOIL.SPREAD_STAT_BASE_LOSS) or 0
    local loss = math.min(
        TAC_RECOIL.SPREAD_STAT_MAX_LOSS,
        baseLoss + spreadLevel * TAC_RECOIL.SPREAD_STAT_SCALE * (adsMult or 1)
    )
    setPedStat(player, stat, math.max(TAC_RECOIL.SPREAD_STAT_MIN, base - loss))
end

local function resetPlayerSpread(player, weaponId)
    if not isValidPlayer(player) then
        return
    end
    local stat = getWeaponStatId(weaponId)
    if playerStatBase[player] and playerStatBase[player][stat] then
        setPedStat(player, stat, playerStatBase[player][stat])
        playerStatBase[player][stat] = nil
    end
end

local function resetAllPlayerSpread(player)
    if not playerStatBase[player] then
        return
    end
    for stat, value in pairs(playerStatBase[player]) do
        setPedStat(player, stat, value)
    end
    playerStatBase[player] = nil
end

local function canUseRecoil(player)
    if not isValidPlayer(player) then
        return false
    end
    if isPedDead(player) then
        return false
    end
    if getPedOccupiedVehicle(player) then
        return false
    end
    if isPedWearingJetpack(player) then
        return false
    end
    if getElementData(player, "apuntar:dedo") then
        return false
    end
    return TAC_RECOIL.isFirearm(getPedWeapon(player))
end

local function clearSyncData(player)
    removeElementData(player, TAC_RECOIL.DATA_YAW)
    removeElementData(player, TAC_RECOIL.DATA_PITCH)
    removeElementData(player, TAC_RECOIL.DATA_RECOIL_X)
    removeElementData(player, TAC_RECOIL.DATA_RECOIL_Y)
    removeElementData(player, TAC_RECOIL.DATA_SHOOTING)
    removeElementData(player, TAC_RECOIL.DATA_AIMING)
end

local function setRecoilEnabled(player, enabled)
    if not isValidPlayer(player) then
        return false
    end
    if enabled then
        if not canUseRecoil(player) then
            return false
        end
        setElementData(player, TAC_RECOIL.DATA_ENABLED, true, true)
        if not gameplayMode then
            aimingPlayers[player] = true
            setElementData(player, TAC_RECOIL.DATA_AIMING, true, true)
            toggleControl(player, "aim_weapon", false)
            triggerClientEvent(player, "tacrecoil:onStart", player)
        end
        return true
    end

    aimingPlayers[player] = nil
    removeElementData(player, TAC_RECOIL.DATA_ENABLED)
    clearSyncData(player)
    if not gameplayMode then
        toggleControl(player, "aim_weapon", true)
        triggerClientEvent(player, "tacrecoil:onStop", player)
    end
    return true
end

function startTacticalAim(player)
    return setRecoilEnabled(player, true)
end

function stopTacticalAim(player)
    return setRecoilEnabled(player, false)
end

function isPlayerTacticalAiming(player)
    if not isValidPlayer(player) then
        return false
    end
    if gameplayMode then
        if getElementData(player, TAC_RECOIL.DATA_ENABLED) then
            return true
        end
        return canUseRecoil(player) and TAC_RECOIL.RECOIL_ALWAYS_ON
    end
    return getElementData(player, TAC_RECOIL.DATA_AIMING) == true
end

function addWeaponRecoil(player, weaponId)
    if not isValidPlayer(player) then
        return false
    end
    weaponId = tonumber(weaponId) or getPedWeapon(player)
    triggerClientEvent(player, "tacrecoil:applyRecoil", player, weaponId)
    return true
end

-- Modo bones: pedir apuntado con Mouse2
if not gameplayMode then
    addEvent("tacrecoil:requestStart", true)
    addEventHandler("tacrecoil:requestStart", root, function()
        if isPedDucked(client) or getPedOccupiedVehicle(client) then
            return
        end
        setRecoilEnabled(client, true)
    end)

    addEvent("tacrecoil:requestStop", true)
    addEventHandler("tacrecoil:requestStop", root, function()
        setRecoilEnabled(client, false)
    end)
end

addEvent("tacrecoil:resetSpread", true)
addEventHandler("tacrecoil:resetSpread", root, function()
    if not isValidPlayer(client) then
        return
    end
    resetAllPlayerSpread(client)
end)

addEventHandler("onPlayerWeaponSwitch", root, function()
    if isValidPlayer(source) then
        resetAllPlayerSpread(source)
    end
end)

addEvent("tacrecoil:spread", true)
addEventHandler("tacrecoil:spread", root, function(weaponId, spreadLevel, adsMult, doReset)
    if not isValidPlayer(client) then
        return
    end
    weaponId = TAC_RECOIL.resolveWeaponId(client, weaponId)
    if doReset then
        resetPlayerSpread(client, weaponId)
        return
    end
    if not TAC_RECOIL.isFirearm(weaponId) then
        return
    end
    applyPlayerSpread(client, weaponId, tonumber(spreadLevel) or 0, tonumber(adsMult) or 1)
end)

addEvent("tacrecoil:syncRecoil", true)
addEventHandler("tacrecoil:syncRecoil", root, function(rx, ry, shooting)
    if not isValidPlayer(client) then
        return
    end
    if not gameplayMode and not aimingPlayers[client] then
        return
    end
    rx = tonumber(rx) or 0
    ry = tonumber(ry) or 0
    shooting = shooting == true
    -- Solo rebroadcast si cambió de verdad (reduce Network Trouble en tiroteos)
    local prevX = tonumber(getElementData(client, TAC_RECOIL.DATA_RECOIL_X)) or 0
    local prevY = tonumber(getElementData(client, TAC_RECOIL.DATA_RECOIL_Y)) or 0
    local prevS = getElementData(client, TAC_RECOIL.DATA_SHOOTING) == true
    if math.abs(prevX - rx) < 0.015 and math.abs(prevY - ry) < 0.015 and prevS == shooting then
        return
    end
    setElementData(client, TAC_RECOIL.DATA_RECOIL_X, rx, true)
    setElementData(client, TAC_RECOIL.DATA_RECOIL_Y, ry, true)
    setElementData(client, TAC_RECOIL.DATA_SHOOTING, shooting, true)
end)

if not gameplayMode then
    addEvent("tacrecoil:syncAim", true)
    addEventHandler("tacrecoil:syncAim", root, function(yaw, pitch)
        if not isValidPlayer(client) or not aimingPlayers[client] then
            return
        end
        yaw = math.max(TAC_RECOIL.SIDE_AIM_LEFT, math.min(TAC_RECOIL.SIDE_AIM_RIGHT, tonumber(yaw) or 0))
        pitch = math.max(TAC_RECOIL.VERTICAL_AIM_DOWN, math.min(TAC_RECOIL.VERTICAL_AIM_UP, tonumber(pitch) or 0))
        setElementData(client, TAC_RECOIL.DATA_YAW, yaw, true)
        setElementData(client, TAC_RECOIL.DATA_PITCH, pitch, true)
    end)
end

addEventHandler("onPlayerQuit", root, function()
    aimingPlayers[source] = nil
    resetAllPlayerSpread(source)
end)

addEventHandler("onPlayerWasted", root, function()
    resetAllPlayerSpread(source)
    setRecoilEnabled(source, false)
end)

addEventHandler("onPlayerSpawn", root, function()
    if isValidPlayer(source) then
        setPlayerHudComponentVisible(source, "crosshair", true)
    end
end)

addEventHandler("onResourceStart", resourceRoot, function()
    local function bootWeaponProps()
        restoreAllManagedWeapons()
    end
    bootWeaponProps()
    -- En arranque frío setWeaponProperty a veces no “pega”; reaplicar tras items y con delay.
    setTimer(bootWeaponProps, 1500, 1)
    setTimer(bootWeaponProps, 8000, 1)
    for _, player in ipairs(getElementsByType("player")) do
        if isValidPlayer(player) then
            setPlayerHudComponentVisible(player, "crosshair", true)
        end
    end
    outputDebugString("[crp_tactical_recoil] AK-47: move_and_shoot ON, move_and_aim OFF, weapon_range = M4.", 3)
end)

-- Si items (u otro) toca weapon props después, reafirmamos flags de movimiento.
addEventHandler("onResourceStart", root, function(started)
    if started == resourceRoot then
        return
    end
    local name = getResourceName(started)
    if name == "items" or name == "crp_misc" then
        setTimer(restoreAllManagedWeapons, 750, 1)
    end
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for _, player in ipairs(getElementsByType("player")) do
        if isElement(player) then
            resetAllPlayerSpread(player)
            setRecoilEnabled(player, false)
            toggleControl(player, "aim_weapon", true)
        end
    end
end)
