-- Recuperacion de vinilos/shaders tras perdida de contexto Direct3D (minimizar, etc.)
-- Alt+Tab simple (didClearRenderTargets=false) no debe recargar nada: evita freeze al volver.

local restoreBatchTimer = nil

local function cancelRestoreBatch()
    if restoreBatchTimer and isTimer(restoreBatchTimer) then
        killTimer(restoreBatchTimer)
    end
    restoreBatchTimer = nil
end

local function refreshStreamedVehiclePaintjobs()
    cancelRestoreBatch()

    if type(restoreVehicleVinilosShaders) == "function" then
        pcall(restoreVehicleVinilosShaders)
        return
    end

    local vehicles = getElementsByType("vehicle", root, true)
    local index = 1
    local batchSize = 6

    local function processBatch()
        local processed = 0
        while index <= #vehicles and processed < batchSize do
            local veh = vehicles[index]
            index = index + 1
            if isElement(veh) and isElementStreamedIn(veh) then
                local paintjob = getVehiclePaintjob(veh)
                setVehiclePaintjob(veh, paintjob)
                processed = processed + 1
            end
        end

        if index <= #vehicles then
            restoreBatchTimer = setTimer(processBatch, 40, 1)
        else
            restoreBatchTimer = nil
        end
    end

    setTimer(processBatch, 120, 1)
end

addEventHandler("onClientRestore", root, function(didClearRenderTargets)
    if didClearRenderTargets == false then
        return
    end
    refreshStreamedVehiclePaintjobs()
end)

addEventHandler("onClientResourceStop", resourceRoot, function()
    cancelRestoreBatch()
end)
