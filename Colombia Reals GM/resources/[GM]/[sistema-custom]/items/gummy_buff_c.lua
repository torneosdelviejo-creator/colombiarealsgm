local DEFAULT_GRAVITY = 0.008
local BUFF_GAME_SPEED = 1.07
local BUFF_GRAVITY = 0.0062

local WEAPON_STAT = {
    [22] = 69, [23] = 70, [24] = 71,
    [25] = 72, [26] = 73, [27] = 74,
    [28] = 75, [29] = 76, [32] = 75,
    [30] = 77, [31] = 77,
    [33] = 79, [34] = 79,
    [35] = 80, [36] = 80, [38] = 76,
}

local buffActive = false
local buffEndTick = 0
local lastBoostedWeapon = 0

local function getRemainingMs(endAt)
    endAt = tonumber(endAt)
    if not endAt then
        return nil
    end
    if endAt > 1000000000 then
        return math.max(0, (endAt - os.time()) * 1000)
    end
    return math.max(0, endAt - getTickCount())
end

local function boostLocalWeapon(weaponId)
    weaponId = tonumber(weaponId) or getPedWeapon(localPlayer) or 0
    if weaponId < 22 or weaponId > 38 then
        return
    end
    -- setWeaponProperty es solo servidor; la precisión la aplica gummy_buff_s.lua
    local stat = WEAPON_STAT[weaponId]
    if stat then
        setPedStat(localPlayer, stat, 1000)
    end
    lastBoostedWeapon = weaponId
end

local function applyMovementBuff()
    setGameSpeed(BUFF_GAME_SPEED)
    setGravity(BUFF_GRAVITY)
end

local function resetMovementBuff()
    setGameSpeed(1)
    setGravity(DEFAULT_GRAVITY)
    setCameraDrunkLevel(0)
    if type(resetShakeCamera) == "function" then
        resetShakeCamera()
    end
end

local gummyPreRenderAttached = false
local gummyPreRender
local detachGummyPreRender
local attachGummyPreRender

local function stopBuffLocal()
    if not buffActive then
        return
    end
    buffActive = false
    buffEndTick = 0
    lastBoostedWeapon = 0
    resetMovementBuff()
    detachGummyPreRender()
end

gummyPreRender = function()
    if not buffActive then
        detachGummyPreRender()
        return
    end
    if getTickCount() >= buffEndTick then
        stopBuffLocal()
        return
    end
    setCameraDrunkLevel(0)
    local weaponId = getPedWeapon(localPlayer) or 0
    if weaponId ~= lastBoostedWeapon and weaponId >= 22 and weaponId <= 38 then
        boostLocalWeapon(weaponId)
    end
end

detachGummyPreRender = function()
    if not gummyPreRenderAttached then return end
    removeEventHandler("onClientPreRender", root, gummyPreRender)
    gummyPreRenderAttached = false
end

attachGummyPreRender = function()
    if gummyPreRenderAttached then return end
    addEventHandler("onClientPreRender", root, gummyPreRender)
    gummyPreRenderAttached = true
end

local function startBuffLocal(durationMs, endAt)
    local remaining = getRemainingMs(endAt) or tonumber(durationMs) or 120000
    if remaining <= 0 then
        stopBuffLocal()
        return
    end
    buffActive = true
    buffEndTick = getTickCount() + remaining
    applyMovementBuff()
    setCameraDrunkLevel(0)
    boostLocalWeapon(getPedWeapon(localPlayer))
    triggerEvent("tacrecoil:suppress", localPlayer)
    triggerServerEvent("tacrecoil:resetSpread", localPlayer)
    triggerServerEvent("items:gummyWeaponBoost", localPlayer)
    attachGummyPreRender()
end

function isGummyBuffActive()
    if buffActive and getTickCount() < buffEndTick then
        return true
    end
    if getElementData(localPlayer, "gummyBuff") == true then
        local remaining = getRemainingMs(getElementData(localPlayer, "gummyBuffEnd"))
        if remaining and remaining > 0 then
            return true
        end
    end
    return false
end

addEvent("items:gummyBuffStart", true)
addEventHandler("items:gummyBuffStart", localPlayer, function(durationMs, endAt)
    if source ~= localPlayer then
        return
    end
    startBuffLocal(durationMs, endAt)
end)

addEvent("items:gummyBuffStop", true)
addEventHandler("items:gummyBuffStop", localPlayer, function()
    if source ~= localPlayer then
        return
    end
    stopBuffLocal()
end)

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName ~= "gummyBuff" and dataName ~= "gummyBuffEnd" then
        return
    end
    if getElementData(localPlayer, "gummyBuff") == true then
        local remaining = getRemainingMs(getElementData(localPlayer, "gummyBuffEnd"))
        if remaining and remaining > 0 then
            startBuffLocal(remaining, getElementData(localPlayer, "gummyBuffEnd"))
        end
    else
        stopBuffLocal()
    end
end)

addEventHandler("onClientPlayerWeaponSwitch", localPlayer, function(_, newWeapon)
    if not isGummyBuffActive() then
        return
    end
    boostLocalWeapon(newWeapon)
    triggerEvent("tacrecoil:suppress", localPlayer)
    triggerServerEvent("items:gummyWeaponBoost", localPlayer)
end)

-- Idle-zero: PreRender solo con buff activo (attach en startBuffLocal)

addEventHandler("onClientRestore", root, function()
    if getElementData(localPlayer, "gummyBuff") == true then
        local remaining = getRemainingMs(getElementData(localPlayer, "gummyBuffEnd"))
        if remaining and remaining > 0 then
            startBuffLocal(remaining, getElementData(localPlayer, "gummyBuffEnd"))
        end
        return
    end
    if buffActive then
        stopBuffLocal()
    end
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopBuffLocal()
end)
