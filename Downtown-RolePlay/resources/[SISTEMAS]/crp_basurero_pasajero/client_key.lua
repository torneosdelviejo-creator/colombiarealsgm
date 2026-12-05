local CFG = PASAJERO_CFG or {}
local TOGGLE_KEY = tostring(CFG.toggleKey or "p"):lower()
local BAG_KEY = "crp_bolsa_basura:active"
local THROWING_KEY = "crp_bolsa_basura:throwing"

local lastToggleTick = 0
local TOGGLE_COOLDOWN_MS = 450

local function isCarryingOrThrowingBag()
    if getElementData(localPlayer, BAG_KEY) == true then
        return true
    end
    if getElementData(localPlayer, THROWING_KEY) == true then
        return true
    end
    return false
end

local function canUsePasajeroKey()
    if isPedDead(localPlayer) then
        return false
    end
    if isCarryingOrThrowingBag() then
        return false
    end
    if isCursorShowing() and guiGetInputMode() == "no_binds_when_editing" then
        return false
    end
    return true
end

local function togglePasajeroKey()
    if not canUsePasajeroKey() then
        if isCarryingOrThrowingBag() then
            outputChatBox("No puedes subir mientras llevas basura o la estas depositando.", 255, 200, 100)
        end
        return
    end

    local now = getTickCount()
    if now - lastToggleTick < TOGGLE_COOLDOWN_MS then
        return
    end
    lastToggleTick = now

    triggerServerEvent("crp_basurero_pasajero:toggle", localPlayer)
end

bindKey(TOGGLE_KEY, "down", togglePasajeroKey)

addEventHandler("onClientResourceStop", resourceRoot, function()
    unbindKey(TOGGLE_KEY, "down", togglePasajeroKey)
end)
