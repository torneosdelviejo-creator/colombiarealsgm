local CFG = PASAJERO_CFG or {}
local DATA_KEY = "crp_basurero_pasajero:vehicle"

local camera = {
    active = false,
    savedFov = nil,
}

local FOV_MODE = "player"

local function getCamCfg()
    return CFG.camera or {}
end

local function isPasajeroAttached()
    return isElement(getElementData(localPlayer, DATA_KEY))
end

local function applyCameraFov(fov)
    if not fov or type(setCameraFieldOfView) ~= "function" then
        return
    end
    setCameraFieldOfView(FOV_MODE, fov, true)
end

local function restoreCameraFov()
    if type(setCameraFieldOfView) ~= "function" then
        return
    end
    if camera.savedFov then
        setCameraFieldOfView(FOV_MODE, camera.savedFov, true)
        camera.savedFov = nil
    end
end

function startPasajeroCamera()
    if camera.active then
        return
    end

    local cfg = getCamCfg()
    camera.active = true

    if type(getCameraFieldOfView) == "function" then
        camera.savedFov = getCameraFieldOfView(FOV_MODE)
    end

    if type(setCameraClip) == "function" then
        setCameraClip(
            cfg.clipObjects ~= false,
            cfg.clipVehicles ~= false,
            cfg.clipTerrain ~= false
        )
    end

    -- Camara nativa del juego: mouse libre, sin setCameraMatrix cada frame.
    if type(setCameraViewMode) == "function" then
        setCameraViewMode(tonumber(cfg.viewMode) or 0)
    end
    setCameraTarget(localPlayer)

    if cfg.defaultFov then
        applyCameraFov(cfg.defaultFov)
    end
end

function stopPasajeroCamera()
    if not camera.active then
        return
    end

    camera.active = false

    if type(setCameraClip) == "function" then
        setCameraClip(true, true, true)
    end

    restoreCameraFov()

    if isElement(localPlayer) then
        setCameraTarget(localPlayer)
    end
end

local function refreshCameraState()
    if isPasajeroAttached() then
        startPasajeroCamera()
    else
        stopPasajeroCamera()
    end
end

addEventHandler("onClientElementDataChange", localPlayer, function(key)
    if key == DATA_KEY then
        refreshCameraState()
        setTimer(refreshCameraState, 150, 1)
    end
end)

addEventHandler("onClientResourceStart", resourceRoot, function()
    refreshCameraState()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    stopPasajeroCamera()
end)

addEventHandler("onClientPlayerWasted", localPlayer, function()
    stopPasajeroCamera()
end)
