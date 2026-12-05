--[[ RCP — cámara y bloqueo de controles durante reanimación ]]

local rcpCamViewSaved = nil
local rcpActive = false
local rcpGuardAttached = false
local rcpKeyAttached = false

local BLOCKED_CONTROLS = {
    "jump", "sprint", "fire", "action",
    "forwards", "backwards", "left", "right", "crouch",
}

local BLOCKED_KEYS = {
    space = true,
    jump = true,
    lshift = true,
    rshift = true,
    w = true,
    a = true,
    s = true,
    d = true,
}

local function setCameraForRCP()
    if getCameraViewMode and setCameraViewMode then
        rcpCamViewSaved = { getCameraViewMode() }
        setCameraViewMode(1, 1)
    end
end

local function restoreCameraAfterRCP()
    if rcpCamViewSaved and setCameraViewMode then
        local v, p = rcpCamViewSaved[1], rcpCamViewSaved[2]
        setCameraViewMode(v or 1, p or 1)
        rcpCamViewSaved = nil
    end
end

local function forceRcpControls()
    for _, ctrl in ipairs(BLOCKED_CONTROLS) do
        toggleControl(ctrl, false)
    end
    if isElement(localPlayer) then
        setPedControlState(localPlayer, "jump", false)
        setPedControlState(localPlayer, "sprint", false)
        setPedControlState(localPlayer, "fire", false)
        setPedControlState(localPlayer, "action", false)
    end
end

local function releaseRcpControls()
    for _, ctrl in ipairs(BLOCKED_CONTROLS) do
        toggleControl(ctrl, true)
    end
end

local function isRcpActiveNow()
    return rcpActive or getElementData(localPlayer, "panelInteractivo:rcpActive") == true
end

local function onRcpGuard()
    if not isRcpActiveNow() then
        if rcpActive then
            onTerminarRCP()
        end
        return
    end
    rcpActive = true
    forceRcpControls()
end

local function onRcpKey(key, press)
    if not press or not rcpActive then
        return
    end
    key = tostring(key or ""):lower()
    if BLOCKED_KEYS[key] then
        cancelEvent()
    end
end

local function syncRcpGuardHandlers()
    local active = isRcpActiveNow()
    if active and not rcpGuardAttached then
        addEventHandler("onClientPreRender", root, onRcpGuard, true, "high+998")
        rcpGuardAttached = true
    elseif not active and rcpGuardAttached then
        removeEventHandler("onClientPreRender", root, onRcpGuard)
        rcpGuardAttached = false
    end
    if active and not rcpKeyAttached then
        addEventHandler("onClientKey", root, onRcpKey, true, "high+998")
        rcpKeyAttached = true
    elseif not active and rcpKeyAttached then
        removeEventHandler("onClientKey", root, onRcpKey)
        rcpKeyAttached = false
    end
end

local function onIniciarRCP()
    rcpActive = true
    setCameraForRCP()
    forceRcpControls()
    syncRcpGuardHandlers()
end

local function onTerminarRCP()
    rcpActive = false
    restoreCameraAfterRCP()
    releaseRcpControls()
    syncRcpGuardHandlers()
end

local RCP_EVENTS = {
    { name = "panelInteractivo:iniciarRCP", handler = onIniciarRCP },
    { name = "panelInteractivo:terminarRCP", handler = onTerminarRCP },
    { name = "sura_iniciarRCP", handler = onIniciarRCP },
    { name = "sura_terminarRCP", handler = onTerminarRCP },
}

for _, entry in ipairs(RCP_EVENTS) do
    addEvent(entry.name, true)
    addEventHandler(entry.name, root, entry.handler)
end

addEventHandler("onClientElementDataChange", localPlayer, function(dataName)
    if dataName == "panelInteractivo:rcpActive" then
        if getElementData(localPlayer, dataName) == true then
            onIniciarRCP()
        else
            onTerminarRCP()
        end
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    rcpActive = false
    releaseRcpControls()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    onTerminarRCP()
end)
