local DATA_KEY = "crp_579_pasajero:vehicle"

local controlsActive = false

local BLOCKED_CONTROLS = {
    "forwards",
    "backwards",
    "left",
    "right",
    "jump",
    "sprint",
    "walk",
    "crouch",
    "enter_exit",
    "enter_passenger",
    "aim_weapon",
    "fire",
    "vehicle_fire",
    "vehicle_secondary_fire",
    "action",
    "look_left",
    "look_right",
    "look_behind",
}

local function isPasajeroAttached()
    return isElement(getElementData(localPlayer, DATA_KEY))
end

local function setPasajeroControls(gameEnabled)
    for i = 1, #BLOCKED_CONTROLS do
        toggleControl(BLOCKED_CONTROLS[i], gameEnabled)
    end
    toggleControl("change_camera", true)
end

function startPasajero579Controls()
    if controlsActive then
        return
    end
    controlsActive = true
    setPasajeroControls(false)
    if type(setPedGravity) == "function" then
        setPedGravity(localPlayer, 0)
    end
end

function stopPasajero579Controls()
    if not controlsActive then
        return
    end
    controlsActive = false
    setPasajeroControls(true)
    if type(setPedGravity) == "function" then
        setPedGravity(localPlayer, 0.008)
    end
end

local function refreshControlsState()
    if isPasajeroAttached() then
        startPasajero579Controls()
    else
        stopPasajero579Controls()
    end
end

addEventHandler("onClientElementDataChange", localPlayer, function(key)
    if key == DATA_KEY then
        refreshControlsState()
        setTimer(refreshControlsState, 100, 1)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    refreshControlsState()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopPasajero579Controls()
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    stopPasajero579Controls()
end)
