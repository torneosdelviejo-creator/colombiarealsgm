local lastEject = {}

local function getPingCompensation(player)
    local cfg = Config.pingCompensation or {}
    if cfg.enabled == false then
        return 0, cfg
    end

    local ping = isElement(player) and (getPlayerPing(player) or 0) or 0
    local high = tonumber(cfg.highPing) or 100
    local maxPing = math.max(high + 1, tonumber(cfg.maxPing) or 280)
    if ping <= high then
        return 0, cfg
    end

    local factor = math.min(1, (ping - high) / (maxPing - high))
    return factor, cfg
end

local function getServerSpeedTolerance(player)
    local factor, cfg = getPingCompensation(player)
    local base = 25
    local extra = 45 * factor
    return base + extra
end

local function isExcludedVehicle(vehicle)
    if not isElement(vehicle) then return true end
    return Config.excludeTypes[getVehicleType(vehicle)] == true
end

--- Sincroniza Cinto (crash) + player.cinturon (HUD / placas / sistemas viejos)
local function setSeatbeltState(player, on)
    if not isElement(player) then
        return
    end
    on = on and true or false
    setElementData(player, 'Cinto', on)
    setElementData(player, 'player.cinturon', on)
end

local function playerHasSeatbelt(player)
    return getElementData(player, 'Cinto') == true
        or getElementData(player, 'player.cinturon') == true
end

local function smashFrontGlass(vehicle)
    setVehiclePanelState(vehicle, 4, 3)
    setVehiclePanelState(vehicle, 0, math.min(3, (getVehiclePanelState(vehicle, 0) or 0) + 2))
    setVehiclePanelState(vehicle, 1, math.min(3, (getVehiclePanelState(vehicle, 1) or 0) + 2))
    for door = 2, 5 do
        local state = getVehicleDoorState(vehicle, door) or 0
        if state < 2 then
            setVehicleDoorState(vehicle, door, 2)
        end
    end
end

--- Servidor: recortar spawn contra paredes (misma idea que el cliente).
local function clampSpawnAgainstWalls(ox, oy, oz, tx, ty, tz, ignoreElement)
    local cfg = Config.eject or {}
    local maxDist = tonumber(cfg.maxSpawnDistance) or 2.2
    local groundOff = tonumber(cfg.groundOffset) or 0.15

    local dx, dy, dz = tx - ox, ty - oy, tz - oz
    local dist = math.sqrt(dx * dx + dy * dy + dz * dz)
    if dist > maxDist and dist > 0.001 then
        local scale = maxDist / dist
        tx = ox + dx * scale
        ty = oy + dy * scale
        tz = oz + dz * scale
        dist = maxDist
    end

    -- En servidor no usamos processLineOfSight porque no siempre está disponible.
    -- El corte fino contra paredes queda del lado cliente; aquí solo limitamos distancia
    -- y evitamos dejar al jugador muy por debajo del vehículo.
    if tz < oz - 0.2 then
        tz = oz - 0.2
    end
    if tz > oz + 1.6 then
        tz = oz + 1.6
    end
    tz = tz + groundOff

    return tx, ty, tz
end

local function clampVelocity(fx, fy, fz)
    local maxSpeed = tonumber((Config.eject or {}).maxSpeed) or 0.72
    local speed = math.sqrt(fx * fx + fy * fy + fz * fz)
    if speed > maxSpeed and speed > 0 then
        local scale = maxSpeed / speed
        return fx * scale, fy * scale, fz * scale
    end
    return fx, fy, fz
end

local function shouldKnockoutAfterEject(player)
    if not isElement(player) then return false end
    if isPedDead(player) then return false end
    if getElementData(player, 'muerto') == true then return false end
    return getElementHealth(player) > 0
end

local function clearCrashKnockout(player)
    if not isElement(player) then return end
    if getElementData(player, 'crpCrashKnockout') ~= true then return end

    removeElementData(player, 'crpCrashKnockout')
    setElementFrozen(player, false)
    toggleAllControls(player, true, true, true)
    setPedAnimation(player, false)
    triggerClientEvent(player, 'crp_vehicle_crash:knockoutEnd', player)
end

local function applyCrashKnockout(player)
    if not shouldKnockoutAfterEject(player) then return end
    if getElementData(player, 'crpCrashKnockout') == true then return end

    local anim = Config.knockoutAnim or {}
    setElementData(player, 'crpCrashKnockout', true)
    setElementFrozen(player, true)
    setElementVelocity(player, 0, 0, 0)
    toggleAllControls(player, false)
    toggleControl(player, 'chatbox', true)
    setPedAnimation(player, anim.block or 'crack', anim.name or 'crckidle4', -1, true, false, false, true)
    triggerClientEvent(player, 'crp_vehicle_crash:knockout', player)

    setTimer(clearCrashKnockout, Config.knockoutMs or 15000, 1, player)
end

addEvent('crp_vehicle_crash:requestEject', true)
addEventHandler('crp_vehicle_crash:requestEject', root, function(vehicle, force, px, py, pz, fx, fy, fz, speedKmhClient)
    local player = client
    if not isElement(player) or not isElement(vehicle) then return end
    if isExcludedVehicle(vehicle) then return end

    local occupied = getPedOccupiedVehicle(player)
    if occupied and occupied ~= vehicle then return end
    if not occupied then return end

    local hasSeatbelt = playerHasSeatbelt(player)
    local speedSrv = Config.getVehicleSpeedKmh(vehicle)
    local speedCli = tonumber(speedKmhClient)
    local speedKmh = speedSrv
    local tolerance = getServerSpeedTolerance(player)
    if speedCli and speedCli > speedSrv + tolerance then
        speedKmh = speedSrv + tolerance
    elseif speedCli and speedCli > speedSrv then
        speedKmh = speedCli
    end
    if not Config.canEjectAtSpeed(vehicle, hasSeatbelt, speedKmh) then return end

    local now = getTickCount()
    if lastEject[player] and now - lastEject[player] < Config.ejectCooldownMs then
        return
    end

    force = tonumber(force) or 0
    local factor, pingCfg = getPingCompensation(player)
    local baseMin = Config.forceMin or 35
    local minForce = baseMin
    if factor > 0 then
        minForce = baseMin * (1 + ((tonumber(pingCfg.minForceMult) or 1.35) - 1) * factor)
    end

    if force < baseMin then
        if not Config.canEjectAtSpeed(vehicle, hasSeatbelt, speedKmh) then
            return
        end
        force = baseMin
    elseif force < minForce then
        return
    end
    lastEject[player] = now

    smashFrontGlass(vehicle)

    local lossHp = math.min(60, 10 + force / 8)
    setElementHealth(player, math.max(1, getElementHealth(player) - lossHp))
    setSeatbeltState(player, false)

    local ox, oy, oz = getElementPosition(vehicle)
    px, py, pz = tonumber(px), tonumber(py), tonumber(pz)
    fx, fy, fz = tonumber(fx), tonumber(fy), tonumber(fz)

    if not px then
        px, py, pz = ox, oy, oz + 0.5
    end
    px, py, pz = clampSpawnAgainstWalls(ox, oy, oz + 0.4, px, py, pz, vehicle)
    if fx and fy and fz then
        fx, fy, fz = clampVelocity(fx, fy, fz)
    end

    removePedFromVehicle(player)

    if px and py and pz then
        setElementPosition(player, px, py, pz)
    end
    if fx and fy and fz then
        setElementVelocity(player, fx, fy, fz)
    end

    setPedAnimation(player, Config.anim.flyBlock, Config.anim.flyName, -1, false, true, false, false)

    triggerClientEvent(player, 'crp_vehicle_crash:applyEject', player, px, py, pz, fx, fy, fz, force)
    triggerClientEvent(root, 'crp_vehicle_crash:ejectFX', player, vehicle, px or 0, py or 0, pz or 0, force)

    setTimer(function()
        if isElement(player) and not isPedInVehicle(player) and fx then
            setElementVelocity(player, fx * 0.7, fy * 0.7, math.max(fz * 0.55, 0.04))
        end
    end, 60, 1)

    setTimer(function()
        if not isElement(player) or isPedInVehicle(player) then return end
        applyCrashKnockout(player)
    end, Config.knockoutDelayMs or 1600, 1)

    if force >= Config.heavyForce then
        setVehicleEngineState(vehicle, false)
        setElementData(vehicle, 'motor', false)
        local pneus = { 1, -1, -1, -1 }
        setVehicleWheelStates(
            vehicle,
            pneus[math.random(1, 4)],
            pneus[math.random(1, 4)],
            pneus[math.random(1, 4)],
            pneus[math.random(1, 4)]
        )
    elseif force >= Config.tireForce and math.random(1, 2) == 2 then
        local pneus = { 1, -1, -1, -1 }
        setVehicleWheelStates(
            vehicle,
            pneus[math.random(1, 4)],
            pneus[math.random(1, 4)],
            pneus[math.random(1, 4)],
            pneus[math.random(1, 4)]
        )
    end
end)

addEventHandler('onVehicleStartExit', root, function(player)
    if isVehicleLocked(source) then
        local vType = getVehicleType(source)
        if vType == 'Automobile' or vType == 'Monster Truck' then
            cancelEvent()
        end
    end
end)

addEventHandler('onVehicleStartEnter', root, function(player)
    setSeatbeltState(player, false)
end)

addEventHandler('onPlayerQuit', root, function()
    lastEject[source] = nil
    clearCrashKnockout(source)
end)

addEventHandler('onPlayerWasted', root, function()
    clearCrashKnockout(source)
end)

addEvent('CRP-Cinto', true)
addEventHandler('CRP-Cinto', root, function(player)
    player = isElement(player) and player or client
    if not isElement(player) then return end

    local vehicle = getPedOccupiedVehicle(player)
    if not vehicle or isExcludedVehicle(vehicle) then return end

    local nextState = not playerHasSeatbelt(player)
    setSeatbeltState(player, nextState)

    if nextState then
        triggerClientEvent(player, 'crp_vehicle_crash:playSound', player, 'modules/vehicle_crash/sounds/colocandoCinto.mp3')
    else
        triggerClientEvent(player, 'crp_vehicle_crash:playSound', player, 'modules/vehicle_crash/sounds/tirandoCinto.mp3')
    end
end)
