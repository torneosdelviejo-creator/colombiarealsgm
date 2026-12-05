local CFG = PASAJERO579_CFG or {}
local TOGGLE_KEY = tostring(CFG.toggleKey or "p"):lower()

local lastToggleTick = 0
local TOGGLE_COOLDOWN_MS = 450

local function canUsePasajeroKey()
    if isPedDead(localPlayer) then
        return false
    end
    if isCursorShowing() and guiGetInputMode() == "no_binds_when_editing" then
        return false
    end
    return true
end

local function togglePasajeroKey()
    if not canUsePasajeroKey() then
        return
    end

    local now = getTickCount()
    if now - lastToggleTick < TOGGLE_COOLDOWN_MS then
        return
    end
    lastToggleTick = now

    triggerServerEvent("crp_579_pasajero:toggle", localPlayer)
end

bindKey(TOGGLE_KEY, "down", togglePasajeroKey)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unbindKey(TOGGLE_KEY, "down", togglePasajeroKey)
end)
