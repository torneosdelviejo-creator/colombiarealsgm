--[[ CRP-HANDLINGS - Nitro/boost cliente (Shift)
     Cada bloque corresponde al client.lua original del vehiculo. ]]

local boostState = {}
local handlingTicks = {} -- [model] = { interval, fn, acc }

--- Resuelve ID para ticks/boost: prioriza custom (80024) si tiene tick propio; si no, base GTA.
local function getHandlingModel(element)
    if not isElement(element) then
        return nil
    end
    local custom, base
    local res = getResourceFromName("newmodels_red")
    if res and getResourceState(res) == "running" then
        custom = tonumber(exports.newmodels_red:getElementCustomModel(element))
        local ok, b = pcall(function()
            return exports.newmodels_red:getElementBaseModel(element)
        end)
        if ok and b then
            base = tonumber(b)
        elseif custom then
            base = tonumber(exports.newmodels_red:getBaseModelIdFromCustomModelId(custom))
        end
    end
    if not base then
        base = tonumber(getElementModel(element))
    end
    if custom and handlingTicks[custom] then
        return custom
    end
    if base and handlingTicks[base] then
        return base
    end
    return custom or base
end

local function scheduleHandlingReload(vehicle)
    if not isElement(vehicle) or getElementType(vehicle) ~= "vehicle" then
        return
    end
    setTimer(function(veh)
        if isElement(veh) and getPedOccupiedVehicle(localPlayer) == veh then
            triggerServerEvent("crp-handlings:requestReload", veh)
        end
    end, 1200, 1, vehicle)
end

local function getBoost(model)
    if boostState[model] == nil then
        boostState[model] = false
    end
    return boostState[model]
end

local function setBoost(model, value)
    boostState[model] = value
end

-- Un solo timer cliente: solo corre el tick del modelo del vehículo ocupado.

local function registerHandlingTick(model, interval, fn)
    handlingTicks[tonumber(model)] = {
        interval = math.max(50, tonumber(interval) or 50),
        fn = fn,
        acc = 0,
    }
end

local cachedVeh, cachedModel = nil, nil
local handlingTickTimer = nil

local function refreshOccupiedCache()
    local veh = getPedOccupiedVehicle(localPlayer)
    if veh ~= cachedVeh then
        cachedVeh = veh
        cachedModel = (veh and getHandlingModel(veh)) or nil
    elseif veh and not cachedModel then
        cachedModel = getHandlingModel(veh)
    end
    if not veh then
        cachedVeh, cachedModel = nil, nil
    end
end

local function stopHandlingTickTimer()
    if handlingTickTimer and isTimer(handlingTickTimer) then
        killTimer(handlingTickTimer)
    end
    handlingTickTimer = nil
end

local function startHandlingTickTimer()
    if handlingTickTimer and isTimer(handlingTickTimer) then
        return
    end
    handlingTickTimer = setTimer(function()
        refreshOccupiedCache()
        if not cachedModel then
            stopHandlingTickTimer()
            return
        end
        local tick = handlingTicks[cachedModel]
        if not tick then
            return
        end
        tick.acc = tick.acc + 50
        if tick.acc < tick.interval then
            return
        end
        tick.acc = 0
        if isElement(cachedVeh) then
            tick.fn(cachedVeh)
        end
    end, 50, 0)
end

addEventHandler("onClientPlayerVehicleEnter", localPlayer, function(veh)
    cachedVeh = veh
    cachedModel = getHandlingModel(veh)
    if cachedModel and handlingTicks[cachedModel] then
        startHandlingTickTimer()
    else
        stopHandlingTickTimer()
    end
end)

addEventHandler("onClientPlayerVehicleExit", localPlayer, function()
    cachedVeh, cachedModel = nil, nil
    stopHandlingTickTimer()
end)

addEventHandler("onClientResourceStop", resourceRoot, stopHandlingTickTimer)


local lastBikeHandling = {}

local function applyBikeBoostHandling(veh, cfg)
    local boost = getBoost(cfg.model)
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    local tractionLoss = speed > 0.6 and (cfg.tractionLossHigh or 0.88) or (cfg.tractionLossLow or cfg.baseTractionLoss or 1.1)
    local accel = boost and cfg.boostAccel or cfg.baseAccel
    local maxVel = boost and cfg.boostMaxVel or cfg.baseMaxVel
    local cacheKey = tostring(veh) .. ":" .. tostring(cfg.model)
    local last = lastBikeHandling[cacheKey]
    if last
        and last.tractionLoss == tractionLoss
        and last.tractionMultiplier == cfg.baseTraction
        and last.accel == accel
        and last.maxVel == maxVel then
        return
    end
    lastBikeHandling[cacheKey] = {
        tractionLoss = tractionLoss,
        tractionMultiplier = cfg.baseTraction,
        accel = accel,
        maxVel = maxVel,
    }
    setVehicleHandling(veh, "tractionLoss", tractionLoss)
    setVehicleHandling(veh, "tractionMultiplier", cfg.baseTraction)
    setVehicleHandling(veh, "engineAcceleration", accel)
    setVehicleHandling(veh, "maxVelocity", maxVel)
end

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 451-lamboSVJ | modelo 451
-- Igualado a 550-lambourus
-- ============================================================
local BOOST_451 = {
    baseAccel = 41.25,
    baseMaxVel = 337.5,
    baseTraction = 1.3,
    boostAccel = 56.25,
    boostMaxVel = 405.0,
    interval = 100,
}

registerHandlingTick(451, BOOST_451.interval, function(veh)
local cfg = BOOST_451
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(451) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 451 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_451.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 505-morillo-velocidad | modelo 505
-- ============================================================

local BOOST_505 = {
    baseAccel = 22.5,
    baseMaxVel = 225.0,
    baseTraction = 1.15,
    boostAccel = 41.25,
    boostMaxVel = 292.5,
    interval = 100,
}

registerHandlingTick(505, BOOST_505.interval, function(veh)
local cfg = BOOST_505
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(505) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 505 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_505.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 507-gwa-mansory | modelo 507
-- ============================================================
-- boostMaxVel es el techo del carro: con nitro y fase de motor no debe pasar de 420.
local BOOST_507 = {
    baseAccel = 66,
    baseMaxVel = 380,
    baseTraction = 2.3,
    boostAccel = 85.0,
    boostMaxVel = 420.0,
    interval = 100,
}

registerHandlingTick(507, BOOST_507.interval, function(veh)
local cfg = BOOST_507
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.40)
    else
        setVehicleHandling(veh, "tractionLoss", 0.36)
    end
    if getBoost(507) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
        setVehicleHandling(veh, "tractionMultiplier", cfg.baseTraction + 0.4)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
        setVehicleHandling(veh, "tractionMultiplier", cfg.baseTraction)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 507 then
        setVehicleHandling(source, "tractionMultiplier", 3.4)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_507.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 546-mercedes | modelo 546
-- ============================================================
local BOOST_546 = {
    baseAccel = 60,
    baseMaxVel = 400,
    baseTraction = 2.2,
    boostAccel = 90.0,
    boostMaxVel = 480.0,
    interval = 100,
}

registerHandlingTick(546, BOOST_546.interval, function(veh)
local cfg = BOOST_546
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.44)
    else
        setVehicleHandling(veh, "tractionLoss", 0.40)
    end
    if getBoost(546) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
        setVehicleHandling(veh, "tractionMultiplier", cfg.baseTraction + 0.4)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
        setVehicleHandling(veh, "tractionMultiplier", cfg.baseTraction)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 546 then
        setVehicleHandling(source, "tractionMultiplier", 3.2)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_546.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS EXCLUSIVOS]] 565-vel-camaro | modelo 565
-- ============================================================
local BOOST_565 = {
    baseAccel = 30,
    baseMaxVel = 200,
    baseTraction = 1.1,
    boostAccel = 45.0,
    boostMaxVel = 240.0,
    interval = 100,
}

registerHandlingTick(565, BOOST_565.interval, function(veh)
local cfg = BOOST_565
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(565) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 565 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_565.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 411-infernus | modelo 411
-- ============================================================
local BOOST_411 = {
    baseAccel = 30.0,
    baseMaxVel = 337.5,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 397.5,
    interval = 100,
}

registerHandlingTick(411, BOOST_411.interval, function(veh)
local cfg = BOOST_411
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(411) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 411 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_411.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 415-corvette | modelo 415
-- ============================================================
local BOOST_415 = {
    baseAccel = 37.5,
    baseMaxVel = 375.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 442.5,
    interval = 100,
}

registerHandlingTick(415, BOOST_415.interval, function(veh)
local cfg = BOOST_415
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(415) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 415 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_415.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 429-ferrari488 | modelo 429
-- ============================================================
local BOOST_429 = {
    baseAccel = 37.5,
    baseMaxVel = 375.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 442.5,
    interval = 100,
}

registerHandlingTick(429, BOOST_429.interval, function(veh)
local cfg = BOOST_429
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(429) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 429 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_429.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 458-solair | modelo 458
-- ============================================================
local BOOST_458 = {
    baseAccel = 25.5,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 41.25,
    boostMaxVel = 232.5,
    interval = 100,
}

registerHandlingTick(458, BOOST_458.interval, function(veh)
local cfg = BOOST_458
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(458) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 458 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_458.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 492-rollroyce | modelo 492
-- Igualado a 550-lambourus
-- ============================================================
local BOOST_492 = {
    baseAccel = 41.25,
    baseMaxVel = 337.5,
    baseTraction = 1.3,
    boostAccel = 56.25,
    boostMaxVel = 405.0,
    interval = 100,
}

registerHandlingTick(492, BOOST_492.interval, function(veh)
local cfg = BOOST_492
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(492) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 492 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_492.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 494-porscheGT3RS | modelo 494
-- ============================================================
local BOOST_494 = {
    baseAccel = 45.0,
    baseMaxVel = 375.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 442.5,
    interval = 100,
}

registerHandlingTick(494, BOOST_494.interval, function(veh)
local cfg = BOOST_494
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(494) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 494 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_494.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 496-mclarenp1 | modelo 496
-- ============================================================
local BOOST_496 = {
    baseAccel = 37.5,
    baseMaxVel = 375.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 442.5,
    interval = 100,
}

registerHandlingTick(496, BOOST_496.interval, function(veh)
local cfg = BOOST_496
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(496) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 496 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_496.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 517-audiR8 | modelo 517
-- ============================================================
local BOOST_517 = {
    baseAccel = 45.0,
    baseMaxVel = 450.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 532.5,
    interval = 100,
}

registerHandlingTick(517, BOOST_517.interval, function(veh)
local cfg = BOOST_517
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(517) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 517 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_517.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 550-lambourus | modelo 550
-- ============================================================
local BOOST_550 = {
    baseAccel = 41.25,
    baseMaxVel = 337.5,
    baseTraction = 1.3,
    boostAccel = 56.25,
    boostMaxVel = 405.0,
    interval = 100,
}

registerHandlingTick(550, BOOST_550.interval, function(veh)
local cfg = BOOST_550
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(550) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 550 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_550.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CARROS VIPS]] 561-mercedesbrabus | modelo 561
-- ============================================================
local BOOST_561 = {
    baseAccel = 30.0,
    baseMaxVel = 262.5,
    baseTraction = 1.1,
    boostAccel = 48.75,
    boostMaxVel = 322.5,
    interval = 100,
}

registerHandlingTick(561, BOOST_561.interval, function(veh)
local cfg = BOOST_561
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(561) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 561 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_561.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 400-lc300 | modelo 400
-- ============================================================
local BOOST_400 = {
    baseAccel = 30.0,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 48.75,
    boostMaxVel = 251.25,
    interval = 100,
}

registerHandlingTick(400, BOOST_400.interval, function(veh)
local cfg = BOOST_400
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(400) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 400 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_400.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 419v | modelo 419
-- ============================================================
local BOOST_419 = {
    baseAccel = 12.75,
    baseMaxVel = 150.0,
    baseTraction = 1.0,
    boostAccel = 31.5,
    boostMaxVel = 207.0,
    interval = 100,
}

registerHandlingTick(419, BOOST_419.interval, function(veh)
local cfg = BOOST_419
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(419) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 419 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_419.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 426v | modelo 426
-- ============================================================
local BOOST_426 = {
    baseAccel = 10.5,
    baseMaxVel = 112.5,
    baseTraction = 0.7,
    boostAccel = 29.25,
    boostMaxVel = 162.75,
    interval = 100,
}

registerHandlingTick(426, BOOST_426.interval, function(veh)
local cfg = BOOST_426
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(426) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 426 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_426.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 438v | modelo 438
-- ============================================================
local BOOST_438 = {
    baseAccel = 8.25,
    baseMaxVel = 127.5,
    baseTraction = 1.2,
    boostAccel = 27.0,
    boostMaxVel = 180.45,
    interval = 100,
}

registerHandlingTick(438, BOOST_438.interval, function(veh)
local cfg = BOOST_438
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(438) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 438 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_438.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 442v | modelo 442
-- ============================================================
local BOOST_442 = {
    baseAccel = 13.5,
    baseMaxVel = 262.5,
    baseTraction = 1.5,
    boostAccel = 32.25,
    boostMaxVel = 330.0,
    interval = 100,
}

registerHandlingTick(442, BOOST_442.interval, function(veh)
local cfg = BOOST_442
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(442) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 442 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_442.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 463v | modelo 463
-- ============================================================
local BOOST_463 = {
    baseAccel = 19.5,
    baseMaxVel = 135.0,
    baseTraction = 3.0,
    boostAccel = 38.25,
    boostMaxVel = 189.3,
    interval = 100,
}

registerHandlingTick(463, BOOST_463.interval, function(veh)
local cfg = BOOST_463
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(463) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 463 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_463.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 467-lambo | modelo 467
-- ============================================================
local BOOST_467 = {
    baseAccel = 30.0,
    baseMaxVel = 225.0,
    baseTraction = 1.1,
    boostAccel = 48.75,
    boostMaxVel = 292.5,
    interval = 100,
}

registerHandlingTick(467, BOOST_467.interval, function(veh)
local cfg = BOOST_467
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(467) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 467 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_467.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 479v | modelo 479
-- ============================================================
local BOOST_479 = {
    baseAccel = 30.0,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 48.75,
    boostMaxVel = 251.25,
    interval = 100,
}

registerHandlingTick(479, BOOST_479.interval, function(veh)
local cfg = BOOST_479
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(479) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 479 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_479.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 482v-burrito | modelo 482
-- ============================================================
local BOOST_482 = {
    baseAccel = 22.5,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 41.25,
    boostMaxVel = 251.25,
    interval = 100,
}

registerHandlingTick(482, BOOST_482.interval, function(veh)
local cfg = BOOST_482
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(482) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 482 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_482.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 516-lexus | modelo 516
-- ============================================================
local BOOST_516 = {
    baseAccel = 22.5,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 41.25,
    boostMaxVel = 251.25,
    interval = 100,
}

registerHandlingTick(516, BOOST_516.interval, function(veh)
local cfg = BOOST_516
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(516) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 516 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_516.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 521-fcr-900 | modelo 521
-- ============================================================
local BOOST_521 = {
    baseAccel = 52.5,
    baseMaxVel = 262.5,
    baseTraction = 1.51,
    boostAccel = 56.25,
    boostMaxVel = 330.0,
    interval = 100,
}

registerHandlingTick(521, BOOST_521.interval, function(veh)
local cfg = BOOST_521
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(521) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 521 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_521.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 522 / 581 / 586 — sync con applyConceMotoHandling (handlings.lua)
-- 586 = base de customs (ej. 80024 PDDUC)
-- ============================================================
local BIKE_CONCE_CFG = {
    baseAccel = 20.5,
    baseMaxVel = 300.0,
    baseTraction = 2.20,
    baseTractionLoss = 0.78,
    tractionLossHigh = 0.72,
    tractionLossLow = 0.78,
    boostAccel = 37.5,
    boostMaxVel = 345.0,
    interval = 200,
}

local function makeBikeBoost(model)
    return {
        model = model,
        baseAccel = BIKE_CONCE_CFG.baseAccel,
        baseMaxVel = BIKE_CONCE_CFG.baseMaxVel,
        baseTraction = BIKE_CONCE_CFG.baseTraction,
        baseTractionLoss = BIKE_CONCE_CFG.baseTractionLoss,
        tractionLossHigh = BIKE_CONCE_CFG.tractionLossHigh,
        tractionLossLow = BIKE_CONCE_CFG.tractionLossLow,
        boostAccel = BIKE_CONCE_CFG.boostAccel,
        boostMaxVel = BIKE_CONCE_CFG.boostMaxVel,
        interval = BIKE_CONCE_CFG.interval,
    }
end

local BOOST_522 = makeBikeBoost(522)
local BOOST_581 = makeBikeBoost(581)
local BOOST_586 = makeBikeBoost(586)
local BOOST_80024 = {
    model = 80024,
    baseAccel = 42,
    baseMaxVel = 340,
    baseTraction = 2.35,
    baseTractionLoss = 0.82,
    tractionLossHigh = 0.76,
    tractionLossLow = 0.82,
    boostAccel = 58,
    boostMaxVel = 390,
    interval = 100,
}

local function hookConceBikeEnter(model, cfg)
    addEventHandler("onClientVehicleStartEnter", root, function(player)
        if player ~= localPlayer or getHandlingModel(source) ~= model then
            return
        end
        setVehicleHandling(source, "tractionMultiplier", cfg.baseTraction)
        setVehicleHandling(source, "tractionLoss", cfg.baseTractionLoss)
    end)
end

registerHandlingTick(522, BIKE_CONCE_CFG.interval, function(veh)
    applyBikeBoostHandling(veh, BOOST_522)
end)
registerHandlingTick(581, BIKE_CONCE_CFG.interval, function(veh)
    applyBikeBoostHandling(veh, BOOST_581)
end)
registerHandlingTick(586, BIKE_CONCE_CFG.interval, function(veh)
    applyBikeBoostHandling(veh, BOOST_586)
end)
registerHandlingTick(80024, BOOST_80024.interval, function(veh)
    applyBikeBoostHandling(veh, BOOST_80024)
end)

hookConceBikeEnter(522, BOOST_522)
hookConceBikeEnter(581, BOOST_581)
hookConceBikeEnter(586, BOOST_586)
hookConceBikeEnter(80024, BOOST_80024)

-- ============================================================
-- [[CONCESIONARIO]] 540-grandcheroke | modelo 540
-- ============================================================
local BOOST_540 = {
    baseAccel = 22.5,
    baseMaxVel = 225.0,
    baseTraction = 1.15,
    boostAccel = 41.25,
    boostMaxVel = 292.5,
    interval = 100,
}

registerHandlingTick(540, BOOST_540.interval, function(veh)
local cfg = BOOST_540
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(540) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 540 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_540.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 543v | modelo 543
-- ============================================================
local BOOST_543 = {
    baseAccel = 10.5,
    baseMaxVel = 75.0,
    baseTraction = 1.2,
    boostAccel = 29.25,
    boostMaxVel = 118.5,
    interval = 100,
}

registerHandlingTick(543, BOOST_543.interval, function(veh)
local cfg = BOOST_543
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(543) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 543 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_543.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 549v | modelo 549
-- ============================================================
local BOOST_549 = {
    baseAccel = 15.0,
    baseMaxVel = 127.5,
    baseTraction = 1.4,
    boostAccel = 33.75,
    boostMaxVel = 180.45,
    interval = 100,
}

registerHandlingTick(549, BOOST_549.interval, function(veh)
local cfg = BOOST_549
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(549) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 549 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_549.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 551v | modelo 551
-- ============================================================
local BOOST_551 = {
    baseAccel = 16.5,
    baseMaxVel = 157.5,
    baseTraction = 1.05,
    boostAccel = 35.25,
    boostMaxVel = 215.85,
    interval = 100,
}

registerHandlingTick(551, BOOST_551.interval, function(veh)
local cfg = BOOST_551
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(551) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 551 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_551.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 554-raptor | modelo 554
-- ============================================================
local BOOST_554 = {
    baseAccel = 26.25,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 45.0,
    boostMaxVel = 251.25,
    interval = 100,
}

registerHandlingTick(554, BOOST_554.interval, function(veh)
local cfg = BOOST_554
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(554) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 554 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_554.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 555v | modelo 555
-- ============================================================
local BOOST_555 = {
    baseAccel = 45.0,
    baseMaxVel = 375.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 442.5,
    interval = 100,
}

registerHandlingTick(555, BOOST_555.interval, function(veh)
local cfg = BOOST_555
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(555) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 555 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_555.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 559v | modelo 559
-- ============================================================
local BOOST_559 = {
    baseAccel = 16.5,
    baseMaxVel = 375.0,
    baseTraction = 1.0,
    boostAccel = 35.25,
    boostMaxVel = 442.5,
    interval = 100,
}

registerHandlingTick(559, BOOST_559.interval, function(veh)
local cfg = BOOST_559
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(559) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 559 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_559.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 579v | modelo 579
-- ============================================================
local BOOST_579 = {
    baseAccel = 30.0,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 48.75,
    boostMaxVel = 251.25,
    interval = 100,
}

registerHandlingTick(579, BOOST_579.interval, function(veh)
local cfg = BOOST_579
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(579) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 579 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_579.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 580-cadilacc | modelo 580
-- ============================================================
local BOOST_580 = {
    baseAccel = 22.5,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 41.25,
    boostMaxVel = 251.25,
    interval = 100,
}

registerHandlingTick(580, BOOST_580.interval, function(veh)
local cfg = BOOST_580
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(580) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 580 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_580.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 585v | modelo 585
-- ============================================================
local BOOST_585 = {
    baseAccel = 15.0,
    baseMaxVel = 161.25,
    baseTraction = 2.0,
    boostAccel = 33.75,
    boostMaxVel = 220.27,
    interval = 100,
}

registerHandlingTick(585, BOOST_585.interval, function(veh)
local cfg = BOOST_585
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(585) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 585 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_585.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 587v | modelo 587
-- ============================================================
local BOOST_587 = {
    baseAccel = 15.0,
    baseMaxVel = 157.5,
    baseTraction = 2.0,
    boostAccel = 33.75,
    boostMaxVel = 215.85,
    interval = 100,
}

registerHandlingTick(587, BOOST_587.interval, function(veh)
local cfg = BOOST_587
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(587) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 587 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_587.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 600 | modelo 600
-- ============================================================
local BOOST_600 = {
    baseAccel = 45.0,
    baseMaxVel = 375.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 442.5,
    interval = 100,
}

registerHandlingTick(600, BOOST_600.interval, function(veh)
local cfg = BOOST_600
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(600) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 600 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_600.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 602v | modelo 602
-- ============================================================
local BOOST_602 = {
    baseAccel = 13.5,
    baseMaxVel = 195.0,
    baseTraction = 1.5,
    boostAccel = 32.25,
    boostMaxVel = 260.1,
    interval = 100,
}

registerHandlingTick(602, BOOST_602.interval, function(veh)
local cfg = BOOST_602
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(602) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 602 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_602.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] 603-Mercedes | modelo 603
-- ============================================================
local BOOST_603 = {
    baseAccel = 37.5,
    baseMaxVel = 225.0,
    baseTraction = 1.1,
    boostAccel = 56.25,
    boostMaxVel = 292.5,
    interval = 100,
}

registerHandlingTick(603, BOOST_603.interval, function(veh)
local cfg = BOOST_603
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(603) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 603 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_603.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[CONCESIONARIO]] sultan-lancer-evo | modelo 560
-- ============================================================
local BOOST_560 = {
    baseAccel = 26.25,
    baseMaxVel = 225.0,
    baseTraction = 1.1,
    boostAccel = 45.0,
    boostMaxVel = 292.5,
    interval = 100,
}

registerHandlingTick(560, BOOST_560.interval, function(veh)
local cfg = BOOST_560
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(560) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 560 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_560.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[MECA]] 525-grua-meca | modelo 525
-- ============================================================
local BOOST_525 = {
    baseAccel = 26.25,
    baseMaxVel = 150.0,
    baseTraction = 1.1,
    boostAccel = 45.0,
    boostMaxVel = 207.0,
    interval = 100,
}

registerHandlingTick(525, BOOST_525.interval, function(veh)
local cfg = BOOST_525
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(525) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 525 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_525.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[POLICIA]] 490-fbirancher | modelo 490
-- ============================================================
local BOOST_490 = {
    baseAccel = 26.25,
    baseMaxVel = 225.0,
    baseTraction = 1.1,
    boostAccel = 45.0,
    boostMaxVel = 292.5,
    interval = 100,
}

registerHandlingTick(490, BOOST_490.interval, function(veh)
local cfg = BOOST_490
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(490) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 490 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_490.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[POLICIA]] 597-policesf | modelo 597
-- ============================================================
local BOOST_597 = {
    baseAccel = 22.5,
    baseMaxVel = 187.5,
    baseTraction = 1.1,
    boostAccel = 41.25,
    boostMaxVel = 255.0,
    interval = 100,
}

registerHandlingTick(597, BOOST_597.interval, function(veh)
local cfg = BOOST_597
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(597) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 597 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_597.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[PROSEGUR]] 428-securicar | modelo 428
-- ============================================================
local BOOST_428 = {
    baseAccel = 15.0,
    baseMaxVel = 112.5,
    baseTraction = 1.1,
    boostAccel = 33.75,
    boostMaxVel = 180.0,
    interval = 100,
}

registerHandlingTick(428, BOOST_428.interval, function(veh)
local cfg = BOOST_428
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(428) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 428 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_428.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- ============================================================
-- [[SURA]] 418-ambulance-velocidad | modelo 416
-- ============================================================
local BOOST_416 = {
    baseAccel = 29.25,
    baseMaxVel = 157.5,
    baseTraction = 1.1,
    boostAccel = 48.0,
    boostMaxVel = 225.0,
    interval = 100,
}

registerHandlingTick(416, BOOST_416.interval, function(veh)
local cfg = BOOST_416
    local vx, vy, vz = getElementVelocity(veh)
    local speed = (vx^2 + vy^2 + vz^2)^0.5
    if speed > 0.6 then
        setVehicleHandling(veh, "tractionLoss", 0.88)
    else
        setVehicleHandling(veh, "tractionLoss", 0.80)
    end
    if getBoost(416) then
        setVehicleHandling(veh, "engineAcceleration", cfg.boostAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.boostMaxVel)
    else
        setVehicleHandling(veh, "engineAcceleration", cfg.baseAccel)
        setVehicleHandling(veh, "maxVelocity", cfg.baseMaxVel)
    end
end)

addEventHandler("onClientVehicleStartEnter", root, function(player)
    if player == localPlayer and getHandlingModel(source) == 416 then
        setVehicleHandling(source, "tractionMultiplier", 1.6)
        setTimer(function(veh)
            if isElement(veh) then
                setVehicleHandling(veh, "tractionMultiplier", BOOST_416.baseTraction)
            end
        end, 2000, 1, source)
    end
end)

-- Tecla Shift: nitro para modelos con boost
bindKey("lshift", "down", function()
    local veh = getPedOccupiedVehicle(localPlayer)
    if not veh then return end
    local model = getHandlingModel(veh)
    if model == 400 then setBoost(400, true) end
    if model == 411 then setBoost(411, true) end
    if model == 415 then setBoost(415, true) end
    if model == 416 then setBoost(416, true) end
    if model == 419 then setBoost(419, true) end
    if model == 426 then setBoost(426, true) end
    if model == 428 then setBoost(428, true) end
    if model == 429 then setBoost(429, true) end
    if model == 438 then setBoost(438, true) end
    if model == 442 then setBoost(442, true) end
    if model == 451 then setBoost(451, true) end
    if model == 458 then setBoost(458, true) end
    if model == 463 then setBoost(463, true) end
    if model == 467 then setBoost(467, true) end
    if model == 479 then setBoost(479, true) end
    if model == 482 then setBoost(482, true) end
    if model == 490 then setBoost(490, true) end
    if model == 492 then setBoost(492, true) end
    if model == 494 then setBoost(494, true) end
    if model == 496 then setBoost(496, true) end
    if model == 505 then setBoost(505, true) end
    if model == 507 then setBoost(507, true) end
    if model == 516 then setBoost(516, true) end
    if model == 517 then setBoost(517, true) end
    if model == 521 then setBoost(521, true) end
    if model == 522 then setBoost(522, true) end
    if model == 581 then setBoost(581, true) end
    if model == 586 then setBoost(586, true) end
    if model == 80024 then setBoost(80024, true) end
    if model == 525 then setBoost(525, true) end
    if model == 540 then setBoost(540, true) end
    if model == 543 then setBoost(543, true) end
    if model == 546 then setBoost(546, true) end
    if model == 549 then setBoost(549, true) end
    if model == 550 then setBoost(550, true) end
    if model == 551 then setBoost(551, true) end
    if model == 554 then setBoost(554, true) end
    if model == 555 then setBoost(555, true) end
    if model == 559 then setBoost(559, true) end
    if model == 560 then setBoost(560, true) end
    if model == 561 then setBoost(561, true) end
    if model == 565 then setBoost(565, true) end
    if model == 579 then setBoost(579, true) end
    if model == 580 then setBoost(580, true) end
    if model == 585 then setBoost(585, true) end
    if model == 587 then setBoost(587, true) end
    if model == 597 then setBoost(597, true) end
    if model == 600 then setBoost(600, true) end
    if model == 602 then setBoost(602, true) end
    if model == 603 then setBoost(603, true) end
end)

bindKey("lshift", "up", function()
    setBoost(400, false)
    setBoost(411, false)
    setBoost(415, false)
    setBoost(416, false)
    setBoost(419, false)
    setBoost(426, false)
    setBoost(428, false)
    setBoost(429, false)
    setBoost(438, false)
    setBoost(442, false)
    setBoost(451, false)
    setBoost(458, false)
    setBoost(463, false)
    setBoost(467, false)
    setBoost(479, false)
    setBoost(482, false)
    setBoost(490, false)
    setBoost(492, false)
    setBoost(494, false)
    setBoost(496, false)
    setBoost(505, false)
    setBoost(507, false)
    setBoost(516, false)
    setBoost(517, false)
    setBoost(521, false)
    setBoost(522, false)
    setBoost(581, false)
    setBoost(586, false)
    setBoost(80024, false)
    setBoost(525, false)
    setBoost(540, false)
    setBoost(543, false)
    setBoost(546, false)
    setBoost(549, false)
    setBoost(550, false)
    setBoost(551, false)
    setBoost(554, false)
    setBoost(555, false)
    setBoost(559, false)
    setBoost(560, false)
    setBoost(561, false)
    setBoost(565, false)
    setBoost(579, false)
    setBoost(580, false)
    setBoost(585, false)
    setBoost(587, false)
    setBoost(597, false)
    setBoost(600, false)
    setBoost(602, false)
    setBoost(603, false)
end)

addEventHandler("onClientVehicleEnter", root, function(player)
    if player == localPlayer then
        scheduleHandlingReload(source)
    end
end)

addEventHandler("newmodels_red:setElementCustomModel", root, function()
    if getElementType(source) ~= "vehicle" then
        return
    end
    if getPedOccupiedVehicle(localPlayer) == source then
        scheduleHandlingReload(source)
    end
end)

addEventHandler("onClientElementStreamIn", root, function()
    if getElementType(source) ~= "vehicle" then
        return
    end
    if getPedOccupiedVehicle(localPlayer) == source then
        scheduleHandlingReload(source)
    end
end)