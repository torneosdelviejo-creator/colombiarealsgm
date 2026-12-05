--[[
    CRP-HANDLINGS - Resource unificado de velocidades/handlings
    Reemplaza todos los recursos individuales en [VELOCIDADES]
]]

local baseHandling = {}
local reloadTimers = {}
local loadAllTimer = nil
local clientReloadCooldown = {}
local CLIENT_RELOAD_COOLDOWN_MS = 2000

local BATCH_SIZE = 6
local BATCH_INTERVAL_MS = 200
local FOLLOWUP_DELAYS = { 400, 1200, 2500 }

local function isNewmodelsAvailable()
    local res = getResourceFromName("newmodels_red")
    return res and getResourceState(res) == "running"
end

--- ID para buscar en HANDLINGS: custom (80024) → base (586/522), o ID GTA nativo.
local function resolveHandlingModel(element)
    local candidates = {}

    local function push(id)
        id = tonumber(id)
        if id and not candidates[id] then
            candidates[#candidates + 1] = id
            candidates[id] = true
        end
    end

    if isNewmodelsAvailable() then
        local custom = exports.newmodels_red:getElementCustomModel(element)
        push(custom)
        if custom then
            push(exports.newmodels_red:getBaseModelIdFromCustomModelId(custom))
        end
        local ok, base = pcall(function()
            return exports.newmodels_red:getElementBaseModel(element)
        end)
        if ok then
            push(base)
        end
    end

    -- getElementModel nativo de MTA (base física); newmodels no lo pisa en este resource
    push(getElementModel(element))

    for i = 1, #candidates do
        local id = candidates[i]
        if HANDLINGS[id] then
            return id
        end
    end

    return candidates[1] or getElementModel(element)
end

function registerBaseHandling(vehicle, accel, maxVel)
    if isElement(vehicle) then
        baseHandling[vehicle] = {
            engineAcceleration = accel,
            maxVelocity = maxVel,
        }
    end
end

function adjustVehicleSpeed(vehicle)
    if not isElement(vehicle) or not baseHandling[vehicle] then
        return
    end
    local health = getElementHealth(vehicle)
    local factor = math.max((health / 1000) ^ 2, 0.1)
    setVehicleHandling(vehicle, "engineAcceleration", baseHandling[vehicle].engineAcceleration * factor)
    setVehicleHandling(vehicle, "maxVelocity", baseHandling[vehicle].maxVelocity * factor)
end

function applySpecialPaintjob(v)
    local model = resolveHandlingModel(v)
    if model == 504 or model == 576 then
        setVehiclePaintjob(v, 2)
        setVehicleColor(v, 0, 213, 255)
    end
end

function enforceMinimumBrake(v)
    if not isElement(v) or getElementType(v) ~= "vehicle" then
        return
    end
    if getVehicleType(v) == "Bike" or getVehicleType(v) == "BMX" then
        return
    end
    local brake = tonumber(getVehicleHandling(v).brakeDeceleration) or 0
    if brake < 150 then
        setVehicleHandling(v, "brakeDeceleration", 150)
    end
end

function loadHandling(v)
    if not v or not isElement(v) or getElementType(v) ~= "vehicle" then
        return false
    end

    local model = resolveHandlingModel(v)
    local fn = HANDLINGS[model]
    if fn then
        fn(v)
        local h = getVehicleHandling(v)
        registerBaseHandling(v, h.engineAcceleration, h.maxVelocity)
        applySpecialPaintjob(v)
        enforceMinimumBrake(v)
        adjustVehicleSpeed(v)
        return true
    end

    applySpecialPaintjob(v)
    enforceMinimumBrake(v)
    return false
end

local function clearReloadTimers(vehicle)
    local timers = reloadTimers[vehicle]
    if not timers then
        return
    end
    for _, timer in ipairs(timers) do
        if isTimer(timer) then
            killTimer(timer)
        end
    end
    reloadTimers[vehicle] = nil
end

local function reapplyMechanicPhases(vehicle)
    local res = getResourceFromName("vehicles_auxiliar")
    if res and getResourceState(res) == "running" then
        pcall(function()
            exports.vehicles_auxiliar:resolicitarMejora(vehicle)
        end)
    end
end

local function applyHandlingForVehicle(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return
    end
    loadHandling(vehicle)
    reapplyMechanicPhases(vehicle)
end

local function cancelLoadAllBatch()
    if loadAllTimer and isTimer(loadAllTimer) then
        killTimer(loadAllTimer)
        loadAllTimer = nil
    end
end

--- Recarga escalonada al arrancar el recurso (evita network trouble).
local function loadAllHandlingsBatched()
    cancelLoadAllBatch()

    local vehicles = getElementsByType("vehicle")
    local index = 1

    local function processBatch()
        local processed = 0
        while index <= #vehicles and processed < BATCH_SIZE do
            local vehicle = vehicles[index]
            index = index + 1
            processed = processed + 1
            if isElement(vehicle) then
                applyHandlingForVehicle(vehicle)
            end
        end

        if index <= #vehicles then
            loadAllTimer = setTimer(processBatch, BATCH_INTERVAL_MS, 1)
        else
            loadAllTimer = nil
        end
    end

    if #vehicles > 0 then
        processBatch()
    end
end

--- Reintentos solo para un vehículo (enter, spawn, custom model, etc.).
function scheduleHandlingReload(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return
    end

    clearReloadTimers(vehicle)
    reloadTimers[vehicle] = {}

    applyHandlingForVehicle(vehicle)

    for _, delay in ipairs(FOLLOWUP_DELAYS) do
        local timer = setTimer(function(veh)
            if isElement(veh) then
                applyHandlingForVehicle(veh)
            end
        end, delay, 1, vehicle)
        reloadTimers[vehicle][#reloadTimers[vehicle] + 1] = timer
    end
end

addEventHandler("onResourceStart", resourceRoot, loadAllHandlingsBatched)

addEventHandler("onResourceStop", resourceRoot, function()
    cancelLoadAllBatch()
    for vehicle in pairs(reloadTimers) do
        clearReloadTimers(vehicle)
    end
end)

addEventHandler("onVehicleCreate", root, function()
    scheduleHandlingReload(source)
end)

addEventHandler("onVehicleEnter", root, function(_, seat)
    if tonumber(seat) ~= 0 then
        return
    end
    scheduleHandlingReload(source)
end)

addEventHandler("onElementHealthChange", root, function()
    if getElementType(source) == "vehicle" and baseHandling[source] then
        adjustVehicleSpeed(source)
    end
end)

addEventHandler("onElementDestroy", root, function()
    clearReloadTimers(source)
    baseHandling[source] = nil
    if getElementType(source) == "vehicle" then
        clientReloadCooldown[tostring(source)] = nil
    end
end)

addEventHandler("newmodels_red:setElementCustomModel", root, function()
    if getElementType(source) == "vehicle" then
        scheduleHandlingReload(source)
    end
end)

addEventHandler("onResourceStart", root, function(startedRes)
    if getResourceName(startedRes) == "newmodels_red" then
        setTimer(loadAllHandlingsBatched, 1200, 1)
    end
end)

addEvent("crp-handlings:requestReload", true)
addEventHandler("crp-handlings:requestReload", root, function()
    if not isElement(source) or getElementType(source) ~= "vehicle" then
        return
    end
    if client and getPedOccupiedVehicle(client) ~= source then
        return
    end
    local now = getTickCount()
    local key = tostring(source)
    local last = clientReloadCooldown[key] or 0
    if now - last < CLIENT_RELOAD_COOLDOWN_MS then
        return
    end
    clientReloadCooldown[key] = now
    applyHandlingForVehicle(source)
end)
