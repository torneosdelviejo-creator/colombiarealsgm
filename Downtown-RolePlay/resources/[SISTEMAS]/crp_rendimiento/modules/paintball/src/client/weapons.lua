--[[ Paintball: Q / E / rueda cambian de arma al toque (sin mash). ]]

local PB_SLOTS = { 2, 5 } -- silenced, AK
local lastCycle = 0
local CYCLE_MS = 40
local nativeOff = false

local function inPaintball()
    return getElementData(localPlayer, "jugando") == true
end

local function setNativeSwitch(enabled)
    toggleControl("next_weapon", enabled)
    toggleControl("previous_weapon", enabled)
    nativeOff = not enabled
end

local function cyclePaintballWeapon(dir)
    if not inPaintball() then
        return false
    end
    if isChatBoxInputActive() or isConsoleActive() then
        return false
    end
    local now = getTickCount()
    if now - lastCycle < CYCLE_MS then
        return true
    end
    lastCycle = now

    local cur = getPedWeaponSlot(localPlayer)
    local idx = 1
    for i = 1, #PB_SLOTS do
        if PB_SLOTS[i] == cur then
            idx = i
            break
        end
    end
    idx = idx + (dir or 1)
    if idx < 1 then
        idx = #PB_SLOTS
    elseif idx > #PB_SLOTS then
        idx = 1
    end
    setPedWeaponSlot(localPlayer, PB_SLOTS[idx])
    return true
end

local function syncNative()
    if inPaintball() then
        if not nativeOff then
            setNativeSwitch(false)
        end
    elseif nativeOff then
        setNativeSwitch(true)
    end
end

addEventHandler("onClientKey", root, function(key, press)
    if not press then
        return
    end
    if not inPaintball() then
        return
    end
    local dir = 0
    if key == "q" or key == "mouse_wheel_down" then
        dir = -1
    elseif key == "e" or key == "mouse_wheel_up" then
        dir = 1
    end
    if dir == 0 then
        return
    end
    if cyclePaintballWeapon(dir) then
        cancelEvent()
    end
end, true, "high+5")

bindKey("q", "down", function()
    cyclePaintballWeapon(-1)
end)
bindKey("e", "down", function()
    cyclePaintballWeapon(1)
end)

addEventHandler("sistema-paintball:iniciarPartida", root, function()
    setNativeSwitch(false)
    setTimer(function()
        if inPaintball() then
            setPedWeaponSlot(localPlayer, 5)
        end
    end, 200, 1)
end)

addEventHandler("sistema-paintball:finalizarPartida", root, function()
    setNativeSwitch(true)
end)

addEventHandler("sistema-paintball:revivirCliente", root, function()
    if inPaintball() then
        setNativeSwitch(false)
    end
end)

setTimer(syncNative, 1500, 0)
