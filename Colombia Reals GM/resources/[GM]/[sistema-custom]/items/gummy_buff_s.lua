GummyBuff = GummyBuff or {}

local DURATION_MS = 120000
local DATA_KEY = "gummyBuff"
local END_KEY = "gummyBuffEnd"
local GUMMY_ARMOR = 50
local timers = {}
local savedWeaponStats = {}
local savedWeaponProps = {}

local WEAPON_SKILLS = { "poor", "std", "pro" }
local PERFECT_ACCURACY = 2.0

local WEAPON_STAT = {
    [22] = 69, [23] = 70, [24] = 71,
    [25] = 72, [26] = 73, [27] = 74,
    [28] = 75, [29] = 76, [32] = 75,
    [30] = 77, [31] = 77,
    [33] = 79, [34] = 79,
    [35] = 80, [36] = 80, [38] = 76,
}

local function getWeaponStatId(weaponId)
    return WEAPON_STAT[tonumber(weaponId) or 0]
end

local function boostWeaponAccuracy(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    local stat = getWeaponStatId(getPedWeapon(player))
    if not stat then
        return
    end
    if not savedWeaponStats[player] then
        savedWeaponStats[player] = {}
    end
    if savedWeaponStats[player][stat] == nil then
        savedWeaponStats[player][stat] = getPedStat(player, stat)
    end
    setPedStat(player, stat, 1000)
end

local function boostWeaponProps(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    if type(setWeaponProperty) ~= "function" then
        return
    end
    local weaponId = tonumber(getPedWeapon(player)) or 0
    if not getWeaponStatId(weaponId) then
        return
    end
    if not savedWeaponProps[player] then
        savedWeaponProps[player] = {}
    end
    if not savedWeaponProps[player][weaponId] then
        savedWeaponProps[player][weaponId] = {}
    end
    for i = 1, #WEAPON_SKILLS do
        local skill = WEAPON_SKILLS[i]
        if savedWeaponProps[player][weaponId][skill] == nil then
            local original = nil
            if type(getOriginalWeaponProperty) == "function" then
                original = getOriginalWeaponProperty(weaponId, skill, "accuracy")
            end
            savedWeaponProps[player][weaponId][skill] = original
        end
        setWeaponProperty(weaponId, skill, "accuracy", PERFECT_ACCURACY)
    end
end

local function restoreWeaponProps(player)
    local saved = savedWeaponProps[player]
    if not saved or type(setWeaponProperty) ~= "function" then
        savedWeaponProps[player] = nil
        return
    end
    for weaponId, skills in pairs(saved) do
        for skill, accuracy in pairs(skills) do
            if accuracy ~= nil then
                setWeaponProperty(weaponId, skill, "accuracy", accuracy)
            end
        end
    end
    savedWeaponProps[player] = nil
end

local function restoreWeaponAccuracy(player)
    local saved = savedWeaponStats[player]
    if not saved then
        return
    end
    for stat, value in pairs(saved) do
        setPedStat(player, stat, value)
    end
    savedWeaponStats[player] = nil
end

local function applyWeaponBoost(player)
    boostWeaponAccuracy(player)
    boostWeaponProps(player)
end

local function restoreWeaponBoost(player)
    restoreWeaponAccuracy(player)
    restoreWeaponProps(player)
end

local function applyGummyArmor(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return
    end
    -- Chaleco al 50%: se pone una vez y se gasta con los impactos (no se renueva).
    setPedArmor(player, GUMMY_ARMOR)
end

function GummyBuff.isActive(player)
    return isElement(player) and getElementData(player, DATA_KEY) == true
end

local function clearTimer(player)
    local t = timers[player]
    if t and isTimer(t) then
        killTimer(t)
    end
    timers[player] = nil
end

local function stopBuff(player)
    if not isElement(player) then
        return
    end
    clearTimer(player)
    restoreWeaponBoost(player)
    if getElementData(player, DATA_KEY) then
        setElementData(player, DATA_KEY, false, true)
        setElementData(player, END_KEY, false, true)
        triggerClientEvent(player, "items:gummyBuffStop", player)
    end
end

function GummyBuff.start(player)
    if not isElement(player) or getElementType(player) ~= "player" then
        return false
    end

    local wasActive = GummyBuff.isActive(player)
    clearTimer(player)

    local endAt = os.time() + math.floor(DURATION_MS / 1000)
    setElementData(player, DATA_KEY, true, true)
    setElementData(player, END_KEY, endAt, true)

    timers[player] = setTimer(function()
        if isElement(player) then
            stopBuff(player)
        end
    end, DURATION_MS, 1)

    triggerClientEvent(player, "items:gummyBuffStart", player, DURATION_MS, endAt)
    triggerClientEvent(player, "tacrecoil:suppress", player)
    applyWeaponBoost(player)
    if not wasActive then
        applyGummyArmor(player)
    end

    if wasActive then
        outputChatBox("Renovaste el efecto Don Gummy por 2 minutos (no se acumula).", player, 180, 255, 120)
    else
        outputChatBox(
            "Efecto Don Gummy: corres y saltas mejor, chaleco al 50% y sin retroceso (2 min).",
            player,
            120,
            255,
            160
        )
    end
    return true
end

addEventHandler("onPlayerQuit", root, function()
    clearTimer(source)
    restoreWeaponBoost(source)
end)

addEventHandler("onPlayerWeaponSwitch", root, function()
    if GummyBuff.isActive(source) then
        applyWeaponBoost(source)
        triggerClientEvent(source, "tacrecoil:suppress", source)
    end
end)

addEvent("items:gummyWeaponBoost", true)
addEventHandler("items:gummyWeaponBoost", root, function()
    if not isElement(client) or getElementType(client) ~= "player" then
        return
    end
    if GummyBuff.isActive(client) then
        applyWeaponBoost(client)
    end
end)

addEventHandler("onPlayerWasted", root, function()
    stopBuff(source)
end)

addEventHandler("onResourceStop", resourceRoot, function()
    for player in pairs(timers) do
        if isElement(player) then
            stopBuff(player)
        end
    end
end)
